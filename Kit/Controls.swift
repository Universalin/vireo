import SwiftUI

/// Controls with a flat, squared look.
public struct VireoCheckbox: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3).fill(configuration.isOn
                        ? LinearGradient(colors: [Color(red: 0.27, green: 0.62, blue: 0.84), Color(red: 0.14, green: 0.45, blue: 0.70)],
                                         startPoint: .top, endPoint: .bottom)
                        : LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.16)], startPoint: .top, endPoint: .bottom))
                    if configuration.isOn {
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                    }
                }
                .frame(width: 14, height: 14)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "zaškrtnuto" : "nezaškrtnuto")
    }
}

public struct VireoButton: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var enabled

        var body: some View {
            configuration.label
                .padding(.horizontal, 13)
                .frame(minHeight: 22)
                .background(.white.opacity(configuration.isPressed ? 0.42 : 0.26), in: RoundedRectangle(cornerRadius: 4))
                .shadow(color: .black.opacity(0.35), radius: 0.5, y: 0.5)
                .opacity(enabled ? 1 : 0.4)
        }
    }
}
