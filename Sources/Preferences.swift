import SwiftUI
import ServiceManagement

let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

/// One entry of the list in the middle column.
struct SubPage: Identifiable {
    let id: String
    let title: String
    let short: String
    let detail: String
    let app: String
}

private let subPages: [String: [SubPage]] = [
    "features": [
        SubPage(id: "results", title: "Default results", short: "Types and counts", detail: "What Vireo offers and how much of it.", app: "Launchpad"),
        SubPage(id: "files", title: "Files and favorites", short: "Favorites, hidden", detail: "What comes first and what never shows.", app: "Finder"),
        SubPage(id: "web", title: "Web search", short: "Custom addresses", detail: "Your own search by keyword.", app: "Safari"),
        SubPage(id: "clipboard", title: "Clipboard history", short: "Copy history", detail: "Find what you copied earlier with “c ”.", app: "Notes"),
        SubPage(id: "snippets", title: "Snippets", short: "Saved texts", detail: "Texts you type over and over.", app: "Stickies"),
        SubPage(id: "calculator", title: "Calculator", short: "Math and units", detail: "Calculates right in the search field.", app: "Calculator"),
        SubPage(id: "dictionary", title: "Dictionary", short: "Spelling, meanings", detail: "Type “def” and a word.", app: "Dictionary"),
        SubPage(id: "system", title: "System", short: "Commands and settings", detail: "Sleep, screen saver, Trash and System Settings pages.", app: "System Settings"),
        SubPage(id: "shortcuts", title: "Shortcuts", short: "Custom actions and keys", detail: "Open several things with one word or key.", app: "Shortcuts"),
    ],
    "access": [
        SubPage(id: "permissions", title: "macOS permissions", short: "What the system allowed", detail: "The real state. Only you can change it in System Settings.", app: "System Settings"),
        SubPage(id: "folders", title: "Folders", short: "Where it may search", detail: "Vireo does not show files outside allowed folders.", app: "Finder"),
        SubPage(id: "kinds", title: "File types", short: "What it may show", detail: "Turned-off types do not appear in results.", app: "Preview"),
        SubPage(id: "apps", title: "Apps", short: "Which to offer", detail: "App folders and blocked apps.", app: "Launchpad"),
        SubPage(id: "privacy", title: "Clipboard and pasting", short: "Copying, typing", detail: "What Vireo may read from the clipboard and where it may type.", app: "Passwords"),
        SubPage(id: "actions", title: "Actions and web", short: "What it may run", detail: "Scripts, quitting apps, the browser and more.", app: "Terminal"),
    ],
    "advanced": [
        SubPage(id: "window", title: "Window", short: "Position, closing", detail: "Where the launcher appears and when it goes away.", app: "Mission Control"),
        SubPage(id: "field", title: "Search field", short: "Size, text, logo", detail: "The top part of the launcher.", app: "TextEdit"),
        SubPage(id: "list", title: "Result list", short: "Rows and labels", detail: "How the list under the field looks and behaves.", app: "Reminders"),
        SubPage(id: "ranking", title: "Ranking and search", short: "Order, limits", detail: "How Vireo decides what goes on top.", app: "Activity Monitor"),
        SubPage(id: "data", title: "Data and reset", short: "Clearing, defaults", detail: "Everything stays on this Mac only.", app: "Disk Utility"),
    ],
]

/// Words the search field in the top bar can jump to: (what, extra words, page).
private let preferenceIndex: [(String, String, String)] = [
    ("Shortcut to open", "key hotkey space", "general"), ("Start at login", "start login", "general"),
    ("Menu bar icon", "menu", "general"), ("Search engine", "google duckduckgo list web", "general"),
    ("macOS permissions", "accessibility disk notifications automation", "access:permissions"),
    ("Allowed folders", "desktop documents downloads block files", "access:folders"),
    ("File types", "pictures video music archives hidden", "access:kinds"),
    ("Allowed apps", "block applications folders", "access:apps"),
    ("Pasting into apps", "paste clipboard passwords ignore", "access:privacy"),
    ("Scripts and actions", "terminal finder quit web timer", "access:actions"),
    ("Results and how many", "applications files", "features:results"), ("Favorites and hidden", "files", "features:files"),
    ("Custom web search", "addresses", "features:web"), ("Clipboard history", "copy clipboard", "features:clipboard"),
    ("Snippets", "texts", "features:snippets"), ("Calculator", "math unit conversion", "features:calculator"),
    ("Dictionary", "def", "features:dictionary"), ("System commands", "sleep trash settings", "features:system"),
    ("Custom shortcuts", "actions work", "features:shortcuts"), ("Mods and gallery", "plugins extensions", "mods"),
    ("Style and colors", "appearance theme", "appearance"), ("Transparency, shadow and blur", "background border", "appearance"),
    ("Window position", "monitor display esc", "advanced:window"), ("Search field", "font logo height text", "advanced:field"),
    ("Result list", "rows subtitles numbers icons", "advanced:list"), ("Ranking", "order limits fuzzy", "advanced:ranking"),
    ("Restore default settings", "reset delete data", "advanced:data"),
    ("Keys", "help", "help"), ("Usage", "statistics chart", "usage"), ("Backup", "restore version", "about"),
]

/// The settings window.
struct PreferencesView: View {
    @ObservedObject var model: Model
    @ObservedObject var hotKey: HotKey
    @ObservedObject var prefs = Prefs.shared
    @State private var section: String
    @State private var chosen: [String: String]
    @State private var query = ""
    @State private var mods = Mods.all()

    /// `open` is a page such as "general" or "features:web".
    init(model: Model, hotKey: HotKey, open: String?) {
        self.model = model
        self.hotKey = hotKey
        let parts = (open ?? "general").split(separator: ":").map(String.init)
        var start = ["features": "results", "access": "permissions", "advanced": "window"]
        if parts.count > 1 { start[parts[0]] = parts[1] }
        _section = State(initialValue: parts.first ?? "general")
        _chosen = State(initialValue: start)
    }

    var body: some View {
        RailStyle.current = RailPalette.named(prefs.s.tint)
        return RailShell("Vireo \(appVersion)", sections: [
            RailSection("general", "General", symbol: "magnifyingglass"),
            RailSection("features", "Features", symbol: "switch.2"),
            RailSection("access", "Access", symbol: "lock.shield.fill"),
            RailSection("mods", "Mods", symbol: "puzzlepiece.extension.fill"),
            RailSection("appearance", "Appearance", symbol: "paintpalette.fill"),
            RailSection("advanced", "Advanced", symbol: "slider.horizontal.3"),
            RailSection("usage", "Usage", symbol: "chart.xyaxis.line", bottom: true),
            RailSection("help", "Help", symbol: "questionmark.circle.fill", bottom: true),
            RailSection("about", "About", symbol: "info.circle.fill", bottom: true),
        ], selection: $section, query: $query) {
            content.overlay(alignment: .topTrailing) { searchResults }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            mods = Mods.all()
        }
    }

    @ViewBuilder private var searchResults: some View {
        let text = normalized(query.trimmingCharacters(in: .whitespaces))
        if !text.isEmpty {
            let found = Array(preferenceIndex.filter { normalized($0.0 + " " + $0.1).contains(text) }.prefix(10))
            VStack(alignment: .leading, spacing: 0) {
                if found.isEmpty { Text("Nothing found").foregroundStyle(.secondary).padding(8) }
                ForEach(found, id: \.0) { item in
                    Button {
                        let parts = item.2.split(separator: ":").map(String.init)
                        section = parts[0]
                        if parts.count > 1 { chosen[parts[0]] = parts[1] }
                        query = ""
                    } label: {
                        Text(item.0).frame(maxWidth: .infinity, alignment: .leading).padding(8).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: 300)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
            .shadow(radius: 10, y: 4)
            .padding(.trailing, 16)
            .padding(.top, 4)
        }
    }

    @ViewBuilder private var content: some View {
        switch section {
        case "features", "access", "advanced": columns(section)
        case "mods": page { ModsPage(mods: $mods) }
        case "appearance": AppearancePane()
        case "usage": UsagePane()
        case "help": FeaturePage("Help", detail: "Keys and words you can type.", app: "Tips") { HelpPane() }
        case "about": page { AboutPage() }
        default: GeneralPage(hotKey: hotKey)
        }
    }

    private func page<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        ScrollView { VStack(spacing: 4) { content() }.padding(20).frame(maxWidth: .infinity) }
    }

    private func columns(_ section: String) -> some View {
        let items = subPages[section] ?? []
        let current = items.first { $0.id == chosen[section] } ?? items[0]
        return HStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        Button { chosen[section] = item.id } label: {
                            HStack(spacing: 9) {
                                AppIconImage(item.app, size: 34)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title).font(.system(size: 13))
                                    Text(item.short).font(.system(size: 11)).opacity(0.65)
                                }
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .frame(height: 48)
                            .background(item.id == current.id ? Color.white.opacity(0.14) : .clear,
                                        in: RoundedRectangle(cornerRadius: 6))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
            }
            .frame(width: 236)
            .background(RailStyle.list)

            FeaturePage(current.title, detail: current.detail, app: current.app) {
                VStack(spacing: 4) { detail(section, current.id) }.padding(.top, 6)
            }
            .id(section + current.id)
        }
    }

    @ViewBuilder private func detail(_ section: String, _ id: String) -> some View {
        switch section {
        case "access": AccessPage(id: id)
        case "advanced": AdvancedPage(id: id, model: model)
        default: FeatureDetail(id: id, model: model, hotKey: hotKey)
        }
    }
}

private struct GeneralPage: View {
    @ObservedObject var hotKey: HotKey
    @ObservedObject var prefs = Prefs.shared
    @State private var loginItem = SMAppService.mainApp.status == .enabled
    @State private var loginError = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 4) {
                FormGroup("Startup") {
                    Check("When the Mac starts", "Start at login", Binding(get: { loginItem }, set: setLoginItem),
                          note: loginError.isEmpty ? nil : loginError)
                    Check("Menu bar", "Show the Vireo icon", $prefs.s.menuBarIcon)
                    FormRow("Running Vireo") { Button("Quit") { NSApp.terminate(nil) } }
                }
                FormGroup("Opening") {
                    FormRow("Vireo shortcut", note: hotKey.failed ? "This shortcut cannot be used, pick another."
                            : "Click and press a new shortcut.") {
                        Button { hotKey.record("main") } label: {
                            Text(hotKey.recording == "main" ? "Press a shortcut…" : prefs.s.keyLabel)
                                .font(.system(size: 17)).padding(.horizontal, 10)
                                .frame(width: 220, height: 34)
                                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }
                    Choice("Open on", $prefs.s.onMainScreen, [(false, "Screen with the mouse"), (true, "Main screen")])
                }
                FormGroup("Web") {
                    Choice("Search engine", $prefs.s.engine, engines.map { ($0.id, $0.name) })
                    Check("When I search", "Offer a web search", $prefs.s.webFallback)
                }
            }
            .padding(.top, 26)
            .padding(.bottom, 8)
            .frame(width: FormMetrics.width + 40)
            .background(RailStyle.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.14)))
            .padding(.vertical, 36)
            .frame(maxWidth: .infinity)
        }
        .background(RailStyle.tint)
    }

    private func setLoginItem(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = ""
        } catch {
            loginError = "Could not change it. Check Login Items."
        }
        loginItem = SMAppService.mainApp.status == .enabled
    }
}
