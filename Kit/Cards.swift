import SwiftUI
import UniformTypeIdentifiers

/// Icon of an installed Apple (or other) app, looked up by name.
public struct AppIconImage: View {
    let name: String
    let size: CGFloat

    public init(_ name: String, size: CGFloat) {
        self.name = name
        self.size = size
    }

    public static func image(_ name: String) -> NSImage {
        let folders = ["/System/Cryptexes/App/System/Applications", "/System/Applications", "/System/Applications/Utilities", "/System/Library/CoreServices", "/Applications"]
        let path = folders.map { "\($0)/\(name).app" }.first { FileManager.default.fileExists(atPath: $0) }
        if let path { return NSWorkspace.shared.icon(forFile: path) }
        return NSWorkspace.shared.icon(for: .applicationBundle)
    }

    public var body: some View {
        Image(nsImage: Self.image(name)).resizable().interpolation(.high).frame(width: size, height: size)
    }
}

/// A settings section the classic preferences way: title with a colon on the left,
/// controls on the right, the whole column centred in the window.
public struct Card<Content: View>: View {
    let title: String
    let content: Content

    public init(_ title: String, app: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title + ":").multilineTextAlignment(.trailing).frame(width: 170, alignment: .trailing).frame(minHeight: 22)
            VStack(alignment: .leading, spacing: 6) { content }.frame(width: 400, alignment: .leading)
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
    }
}

/// Sections that belong together.
public struct CardPair<Content: View>: View {
    let content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        VStack(spacing: 8) {
            content
            Divider().frame(width: 582).padding(.vertical, 2)
        }
    }
}

/// Short label followed by its control.
public struct CardRow<Control: View>: View {
    let title: String
    let control: Control

    public init(_ title: String, @ViewBuilder control: () -> Control) {
        self.title = title
        self.control = control()
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(title).lineLimit(1).frame(minWidth: 140, alignment: .leading)
            control
        }
        .frame(minHeight: 22)
    }
}

/// Small grey explanation under the controls.
public struct CardNote: View {
    let text: String

    public init(_ text: String) { self.text = text }

    public var body: some View {
        Text(text).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
