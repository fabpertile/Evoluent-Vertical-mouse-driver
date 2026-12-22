import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var eventTap: EventTapMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header
            VStack(alignment: .leading, spacing: 9) {
                Text("EXISTING THUMB BUTTON ASSIGNMENTS")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.3).foregroundStyle(.secondary)
                assignmentRow(title: "Thumb up", action: "Forward")
                assignmentRow(title: "Thumb down", action: "Back")
            }
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                Text("OPTIONAL EVENT OBSERVER")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.3).foregroundStyle(.secondary)
                Text("The previous version opened the mouse directly through IOHIDManager. That direct HID access has been removed because it may conflict with Noo. This observer uses a pass-through macOS event tap only when you explicitly start it. It does not block or remap clicks.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button(eventTap.isActive ? "Stop observer" : "Start observer") {
                        if eventTap.isActive { eventTap.stop() } else { eventTap.start() }
                    }.buttonStyle(.borderedProminent)
                    Button("Open Accessibility Settings") { eventTap.openAccessibilitySettings() }
                        .buttonStyle(.bordered)
                }
                HStack(alignment: .top, spacing: 9) {
                    Circle().fill(eventTap.isActive ? Color.green : Color.secondary)
                        .frame(width: 8, height: 8).padding(.top, 4)
                    Text(eventTap.status).font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text("LAST OBSERVED EVENT")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.1).foregroundStyle(.secondary)
                    Text(eventTap.lastEvent)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(.primary)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
            }
            Spacer(minLength: 0)
            Text("Keep Noo running. Stop this observer immediately if any mouse behaviour changes.")
                .font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .padding(26)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13).fill(Color.accentColor.opacity(0.13))
                    .frame(width: 50, height: 50)
                Image(systemName: "computermouse").font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("EVOLUENT CONTROL").font(.system(size: 20, weight: .bold, design: .rounded))
                Text("VerticalMouse 4 Small · Wired").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
            Text("0.3").font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary).padding(.horizontal, 9).padding(.vertical, 5)
                .background(Color.secondary.opacity(0.10), in: Capsule())
        }
    }

    private func assignmentRow(title: String, action: String) -> some View {
        HStack(spacing: 12) {
            Text(title).font(.system(size: 13, weight: .semibold))
            Spacer()
            Text(action.uppercased())
                .font(.system(size: 10, weight: .bold, design: .rounded)).tracking(0.8)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.secondary.opacity(0.10), in: Capsule())
        }
        .padding(11).background(Color.secondary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
    }
}
