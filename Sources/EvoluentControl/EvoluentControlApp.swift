import AppKit
import ServiceManagement
import SwiftUI

@main
struct EvoluentControlApp: App {
    @StateObject private var eventTap = EventTapMonitor()
    @StateObject private var loginAtLaunch = LoginAtLaunchManager()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(eventTap)
                .environmentObject(loginAtLaunch)
                .frame(minWidth: 560, minHeight: 520)
        }
        .windowResizability(.contentSize)

        MenuBarExtra("Evoluent Control", systemImage: "computermouse") {
            VStack(alignment: .leading, spacing: 8) {
                Label(
                    eventTap.isActive ? "Mappings active" : "Mappings disabled",
                    systemImage: eventTap.isActive ? "checkmark.circle.fill" : "pause.circle"
                )
                Divider()
                Button(eventTap.isActive ? "Disable mappings" : "Enable mappings") {
                    if eventTap.isActive {
                        eventTap.stop()
                    } else {
                        eventTap.start()
                    }
                }
                Button("Open Evoluent Control…") {
                    NSApp.activate(ignoringOtherApps: true)
                    if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "main" }) {
                        window.makeKeyAndOrderFront(nil)
                    } else {
                        NSApp.sendAction(Selector(("showWindow:")), to: nil, from: nil)
                    }
                }
                Divider()
                Button("Quit Evoluent Control") {
                    NSApp.terminate(nil)
                }
            }
            .padding(.vertical, 4)
        }
        .menuBarExtraStyle(.menu)
    }
}

@MainActor
final class LoginAtLaunchManager: ObservableObject {
    @Published private(set) var isEnabled = SMAppService.mainApp.status == .enabled
    @Published private(set) var statusMessage = ""

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                statusMessage = "Evoluent Control will open when you log in."
            } else {
                try SMAppService.mainApp.unregister()
                statusMessage = "Automatic launch has been disabled."
            }
            isEnabled = SMAppService.mainApp.status == .enabled
        } catch {
            isEnabled = SMAppService.mainApp.status == .enabled
            statusMessage = "Could not update Login Items: \(error.localizedDescription)"
        }
    }
}
