import AppKit
import ApplicationServices
import Combine
import CoreGraphics
import Foundation

/// Maps the Evoluent's two thumb buttons to standard macOS Back/Forward shortcuts.
/// All other mouse events pass through unchanged.
final class EventTapMonitor: ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var status = "Not started"
    @Published private(set) var lastEvent = "No mouse event observed"
    @Published private(set) var detectedControls: [String: String] = [:]

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    init() {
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
            .otherMouseDown, .otherMouseUp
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

        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        let isDown = type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown

        // Physical Quartz button 3 is the upper thumb (Forward).
        // Physical Quartz button 5 is the lower thumb (Back).
        // Consume both press and release; emit one keyboard shortcut on press only.
        if type == .otherMouseDown || type == .otherMouseUp {
            if button == 3 || button == 5 {
                if isDown {
                    if button == 3 {
                        EventTapMonitor.sendCommandShortcut(virtualKey: 0x1E) // ANSI right bracket: ]
                    } else {
                        EventTapMonitor.sendCommandShortcut(virtualKey: 0x21) // ANSI left bracket: [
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

        // Pass every non-thumb event through unchanged.
        return Unmanaged.passUnretained(event)
    }

    func stop(persistPreference: Bool = true) {
        if persistPreference {
            UserDefaults.standard.set(false, forKey: "mappingsEnabled")
        }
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
        stop(persistPreference: false)
    }
}
