import SwiftUI

@main
struct EvoluentControlApp: App {
    @StateObject private var monitor = HIDMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
                .frame(minWidth: 560, minHeight: 520)
                .onAppear {
                    monitor.start()
                }
        }
        .windowResizability(.contentSize)
    }
}
