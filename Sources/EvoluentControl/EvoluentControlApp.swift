import SwiftUI

@main
struct EvoluentControlApp: App {
    @StateObject private var monitor = HIDMonitor()
    @StateObject private var eventTap = EventTapMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
                .environmentObject(eventTap)
                .frame(minWidth: 600, minHeight: 680)
                .onAppear {
                    monitor.start()
                }
        }
        .windowResizability(.contentSize)
    }
}
