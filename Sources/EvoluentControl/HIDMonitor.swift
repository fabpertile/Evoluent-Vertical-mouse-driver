import Foundation
import Combine
import IOKit
import IOKit.hid

final class HIDMonitor: ObservableObject {
    @Published private(set) var pressedUsages: Set<Int> = []
    @Published private(set) var status = "Starting HID monitor…"
    @Published private(set) var lastEvent = "No button activity yet"
    @Published private(set) var isListening = false

    private var manager: IOHIDManager?
    private var isStarted = false

    func start() {
        guard !isStarted else { return }
        isStarted = true

        let hidManager = IOHIDManagerCreate(
            kCFAllocatorDefault,
            IOOptionBits(kIOHIDOptionsTypeNone)
        )

        let matching: [String: Any] = [
            kIOHIDVendorIDKey as String: 6780,
            kIOHIDProductIDKey as String: 401
        ]
        IOHIDManagerSetDeviceMatching(hidManager, matching as CFDictionary)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterInputValueCallback(
            hidManager,
            { context, _, _, value in
                guard let context else { return }
                let monitor = Unmanaged<HIDMonitor>
                    .fromOpaque(context)
                    .takeUnretainedValue()

                let element = IOHIDValueGetElement(value)
                let page = IOHIDElementGetUsagePage(element)
                let usage = Int(IOHIDElementGetUsage(element))
                let state = IOHIDValueGetIntegerValue(value)

                guard page == 9, (1...6).contains(usage) else { return }
                monitor.receive(usage: usage, pressed: state != 0)
            },
            context
        )

        IOHIDManagerScheduleWithRunLoop(
            hidManager,
            CFRunLoopGetMain(),
            CFRunLoopMode.defaultMode.rawValue
        )

        let result = IOHIDManagerOpen(
            hidManager,
            IOOptionBits(kIOHIDOptionsTypeNone)
        )

        manager = hidManager

        if result == kIOReturnSuccess {
            isListening = true
            status = "HID listener active — press any mouse button"
        } else {
            isListening = false
            status = "Could not open the mouse (error \(result)). Check Input Monitoring permission."
        }
    }

    private func receive(usage: Int, pressed: Bool) {
        if pressed {
            pressedUsages.insert(usage)
            lastEvent = "\(Self.name(for: usage)) pressed"
        } else {
            pressedUsages.remove(usage)
            lastEvent = "\(Self.name(for: usage)) released"
        }
    }

    static func name(for usage: Int) -> String {
        switch usage {
        case 1: return "Left click"
        case 2: return "Right click"
        case 3: return "Middle click"
        case 4: return "Upper thumb"
        case 5: return "Wheel click"
        case 6: return "Lower thumb"
        default: return "Unknown button"
        }
    }

    deinit {
        if let manager {
            IOHIDManagerUnscheduleFromRunLoop(
                manager,
                CFRunLoopGetMain(),
                CFRunLoopMode.defaultMode.rawValue
            )
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
    }
}
