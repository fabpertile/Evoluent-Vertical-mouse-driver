import SwiftUI

@main
struct EvoluentControlApp: App {
    @StateObject private var eventTap = EventTapMonitor()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(eventTap)
                .frame(minWidth: 560, minHeight: 520)
        }
        .windowResizability(.contentSize)
    }
}
