import AppKit
import ApplicationServices
import Combine
import CoreGraphics
import Foundation

/// Maps the Evoluent's thumb buttons and optionally converts wheel steps into smooth pixel scrolling.
final class EventTapMonitor: ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var status = "Not started"
    @Published private(set) var lastEvent = "No mouse event observed"
    @Published private(set) var detectedControls: [String: String] = [:]
    @Published var smoothScrollingEnabled: Bool {
        didSet {
            UserDefaults.standard.set(smoothScrollingEnabled, forKey: "smoothScrollingEnabled")
            if !smoothScrollingEnabled {
                pendingVerticalScroll = 0
                pendingHorizontalScroll = 0
                scrollTimer?.cancel()
                scrollTimer = nil
            }
        }
    }
    @Published var inertiaLevel: Double {
        didSet {
            UserDefaults.standard.set(inertiaLevel, forKey: "inertiaLevel")
        }
    }

    private static let smoothScrollEventMarker: Int64 = 0x45564F4C

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var scrollTimer: DispatchSourceTimer?
    private var pendingVerticalScroll = 0.0
    private var pendingHorizontalScroll = 0.0
    private var lastWheelInputTime: UInt64 = 0
    private var verticalRemainder = 0.0
    private var horizontalRemainder = 0.0

    init() {
        UserDefaults.standard.register(defaults: [
            "smoothScrollingEnabled": true,
            "inertiaLevel": 35.0
        ])
        smoothScrollingEnabled = UserDefaults.standard.bool(forKey: "smoothScrollingEnabled")
        inertiaLevel = UserDefaults.standard.double(forKey: "inertiaLevel")
        if UserDefaults.standard.bool(forKey: "mappingsEnabled") {
            DispatchQueue.main.async { [weak self] in self?.start() }
        }
    }

    func start() {
        UserDefaults.standard.set(true, forKey: "mappingsEnabled")
        guard eventTap == nil else { return }

        let trusted = AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary)

        guard trusted else {
            status = "Accessibility permission is required. Grant it, then press Enable mappings again."
            return
        }

        let types: [CGEventType] = [
            .leftMouseDown, .leftMouseUp,
            .rightMouseDown, .rightMouseUp,
            .otherMouseDown, .otherMouseUp,
            .scrollWheel
        ]
        let mask = types.reduce(CGEventMask(0)) {
            $0 | (CGEventMask(1) << $1.rawValue)
        }

        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.handleEvent,
            userInfo: context
        ) else {
            status = "Could not create event tap. Check Accessibility permission and try again."
            isActive = false
            return
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            status = "Could not create event run-loop source."
            CFMachPortInvalidate(tap)
            return
        }

        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isActive = true
        status = "Active — upper thumb = Forward (⌘]), lower thumb = Back (⌘[)."
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func enqueueSmoothScroll(vertical: Double, horizontal: Double) {
        lastWheelInputTime = DispatchTime.now().uptimeNanoseconds
        pendingVerticalScroll += vertical
        pendingHorizontalScroll += horizontal

        guard scrollTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: .milliseconds(8), leeway: .milliseconds(1))
        timer.setEventHandler { [weak self] in self?.emitSmoothScrollStep() }
        scrollTimer = timer
        timer.resume()
    }

    private func emitSmoothScrollStep() {
        // Keep the response consistent while the wheel is actively turning.
        // Apply the user's inertia setting only after wheel input has paused.
        let elapsedSinceWheelInput = DispatchTime.now().uptimeNanoseconds &- lastWheelInputTime
        let wheelIsActive = elapsedSinceWheelInput < 50_000_000
        let inertiaSetting = min(max(inertiaLevel / 100.0, 0.0), 4.0)
        // 0–100% retains the existing response. The extra 100–400% range
        // progressively lowers the release rate for up to roughly 4x the
        // previous maximum glide duration.
        let glideReleaseFraction: Double
        if inertiaSetting <= 1.0 {
            glideReleaseFraction = 0.55 - (inertiaSetting * 0.47)
        } else {
            glideReleaseFraction = 0.08 - ((inertiaSetting - 1.0) * 0.02)
        }
        let releaseFraction = wheelIsActive ? 0.28 : glideReleaseFraction
        let verticalStep = pendingVerticalScroll * releaseFraction
        let horizontalStep = pendingHorizontalScroll * releaseFraction
        pendingVerticalScroll -= verticalStep
        pendingHorizontalScroll -= horizontalStep

        verticalRemainder += verticalStep
        horizontalRemainder += horizontalStep

        let verticalPixels = Int32(verticalRemainder.rounded(.towardZero))
        let horizontalPixels = Int32(horizontalRemainder.rounded(.towardZero))
        verticalRemainder -= Double(verticalPixels)
        horizontalRemainder -= Double(horizontalPixels)

        if verticalPixels != 0 || horizontalPixels != 0,
           let event = CGEvent(
                scrollWheelEvent2Source: nil,
                units: .pixel,
                wheelCount: 2,
                wheel1: verticalPixels,
                wheel2: horizontalPixels,
                wheel3: 0
           ) {
            event.setIntegerValueField(.eventSourceUserData, value: Self.smoothScrollEventMarker)
            event.post(tap: .cghidEventTap)
        }

        if abs(pendingVerticalScroll) < 0.35 && abs(pendingHorizontalScroll) < 0.35 {
            let finalVertical = Int32(pendingVerticalScroll.rounded())
            let finalHorizontal = Int32(pendingHorizontalScroll.rounded())
            if finalVertical != 0 || finalHorizontal != 0,
               let event = CGEvent(
                    scrollWheelEvent2Source: nil,
                    units: .pixel,
                    wheelCount: 2,
                    wheel1: finalVertical,
                    wheel2: finalHorizontal,
                    wheel3: 0
               ) {
                event.setIntegerValueField(.eventSourceUserData, value: Self.smoothScrollEventMarker)
                event.post(tap: .cghidEventTap)
            }
            pendingVerticalScroll = 0
            pendingHorizontalScroll = 0
            verticalRemainder = 0
            horizontalRemainder = 0
            scrollTimer?.cancel()
            scrollTimer = nil
        }
    }

    private static func sendCommandShortcut(virtualKey: CGKeyCode) {
        guard
            let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: virtualKey, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: virtualKey, keyDown: false)
        else { return }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private static let handleEvent: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }

        let monitor = Unmanaged<EventTapMonitor>
            .fromOpaque(userInfo)
            .takeUnretainedValue()

        // Our generated pixel-scroll events must pass through untouched.
        // Without this marker, the event tap intercepts its own output and swallows it.
        if event.getIntegerValueField(.eventSourceUserData) == EventTapMonitor.smoothScrollEventMarker {
            return Unmanaged.passUnretained(event)
        }

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = monitor.eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            DispatchQueue.main.async {
                monitor.status = "Event tap was paused by macOS and has been re-enabled."
                monitor.isActive = true
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .scrollWheel,
           UserDefaults.standard.bool(forKey: "smoothScrollingEnabled") {
            let verticalPoints = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
            let horizontalPoints = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)
            let verticalLines = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
            let horizontalLines = event.getIntegerValueField(.scrollWheelEventDeltaAxis2)

            // Traditional mouse wheels report line deltas; high-resolution wheels may report point deltas.
            let vertical = Double(verticalPoints != 0 ? verticalPoints : verticalLines * 12)
            let horizontal = Double(horizontalPoints != 0 ? horizontalPoints : horizontalLines * 12)

            // The Evoluent wheel is substantially slower than the desired trackpad-like feel.
            // Apply a 10x multiplier to the incoming wheel distance before smoothing and inertia.
            let scrollSpeedMultiplier = 10.0
            let acceleratedVertical = vertical * scrollSpeedMultiplier
            let acceleratedHorizontal = horizontal * scrollSpeedMultiplier

            if acceleratedVertical != 0 || acceleratedHorizontal != 0 {
                DispatchQueue.main.async {
                    monitor.enqueueSmoothScroll(
                        vertical: acceleratedVertical,
                        horizontal: acceleratedHorizontal
                    )
                }
            }
            return nil
        }

        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        let isDown = type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown

        // Physical Quartz button 3 is the upper thumb (Forward).
        // Physical Quartz button 5 is the lower thumb (Back).
        // Consume both press and release; emit one keyboard shortcut on press only.
        if type == .otherMouseDown || type == .otherMouseUp {
            if button == 3 || button == 5 {
                if isDown {
                    if button == 3 {
                        EventTapMonitor.sendCommandShortcut(virtualKey: 0x1E)
                    } else {
                        EventTapMonitor.sendCommandShortcut(virtualKey: 0x21)
                    }
                }

                let description = button == 3
                    ? "Upper thumb · Forward (⌘])"
                    : "Lower thumb · Back (⌘[)"
                DispatchQueue.main.async {
                    monitor.lastEvent = description
                    monitor.detectedControls[button == 3 ? "Upper thumb" : "Lower thumb"] = "Mapped"
                }
                return nil
            }
        }

        let eventName: String
        let controlName: String?
        switch type {
        case .leftMouseDown, .leftMouseUp:
            eventName = type == .leftMouseDown ? "Left down" : "Left up"
            controlName = "Left click"
        case .rightMouseDown, .rightMouseUp:
            eventName = type == .rightMouseDown ? "Right down" : "Right up"
            controlName = "Right click"
        case .otherMouseDown, .otherMouseUp:
            eventName = "Other \(isDown ? "down" : "up") · Quartz button \(button)"
            switch button {
            case 2: controlName = "Middle click"
            case 4: controlName = "Wheel click"
            default: controlName = nil
            }
        default:
            eventName = "Mouse event"
            controlName = nil
        }

        DispatchQueue.main.async {
            monitor.lastEvent = eventName
            if isDown, let controlName {
                monitor.detectedControls[controlName] = "Detected"
            }
        }

        return Unmanaged.passUnretained(event)
    }

    func stop(persistPreference: Bool = true) {
        if persistPreference {
            UserDefaults.standard.set(false, forKey: "mappingsEnabled")
        }
        scrollTimer?.cancel()
        scrollTimer = nil
        pendingVerticalScroll = 0
        pendingHorizontalScroll = 0
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CFMachPortInvalidate(tap)
        }
        runLoopSource = nil
        eventTap = nil
        isActive = false
        status = "Mappings disabled"
    }

    deinit {
        scrollTimer?.cancel()
        stop(persistPreference: false)
    }
}
