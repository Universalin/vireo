import SwiftUI

/// One pane of a settings window.
public struct SettingsPane {
    let id: String
    let title: String
    let symbol: String
    let height: CGFloat
    let content: () -> AnyView

    public init<Content: View>(_ id: String, _ title: String, symbol: String, height: CGFloat,
                               @ViewBuilder content: @escaping () -> Content) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.height = height
        self.content = { AnyView(content()) }
    }
}

/// The standard Mac settings window: toolbar buttons switch panes, the title names the pane,
/// the window takes each pane's height and reopens on the last one used.
public final class SettingsTabs: NSTabViewController {
    private static let lastPane = "settingsPane"
    private var panes: [SettingsPane] = []

    public static func window(_ panes: [SettingsPane], width: CGFloat = 760, open id: String? = nil) -> NSWindow {
        let tabs = SettingsTabs()
        tabs.panes = panes
        tabs.tabStyle = .toolbar
        for pane in panes {
            let page = NSHostingController(rootView: ScrollView {
                Form { pane.content() }
                    .formStyle(.columns)
                    .padding(24)
                    .frame(maxWidth: .infinity)
            })
            page.sizingOptions = []
            page.title = pane.title
            page.preferredContentSize = NSSize(width: width, height: pane.height)
            let item = NSTabViewItem(viewController: page)
            item.identifier = pane.id
            item.label = pane.title
            item.image = NSImage(systemSymbolName: pane.symbol, accessibilityDescription: pane.title)
            tabs.addTabViewItem(item)
        }
        let wanted = id ?? UserDefaults.standard.string(forKey: lastPane)
        let index = panes.firstIndex { $0.id == wanted } ?? 0
        tabs.selectedTabViewItemIndex = index

        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.title = panes[index].title
        window.setContentSize(NSSize(width: width, height: panes[index].height))
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    public override func tabView(_ tabView: NSTabView, didSelect item: NSTabViewItem?) {
        super.tabView(tabView, didSelect: item)
        guard let window = view.window, let item, let size = item.viewController?.preferredContentSize else { return }
        UserDefaults.standard.set(item.identifier as? String, forKey: Self.lastPane)
        window.title = item.label
        // Keep the top edge still while the height changes.
        var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: size))
        frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        window.setFrame(frame, display: true, animate: true)
    }
}
