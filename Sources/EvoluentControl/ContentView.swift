import SwiftUI

private struct MouseButton: Identifiable {
    let usage: Int
    let title: String
    let detail: String
    var id: Int { usage }

    static let all: [MouseButton] = [
        .init(usage: 1, title: "Left click", detail: "Primary button"),
        .init(usage: 3, title: "Middle click", detail: "Wheel button"),
        .init(usage: 2, title: "Right click", detail: "Secondary button"),
        .init(usage: 4, title: "Upper thumb", detail: "Thumb button"),
        .init(usage: 6, title: "Lower thumb", detail: "Thumb button"),
        .init(usage: 5, title: "Wheel click", detail: "Scroll-wheel press")
    ]
}

struct ContentView: View {
    @EnvironmentObject private var monitor: HIDMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header

            VStack(alignment: .leading, spacing: 8) {
                Text("BUTTON TESTER")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(.secondary)

                Text("Press each button on your mouse. Its indicator will light up while the button is held.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 8) {
                ForEach(MouseButton.all) { button in
                    ButtonRow(
                        button: button,
                        isPressed: monitor.pressedUsages.contains(button.usage)
                    )
                }
            }

            HStack(spacing: 9) {
                Circle()
                    .fill(monitor.isListening ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(monitor.status)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack(alignment: .firstTextBaseline) {
                Text("LAST EVENT")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(monitor.lastEvent)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
            }

            Spacer(minLength: 0)

            HStack {
                Text("USB  •  Vendor 0x1A7C  •  Product 0x0191")
                Spacer()
                Text("macOS 13+")
            }
            .font(.system(size: 10))
            .foregroundStyle(.tertiary)
        }
        .padding(26)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(Color.accentColor.opacity(0.13))
                    .frame(width: 52, height: 52)
                Image(systemName: "computermouse")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("EVOLUENT CONTROL")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .tracking(0.4)
                Text("VerticalMouse 4 Small · Wired")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("0.1")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.secondary.opacity(0.10), in: Capsule())
        }
    }
}

private struct ButtonRow: View {
    let button: MouseButton
    let isPressed: Bool

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 5)
                .fill(isPressed ? Color.green : Color.secondary.opacity(0.16))
                .frame(width: 9, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(button.title)
                    .font(.system(size: 13, weight: .semibold))
                Text(button.detail)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("HID \(button.usage)")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)

            Text(isPressed ? "PRESSED" : "READY")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(isPressed ? Color.green : Color.secondary)
                .frame(width: 67, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 9)
                .fill(isPressed ? Color.green.opacity(0.10) : Color.secondary.opacity(0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .stroke(isPressed ? Color.green.opacity(0.45) : Color.clear, lineWidth: 1)
        )
        .animation(.easeOut(duration: 0.08), value: isPressed)
    }
}
