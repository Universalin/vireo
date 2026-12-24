import SwiftUI

/// One tint: strong on the rail, softer on the list, neutral grey behind content.
public struct RailPalette: Identifiable {
    public let id: String
    public let name: String
    public let rail, list, page, header, card, tint: Color

    private init(_ id: String, _ name: String, rail: Int, list: Int, page: Int, header: Int, card: Int, tint: Int) {
        func rgb(_ hex: Int) -> Color {
            Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
        }
        self.id = id
        self.name = name
        self.rail = rgb(rail)
        self.list = rgb(list)
        self.page = rgb(page)
        self.header = rgb(header)
        self.card = rgb(card)
        self.tint = rgb(tint)
    }

    public static let all = [
        RailPalette("vireo", "Vireo", rail: 0x4A5D12, list: 0x333B24, page: 0x222320, header: 0x292B26, card: 0x2B2D27, tint: 0x414B2A),
        RailPalette("modra", "Modrá", rail: 0x1D3864, list: 0x27334A, page: 0x222224, header: 0x29292B, card: 0x29292E, tint: 0x33425F),
        RailPalette("svestkova", "Švestková", rail: 0x45205C, list: 0x3A2C48, page: 0x222224, header: 0x29292B, card: 0x2C2930, tint: 0x493557),
        RailPalette("lesni", "Lesní", rail: 0x174634, list: 0x233A31, page: 0x222224, header: 0x29292B, card: 0x29292D, tint: 0x2F493D),
        RailPalette("grafit", "Grafit", rail: 0x2E2F33, list: 0x292A2D, page: 0x1F2022, header: 0x26272A, card: 0x1F2022, tint: 0x2A2B2E),
        RailPalette("cerna", "Černá", rail: 0x101012, list: 0x0A0A0B, page: 0x000000, header: 0x141416, card: 0x101011, tint: 0x000000),
    ]

    public static func named(_ id: String) -> RailPalette { all.first { $0.id == id } ?? all[0] }
}

public enum RailStyle {
    public static var current = RailPalette.all[0]
    public static let chosen = Color.black.opacity(0.28)
    public static var rail: Color { current.rail }
    public static var list: Color { current.list }
    public static var page: Color { current.page }
    public static var header: Color { current.header }
    public static var card: Color { current.card }
    public static var tint: Color { current.tint }
}

public struct RailSection: Identifiable {
    public let id: String
    let title: String
    let symbol: String
    let bottom: Bool

    public init(_ id: String, _ title: String, symbol: String, bottom: Bool = false) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.bottom = bottom
    }
}

/// Settings window frame: a column of big icons, a top bar with search, content on the rest.
/// The window should use `.fullSizeContentView` with a transparent, untitled title bar.
public struct RailShell<Content: View>: View {
    let title: String
    let sections: [RailSection]
    @Binding var selection: String
    @Binding var query: String
    let content: Content
    let palette = RailStyle.current

    public init(_ title: String, sections: [RailSection], selection: Binding<String>, query: Binding<String>,
                @ViewBuilder content: () -> Content) {
        self.title = title
        self.sections = sections
        self._selection = selection
        self._query = query
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(sections.filter { !$0.bottom }) { button($0) }
                Spacer(minLength: 0)
                ForEach(sections.filter(\.bottom)) { button($0) }
            }
            .padding(.top, 40)
            .padding(.bottom, 8)
            .frame(width: 98)
            .background(palette.rail)

            VStack(spacing: 0) {
                HStack {
                    Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Hledat v nastavení", text: $query).textFieldStyle(.plain)
                    }
                    .padding(.horizontal, 9)
                    .frame(width: 300, height: 28)
                    .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                Divider()
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(palette.page)
        }
        .frame(minWidth: 980, maxWidth: .infinity, minHeight: 640, maxHeight: .infinity)
        .ignoresSafeArea()
        .toggleStyle(VireoCheckbox())
        .buttonStyle(VireoButton())
    }

    private func button(_ section: RailSection) -> some View {
        Button { selection = section.id } label: {
            VStack(spacing: 5) {
                Image(systemName: section.symbol).font(.system(size: 25, weight: .semibold)).frame(height: 30)
                Text(section.title).font(.system(size: 11))
            }
            .foregroundStyle(.white.opacity(selection == section.id ? 1 : 0.68))
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(selection == section.id ? RailStyle.chosen : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Page heading (app icon, name, one sentence) above a scrolling stack of cards.
public struct FeaturePage<Content: View>: View {
    let title: String
    let detail: String
    let app: String
    let palette = RailStyle.current
    let content: Content

    public init(_ title: String, detail: String, app: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.detail = detail
        self.app = app
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AppIconImage(app, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 18))
                    Text(detail).font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(palette.header)
            Divider()
            ScrollView {
                VStack(spacing: 12) { content }.padding(14).frame(maxWidth: .infinity)
            }
        }
    }
}
