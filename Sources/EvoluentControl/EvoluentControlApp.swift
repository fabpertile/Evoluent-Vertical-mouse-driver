import AppKit
import ServiceManagement
import SwiftUI

@main
struct EvoluentControlApp: App {
    @StateObject private var eventTap = EventTapMonitor()
    @StateObject private var loginAtLaunch = LoginAtLaunchManager()

    var body: some Scene {
        // A Settings scene does not open automatically at login.
        // The window is shown only when requested from the menu-bar extra.
        Settings {
            ContentView()
                .environmentObject(eventTap)
                .environmentObject(loginAtLaunch)
                .frame(minWidth: 560, minHeight: 520)
        }

        MenuBarExtra("Evoluent Control", systemImage: "computermouse") {
            MenuBarControls()
                .environmentObject(eventTap)
        }
        .menuBarExtraStyle(.menu)
    }
}

private struct MenuBarControls: View {
    @EnvironmentObject private var eventTap: EventTapMonitor
    @Environment(\.openSettings) private var openSettings

    var body: some View {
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
            openSettings()
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        Button("Quit Evoluent Control") {
            NSApp.terminate(nil)
        }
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
            statusMessage = "Could not update Login Items: \\(error.localizedDescription)"
        }
    }
}
