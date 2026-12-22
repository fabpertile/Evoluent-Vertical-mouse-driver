import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var eventTap: EventTapMonitor

    private let controls: [(String, String, String)] = [
        ("Left click", "Mouse button 0", ""),
        ("Right click", "Mouse button 1", ""),
        ("Middle click", "Mouse button 2", ""),
        ("Upper thumb", "No Quartz event seen yet", "Noo: Forward"),
        ("Wheel click", "Mouse button 4", ""),
        ("Lower thumb", "No Quartz event seen yet", "Noo: Back")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            VStack(alignment: .leading, spacing: 8) {
                Text("SIX PHYSICAL CONTROLS")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.3).foregroundStyle(.secondary)
                Text("Start the observer, then press each control. Detected Quartz events will be marked below.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(controls, id: \.0) { control in
                    controlRow(title: control.0, detail: control.1, assignment: control.2)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Text("EVENT OBSERVER")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.3).foregroundStyle(.secondary)
                Text("This is a pass-through macOS event tap. It does not open the mouse directly, block clicks, or remap buttons. The thumb assignments shown are the existing Noo settings.")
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
            Text("Keep Noo running. Stop the observer immediately if normal mouse behaviour changes.")
                .font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(minWidth: 520, minHeight: 650)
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
            Text("0.4").font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary).padding(.horizontal, 9).padding(.vertical, 5)
                .background(Color.secondary.opacity(0.10), in: Capsule())
        }
    }

    private func controlRow(title: String, detail: String, assignment: String) -> some View {
        let observed = eventTap.detectedControls[title] ?? "Waiting for event"
        return HStack(spacing: 10) {
            Circle()
                .fill(eventTap.detectedControls[title] == nil ? Color.secondary.opacity(0.35) : Color.green)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(assignment.isEmpty ? detail : assignment)
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(observed)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(eventTap.detectedControls[title] == nil ? Color.secondary : Color.green)
                .multilineTextAlignment(.trailing)
        }
        .padding(10)
        .background(Color.secondary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
    }
}
