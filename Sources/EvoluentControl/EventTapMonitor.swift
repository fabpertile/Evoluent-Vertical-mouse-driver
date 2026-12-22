import AppKit
import ApplicationServices
import Combine
import CoreGraphics
import Foundation

/// An active, pass-through session event tap used to discover how macOS
/// represents the Evoluent's physical buttons. It does not alter mouse events.
final class EventTapMonitor: ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var status = "Not started"
    @Published private(set) var lastEvent = "No Quartz mouse event observed"
    @Published private(set) var detectedControls: [String: String] = [:]

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    func start() {
        guard eventTap == nil else { return }

        let trusted = AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary)

        guard trusted else {
            status = "Accessibility permission is required. Grant it, then press Start again."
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
        status = "Active — events are observed and passed through unchanged."
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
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
            eventName = "Other \(isDown ? "down" : "up")"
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
            monitor.lastEvent = "\(eventName) · Quartz button \(button)"
            if isDown, let controlName {
                monitor.detectedControls[controlName] = "Detected · button \(button)"
            }
        }

        // Pass every original event through unchanged during calibration.
        return Unmanaged.passUnretained(event)
    }

    func stop() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CFMachPortInvalidate(tap)
        }
        runLoopSource = nil
        eventTap = nil
        isActive = false
        status = "Stopped"
    }

    deinit {
        stop()
    }
}
