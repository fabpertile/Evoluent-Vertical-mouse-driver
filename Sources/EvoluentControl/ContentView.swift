import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var eventTap: EventTapMonitor
    @EnvironmentObject private var loginAtLaunch: LoginAtLaunchManager

    private let controls: [(String, String)] = [
        ("Left click", "Quartz button 0 · unchanged"),
        ("Right click", "Quartz button 1 · unchanged"),
        ("Middle click", "Quartz button 2 · unchanged"),
        ("Upper thumb", "Quartz button 3 · Forward · ⌘]"),
        ("Wheel click", "Quartz button 4 · unchanged"),
        ("Lower thumb", "Quartz button 5 · Back · ⌘[")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("MOUSE BUTTON MAPPING")
                Text("Evoluent Control handles the two thumb buttons. The other four controls pass through to macOS unchanged.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(controls, id: \.0) { control in
                    controlRow(title: control.0, detail: control.1)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("EVOLUENT CONTROL")
                Text("Upper thumb sends Command–Right Bracket (Forward). Lower thumb sends Command–Left Bracket (Back). Original thumb events are intercepted to prevent duplicate actions.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button(eventTap.isActive ? "Disable mappings" : "Enable mappings") {
                        if eventTap.isActive { eventTap.stop() } else { eventTap.start() }
                    }.buttonStyle(.borderedProminent)
                    Button("Accessibility Settings") { eventTap.openAccessibilitySettings() }
                        .buttonStyle(.bordered)
                }
                HStack(alignment: .top, spacing: 9) {
                    Circle().fill(eventTap.isActive ? Color.green : Color.secondary)
                        .frame(width: 8, height: 8).padding(.top, 4)
                    Text(eventTap.status).font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text("LAST MOUSE ACTION")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.1).foregroundStyle(.secondary)
                    Text(eventTap.lastEvent)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
            }

            Divider()

            VStack(alignment: .leading, spacing: 9) {
                sectionTitle("SCROLLING")
                Toggle("Smooth scrolling", isOn: $eventTap.smoothScrollingEnabled)
                    .toggleStyle(.switch)
                HStack {
                    Text("Inertia")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Text("\(Int(eventTap.inertiaLevel))%")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(value: $eventTap.inertiaLevel, in: 0...400, step: 1) {
                    Text("Inertia")
                } minimumValueLabel: {
                    Text("Low").font(.system(size: 10)).foregroundStyle(.secondary)
                } maximumValueLabel: {
                    Text("High").font(.system(size: 10)).foregroundStyle(.secondary)
                }
                .disabled(!eventTap.smoothScrollingEnabled)
                Text("Controls how long scrolling glides after each wheel movement. The range extends to 400% for up to 300% more inertia beyond the previous maximum. It does not change scroll distance.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            VStack(alignment: .leading, spacing: 9) {
                sectionTitle("STARTUP")
                Toggle("Launch Evoluent Control at login", isOn: Binding(
                    get: { loginAtLaunch.isEnabled },
                    set: { loginAtLaunch.setEnabled($0) }
                ))
                .toggleStyle(.switch)
                Text("For reliable automatic launch, move Evoluent Control.app into the Applications folder before enabling this option.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !loginAtLaunch.statusMessage.isEmpty {
                    Text(loginAtLaunch.statusMessage)
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
            Text("The menu-bar icon gives quick access to mapping controls. Keep Noo quit while testing.")
                .font(.system(size: 11)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(minWidth: 520, minHeight: 760)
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
            Text("0.7").font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary).padding(.horizontal, 9).padding(.vertical, 5)
                .background(Color.secondary.opacity(0.10), in: Capsule())
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(1.3).foregroundStyle(.secondary)
    }

    private func controlRow(title: String, detail: String) -> some View {
        let observed = eventTap.detectedControls[title] ?? "Ready"
        let isThumb = title == "Upper thumb" || title == "Lower thumb"
        return HStack(spacing: 10) {
            Circle()
                .fill(eventTap.detectedControls[title] == nil ? Color.secondary.opacity(0.35) : Color.green)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(isThumb ? (eventTap.isActive ? "Mapped" : "Disabled") : observed)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(isThumb && eventTap.isActive ? Color.green : Color.secondary)
                .multilineTextAlignment(.trailing)
        }
        .padding(10)
        .background(Color.secondary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
    }
}
