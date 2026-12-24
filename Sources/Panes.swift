import SwiftUI

/// "Features": the settings of each feature.
struct FeatureDetail: View {
    let id: String
    let model: Model
    @ObservedObject var hotKey: HotKey
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        switch id {
        case "files": files
        case "web": web
        case "clipboard": clipboard
        case "snippets": snippets
        case "calculator": calculator
        case "dictionary": dictionary
        case "system": system
        case "shortcuts": shortcuts
        default: results
        }
    }

    private func examples(_ rows: [(String, String)]) -> some View {
        FormGroup("Examples") {
            ForEach(rows, id: \.0) { row in
                FormRow(row.1) { Text(row.0).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary) }
            }
        }
    }

    private var results: some View {
        Group {
            FormGroup("Apps and utilities") {
                Check("Applications", "Offer", $prefs.s.apps)
                Check("System Settings", "Offer", $prefs.s.systemSettings)
                Check("System commands", "Offer", $prefs.s.systemCommands)
                Check("Calculator", "Calculate in the field", $prefs.s.calculator)
                Check("Unit conversion", "Convert in the field", $prefs.s.units)
                Check("Dictionary", "Look up with “def”", $prefs.s.dictionary)
            }
            FormGroup("Files and web") {
                Check("Files", "Offer", $prefs.s.files)
                Check("Folders", "Offer", $prefs.s.folders)
                Check("Favorites", "Show in the empty field", $prefs.s.favoritesOnEmpty)
                Check("Web search", "Offer at the end of the list", $prefs.s.webFallback)
            }
            FormGroup("Counts") {
                Choice("Rows at once", $prefs.s.maxResults, (3...12).map { ($0, "\($0)") })
                Choice("Maximum apps", $prefs.s.maxApps, [3, 5, 7, 9].map { ($0, "\($0)") })
                Choice("Maximum files", $prefs.s.maxFiles, [2, 4, 6, 8, 10].map { ($0, "\($0)") })
            }
        }
    }

    private var files: some View {
        Group {
            FormGroup("Favorites") {
                PathList(paths: $prefs.s.favorites, empty: "Add them here or with Tab on a result.", apps: true)
            }
            FormGroup("Hidden from results") {
                PathList(paths: $prefs.s.hidden, empty: "Hide them here or with Tab on a result.", apps: true)
            }
        }
    }

    private var web: some View {
        Group {
            FormGroup("Default search engine") {
                Choice("Search engine", $prefs.s.engine, engines.map { ($0.id, $0.name) })
                Check("When I search", "Offer a web search", $prefs.s.webFallback)
                FormRow("Custom searches", note: "{query} in the address stands for your query.") {
                    Button("Add new") { prefs.s.webSearches.insert(WebSearch(keyword: "", name: "", url: "https://"), at: 0) }
                }
            }
            FormGroup("Keyword · name · address") {
                ForEach($prefs.s.webSearches) { $item in
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            TextField("zkratka", text: $item.keyword).frame(width: 90)
                            TextField("name", text: $item.name)
                            remove("Delete search") { prefs.s.webSearches.removeAll { $0.id == item.id } }
                        }
                        TextField("https://…{query}", text: $item.url).font(.system(size: 11))
                    }
                    .textFieldStyle(.roundedBorder).labelsHidden()
                    .frame(width: 440)
                    .padding(.bottom, 8)
                }
            }
        }
    }

    private func remove(_ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }

    private var clipboard: some View {
        Group {
            FormGroup("Storage") {
                Check("History", "Save copied texts", $prefs.s.clipboard)
                Choice("Items to keep", $prefs.s.clipboardSize, [20, 50, 100, 200, 500].map { ($0, "\($0)") })
                Choice("Longest text", $prefs.s.clipboardLength,
                       [(2_000, "2,000 characters"), (20_000, "20,000 characters"), (100_000, "100,000 characters")])
                Check("When Vireo quits", "Clear history", $prefs.s.clearOnQuit)
                FormRow("Delete all", note: "Saved only on this Mac, unencrypted.") {
                    Button("Delete history") { model.engine.history.clear() }
                }
            }
            examples([("c ", "Show history"), ("⌘S", "Save as snippet")])
        }
    }

    private var snippets: some View {
        Group {
            FormGroup("Snippets") {
                FormRow("New text", note: "Type “s ” in the field and Enter copies the text.") {
                    Button("Add") { prefs.snippets.insert(Snippet(name: "New snippet", text: ""), at: 0) }
                }
                Check("Clipboard contents", "Allow {clipboard}", $prefs.s.snippetClipboard)
            }
            FormGroup("Saved texts") {
                if prefs.snippets.isEmpty { Note("None yet.") }
                ForEach($prefs.snippets) { $snippet in
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            TextField("name", text: $snippet.name)
                            remove("Delete snippet") { prefs.snippets.removeAll { $0.id == snippet.id } }
                        }
                        TextField("text", text: $snippet.text, axis: .vertical).lineLimit(2...5)
                    }
                    .textFieldStyle(.roundedBorder).labelsHidden()
                    .frame(width: 440)
                    .padding(.bottom, 8)
                }
            }
            examples([("{date}", "Today's date"), ("{time}", "Time"), ("{clipboard}", "Clipboard contents")])
        }
    }

    private var calculator: some View {
        Group {
            FormGroup("Options") {
                Check("Calculations", "Calculate in the search field", $prefs.s.calculator, note: "Enter copies the result.")
                Check("Units", "Convert units", $prefs.s.units)
            }
            examples([("(12+8)*3", "Calculation"), ("500*21%", "Percent"), ("12 km to mi", "Distance"), ("70 kg to lb", "Weight")])
        }
    }

    private var dictionary: some View {
        Group {
            FormGroup("Options") {
                Check("Dictionary", "Looking up words", $prefs.s.dictionary, note: "Opens the Dictionary app.")
            }
            examples([("def apple", "Meaning"), ("def friendly", "Spelling")])
        }
    }

    private var system: some View {
        Group {
            FormGroup("Options") {
                Check("Commands", "Offer system commands", $prefs.s.systemCommands)
                Check("System Settings", "Offer its pages", $prefs.s.systemSettings)
                Check("Running apps", "Quit them with “quit”", $prefs.s.allowQuit)
            }
            examples([("sleep", "Puts the Mac to sleep"), ("trash", "Opens the Trash"), ("wifi", "Wi-Fi settings"), ("quit safari", "Quits the app")])
        }
    }

    private var shortcuts: some View {
        Group {
            FormGroup("Custom shortcuts") {
                FormRow("New shortcut", note: "Opens apps, folders or websites at once.") {
                    Button("Add") { prefs.s.actions.insert(Action(), at: 0) }
                }
            }
            ForEach($prefs.s.actions) { $action in
                FormGroup(action.name.isEmpty ? "Shortcut" : action.name) {
                    FormRow("Name") { field("name", $action.name) }
                    FormRow("Keyword") { field("e.g. work", $action.keyword) }
                    FormRow("Key") {
                        Button(hotKey.recording == action.id.uuidString ? "Press a shortcut…" : action.keyLabel ?? "Set") {
                            hotKey.record(action.id.uuidString)
                        }
                        if action.keyCode != nil {
                            Button("Cancel") {
                                action.keyCode = nil
                                action.modifiers = nil
                                action.keyLabel = nil
                                hotKey.register()
                            }
                        }
                    }
                    ForEach(Array(action.targets.enumerated()), id: \.offset) { index, _ in
                        HStack(spacing: 8) {
                            TextField("/Applications/…, ~/folder, https://…", text: Binding(
                                get: { index < action.targets.count ? action.targets[index] : "" },
                                set: { if index < action.targets.count { action.targets[index] = $0 } }))
                                .textFieldStyle(.roundedBorder).labelsHidden()
                            remove("Remove target") { action.targets.remove(at: index) }
                        }
                        .frame(width: 440)
                    }
                    HStack(spacing: 8) {
                        Button("Add app…") { action.targets += choose() }
                        Button("Add address") { action.targets.append("https://") }
                        Button("Delete shortcut") {
                            prefs.s.actions.removeAll { $0.id == action.id }
                            hotKey.register()
                        }
                    }
                }
            }
        }
    }

    private func field(_ placeholder: String, _ text: Binding<String>) -> some View {
        TextField(placeholder, text: text).textFieldStyle(.roundedBorder).labelsHidden().frame(width: 220)
    }

    private func choose() -> [String] {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        return panel.runModal() == .OK ? panel.urls.map(\.path) : []
    }
}

struct ModsPage: View {
    @Binding var mods: [Mod]
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        FormGroup("Installed") {
            ForEach(mods, id: \.folder) { mod in
                let key = mod.folder.lastPathComponent
                Check(mod.name, "On  (\(mod.keyword))", $prefs.s.disabledMods.contains(key, inverted: true))
            }
        }
        FormGroup("Custom mod") {
            Check("Scripts", "Allow script mods", $prefs.s.allowScripts,
                  note: "A script can do anything on your Mac. Do not trust strangers' scripts.")
            FormRow("Mods folder") {
                Button("Open") { NSWorkspace.shared.open(Mods.folder) }
                Button("Create new") {
                    if let dir = Mods.create() { NSWorkspace.shared.open(dir) }
                    mods = Mods.all()
                }
            }
        }
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(gallery) { idea in card(idea) }
        }
    }

    private func card(_ idea: ModIdea) -> some View {
        let installed = mods.contains { $0.folder.lastPathComponent == idea.id }
        return VStack(spacing: 6) {
            AppIconImage(idea.app, size: 48)
            Text(idea.name).font(.system(size: 12, weight: .semibold)).multilineTextAlignment(.center)
                .lineLimit(2).frame(height: 30)
            Text(idea.detail).font(.system(size: 10)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).lineLimit(2).frame(height: 26, alignment: .top)
            Button(installed ? "Added" : "Add") {
                Mods.install(idea)
                mods = Mods.all()
            }
            .disabled(installed)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(RailStyle.card, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.11)))
    }
}

struct AboutPage: View {
    @ObservedObject var prefs = Prefs.shared
    @State private var message = ""

    private struct Backup: Codable { var settings: Settings; var snippets: [Snippet] }

    var body: some View {
        VStack(spacing: 6) {
            Mark(size: 88)
            Text("Vireo").font(.title2.weight(.semibold))
            Text("Version \(appVersion) · launched \(prefs.s.launches)×").foregroundStyle(.secondary)
            Text("A launcher for macOS. Everything stays on your Mac.").font(.callout).foregroundStyle(.secondary)
        }
        .padding(.vertical, 18)
        FormGroup("Backup") {
            FormRow("Back up", note: message.isEmpty ? "Settings and snippets, without clipboard history." : message) {
                Button("Save to file…") { export() }
            }
            FormRow("Restore", note: "Overwrites the current ones. Only use a file you trust.") {
                Button("Choose file…") { restore() }
            }
        }
    }

    private func export() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "vireo-zaloha.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try JSONEncoder().encode(Backup(settings: prefs.s, snippets: prefs.snippets)).write(to: url, options: .atomic)
            message = "Saved."
        } catch { message = "Saving failed." }
    }

    private func restore() {
        let panel = NSOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url), let backup = try? JSONDecoder().decode(Backup.self, from: data) else {
            message = "This is not a Vireo backup."
            return
        }
        prefs.s = backup.settings
        prefs.snippets = backup.snippets
        message = "Restored."
    }
}

struct HelpPane: View {
    private let keys: [(String, String)] = [
        ("↑ ↓", "Selection"), ("↩", "Run"), ("⌘1 to ⌘9", "Run by number"), ("⇥", "More actions with a result"),
        ("⌘L", "Large type"), ("⌘S", "Save from clipboard as snippet"), ("⌘,", "Settings"), ("Esc", "Back or close"),
    ]
    private let words: [(String, String)] = [
        ("c", "Clipboard history"), ("s", "Snippets"), ("e heart", "Emoji"), ("def word", "Dictionary"),
        ("time tokyo", "Time elsewhere in the world"), ("pass 20", "Strong random password"), ("#ff8800", "Color in RGB"), ("quit", "Quit a running app"), ("mods", "Mods"), ("style", "Styles"),
    ]

    var body: some View {
        VStack(spacing: 4) {
            table("Keys", keys)
            table("Words in the field (word, then a space)", words)
        }
        .padding(.top, 6)
    }

    private func table(_ title: String, _ rows: [(String, String)]) -> some View {
        FormGroup(title) {
            ForEach(rows, id: \.0) { row in
                FormRow(row.1) { Text(row.0).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary) }
            }
        }
    }
}
