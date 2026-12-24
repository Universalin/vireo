import SwiftUI

/// Small colored square with a symbol and a little depth.
public struct SymbolBadge: View {
    let symbol: String
    let tint: Color
    let size: CGFloat

    public init(_ symbol: String, tint: Color, size: CGFloat = 22) {
        self.symbol = symbol
        self.tint = tint
        self.size = size
    }

    public var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.27))
            .shadow(color: .black.opacity(0.22), radius: 1, y: 1)
    }
}

/// A titled block in a column form (labels right-aligned, controls next to them).
public struct SettingsGroup<Content: View>: View {
    let title: String?
    let footer: String?
    let content: Content

    public init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    public var body: some View {
        Section {
            content
            if let footer {
                Text(footer).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Color.clear.frame(height: 12)
        } header: {
            if let title { Text(title).font(.headline).padding(.bottom, 2) }
        }
    }
}

/// Label with a colon, control beside it, explanation under the control.
public struct SettingsRow<Control: View>: View {
    let title: String
    let detail: String?
    let control: Control

    public init(_ title: String, detail: String? = nil, symbol: String? = nil, tint: Color = .gray,
                divider: Bool = true, @ViewBuilder control: () -> Control) {
        self.title = title
        self.detail = detail
        self.control = control()
    }

    public var body: some View {
        LabeledContent {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) { control }.labelsHidden()
                if let detail {
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } label: {
            Text(title + ":")
        }
    }
}

/// Checkbox in the control column.
public struct ToggleRow: View {
    let title: String
    let detail: String?
    @Binding var isOn: Bool

    public init(_ title: String, detail: String? = nil, symbol: String? = nil, tint: Color = .gray,
                divider: Bool = true, isOn: Binding<Bool>) {
        self.title = title
        self.detail = detail
        self._isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            Text(title)
            if let detail { Text(detail) }
        }
    }
}
