import SwiftUI

/// "Funkce": the settings of each feature.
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
        FormGroup("Příklady") {
            ForEach(rows, id: \.0) { row in
                FormRow(row.1) { Text(row.0).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary) }
            }
        }
    }

    private var results: some View {
        Group {
            FormGroup("Appky a nástroje") {
                Check("Aplikace", "Nabízet", $prefs.s.apps)
                Check("Nastavení systému", "Nabízet", $prefs.s.systemSettings)
                Check("Systémové příkazy", "Nabízet", $prefs.s.systemCommands)
                Check("Kalkulačka", "Počítat v poli", $prefs.s.calculator)
                Check("Převody jednotek", "Převádět v poli", $prefs.s.units)
                Check("Slovník", "Hledat přes „def“", $prefs.s.dictionary)
            }
            FormGroup("Soubory a web") {
                Check("Soubory", "Nabízet", $prefs.s.files)
                Check("Složky", "Nabízet", $prefs.s.folders)
                Check("Oblíbené", "Ukázat v prázdném poli", $prefs.s.favoritesOnEmpty)
                Check("Hledání na webu", "Nabídnout na konci seznamu", $prefs.s.webFallback)
            }
            FormGroup("Počty") {
                Choice("Řádků najednou", $prefs.s.maxResults, (3...12).map { ($0, "\($0)") })
                Choice("Nejvíc appek", $prefs.s.maxApps, [3, 5, 7, 9].map { ($0, "\($0)") })
                Choice("Nejvíc souborů", $prefs.s.maxFiles, [2, 4, 6, 8, 10].map { ($0, "\($0)") })
            }
        }
    }

    private var files: some View {
        Group {
            FormGroup("Oblíbené") {
                PathList(paths: $prefs.s.favorites, empty: "Přidáš je tady nebo přes Tab u výsledku.", apps: true)
            }
            FormGroup("Skryté z výsledků") {
                PathList(paths: $prefs.s.hidden, empty: "Skryješ je tady nebo přes Tab u výsledku.", apps: true)
            }
        }
    }

    private var web: some View {
        Group {
            FormGroup("Výchozí vyhledávač") {
                Choice("Vyhledávač", $prefs.s.engine, engines.map { ($0.id, $0.name) })
                Check("Když hledám", "Nabídnout hledání na webu", $prefs.s.webFallback)
                FormRow("Vlastní hledání", note: "V adrese zastupuje dotaz {query}.") {
                    Button("Přidat nové") { prefs.s.webSearches.insert(WebSearch(keyword: "", name: "", url: "https://"), at: 0) }
                }
            }
            FormGroup("Zkratka · název · adresa") {
                ForEach($prefs.s.webSearches) { $item in
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            TextField("zkratka", text: $item.keyword).frame(width: 90)
                            TextField("název", text: $item.name)
                            remove("Smazat hledání") { prefs.s.webSearches.removeAll { $0.id == item.id } }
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
            FormGroup("Ukládání") {
                Check("Historie", "Ukládat zkopírované texty", $prefs.s.clipboard)
                Choice("Kolik položek držet", $prefs.s.clipboardSize, [20, 50, 100, 200, 500].map { ($0, "\($0)") })
                Choice("Nejdelší text", $prefs.s.clipboardLength,
                       [(2_000, "2 000 znaků"), (20_000, "20 000 znaků"), (100_000, "100 000 znaků")])
                Check("Po ukončení Virea", "Historii smazat", $prefs.s.clearOnQuit)
                FormRow("Smazat vše", note: "Ukládá se jen v tomto Macu, nešifrovaně.") {
                    Button("Smazat historii") { model.engine.history.clear() }
                }
            }
            examples([("c ", "Ukázat historii"), ("⌘S", "Uložit jako snippet")])
        }
    }

    private var snippets: some View {
        Group {
            FormGroup("Snippety") {
                FormRow("Nový text", note: "V poli napiš „s “ a Enter text zkopíruje.") {
                    Button("Přidat") { prefs.snippets.insert(Snippet(name: "Nový snippet", text: ""), at: 0) }
                }
                Check("Obsah schránky", "Povolit {schranka}", $prefs.s.snippetClipboard)
            }
            FormGroup("Uložené texty") {
                if prefs.snippets.isEmpty { Note("Zatím žádné.") }
                ForEach($prefs.snippets) { $snippet in
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            TextField("název", text: $snippet.name)
                            remove("Smazat snippet") { prefs.snippets.removeAll { $0.id == snippet.id } }
                        }
                        TextField("text", text: $snippet.text, axis: .vertical).lineLimit(2...5)
                    }
                    .textFieldStyle(.roundedBorder).labelsHidden()
                    .frame(width: 440)
                    .padding(.bottom, 8)
                }
            }
            examples([("{datum}", "Dnešní datum"), ("{cas}", "Čas"), ("{schranka}", "Obsah schránky")])
        }
    }

    private var calculator: some View {
        Group {
            FormGroup("Volby") {
                Check("Výpočty", "Počítat v poli hledání", $prefs.s.calculator, note: "Enter výsledek zkopíruje.")
                Check("Jednotky", "Převádět jednotky", $prefs.s.units)
            }
            examples([("(12+8)*3", "Výpočet"), ("500*21%", "Procenta"), ("12 km na mi", "Vzdálenost"), ("70 kg na lb", "Váha")])
        }
    }

    private var dictionary: some View {
        Group {
            FormGroup("Volby") {
                Check("Slovník", "Hledat slova", $prefs.s.dictionary, note: "Otevře se aplikace Slovník.")
            }
            examples([("def apple", "Význam"), ("def přívětivý", "Pravopis")])
        }
    }

    private var system: some View {
        Group {
            FormGroup("Volby") {
                Check("Příkazy", "Nabízet systémové příkazy", $prefs.s.systemCommands)
                Check("Nastavení systému", "Nabízet jeho stránky", $prefs.s.systemSettings)
                Check("Běžící appky", "Ukončovat přes „ukoncit“", $prefs.s.allowQuit)
            }
            examples([("uspat", "Uspí Mac"), ("koš", "Otevře Koš"), ("wifi", "Nastavení Wi-Fi"), ("ukoncit safari", "Ukončí appku")])
        }
    }

    private var shortcuts: some View {
        Group {
            FormGroup("Vlastní zkratky") {
                FormRow("Nová zkratka", note: "Otevře naráz appky, složky nebo weby.") {
                    Button("Přidat") { prefs.s.actions.insert(Action(), at: 0) }
                }
            }
            ForEach($prefs.s.actions) { $action in
                FormGroup(action.name.isEmpty ? "Zkratka" : action.name) {
                    FormRow("Název") { field("název", $action.name) }
                    FormRow("Klíčové slovo") { field("např. prace", $action.keyword) }
                    FormRow("Klávesa") {
                        Button(hotKey.recording == action.id.uuidString ? "Stiskni zkratku…" : action.keyLabel ?? "Nastavit") {
                            hotKey.record(action.id.uuidString)
                        }
                        if action.keyCode != nil {
                            Button("Zrušit") {
                                action.keyCode = nil
                                action.modifiers = nil
                                action.keyLabel = nil
                                hotKey.register()
                            }
                        }
                    }
                    ForEach(Array(action.targets.enumerated()), id: \.offset) { index, _ in
                        HStack(spacing: 8) {
                            TextField("/Applications/…, ~/složka, https://…", text: Binding(
                                get: { index < action.targets.count ? action.targets[index] : "" },
                                set: { if index < action.targets.count { action.targets[index] = $0 } }))
                                .textFieldStyle(.roundedBorder).labelsHidden()
                            remove("Odebrat cíl") { action.targets.remove(at: index) }
                        }
                        .frame(width: 440)
                    }
                    HStack(spacing: 8) {
                        Button("Přidat appku…") { action.targets += choose() }
                        Button("Přidat adresu") { action.targets.append("https://") }
                        Button("Smazat zkratku") {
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
        FormGroup("Nainstalované") {
            ForEach(mods, id: \.folder) { mod in
                let key = mod.folder.lastPathComponent
                Check(mod.name, "Zapnuto  (\(mod.keyword))", $prefs.s.disabledMods.contains(key, inverted: true))
            }
        }
        FormGroup("Vlastní mód") {
            Check("Skripty", "Povolit skriptové módy", $prefs.s.allowScripts,
                  note: "Skript může na Macu dělat cokoliv. Cizím nevěř naslepo.")
            FormRow("Složka s módy") {
                Button("Otevřít") { NSWorkspace.shared.open(Mods.folder) }
                Button("Vytvořit nový") {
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
            Button(installed ? "Přidáno" : "Přidat") {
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
            Text("Verze \(appVersion) · spuštěno \(prefs.s.launches)×").foregroundStyle(.secondary)
            Text("Spouštěč pro macOS. Vše zůstává v tvém Macu.").font(.callout).foregroundStyle(.secondary)
        }
        .padding(.vertical, 18)
        FormGroup("Záloha") {
            FormRow("Zálohovat", note: message.isEmpty ? "Nastavení a snippety, bez historie schránky." : message) {
                Button("Uložit do souboru…") { export() }
            }
            FormRow("Obnovit", note: "Přepíše současné. Jen ze souboru, kterému věříš.") {
                Button("Vybrat soubor…") { restore() }
            }
        }
    }

    private func export() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "vireo-zaloha.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try JSONEncoder().encode(Backup(settings: prefs.s, snippets: prefs.snippets)).write(to: url, options: .atomic)
            message = "Uloženo."
        } catch { message = "Uložení se nepovedlo." }
    }

    private func restore() {
        let panel = NSOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url), let backup = try? JSONDecoder().decode(Backup.self, from: data) else {
            message = "Tohle není záloha Virea."
            return
        }
        prefs.s = backup.settings
        prefs.snippets = backup.snippets
        message = "Obnoveno."
    }
}

struct HelpPane: View {
    private let keys: [(String, String)] = [
        ("↑ ↓", "Výběr"), ("↩", "Spustit"), ("⌘1 až ⌘9", "Spustit podle čísla"), ("⇥", "Další akce s výsledkem"),
        ("⌘L", "Velké písmo"), ("⌘S", "Uložit ze schránky jako snippet"), ("⌘,", "Nastavení"), ("Esc", "Zpět nebo zavřít"),
    ]
    private let words: [(String, String)] = [
        ("c", "Historie schránky"), ("s", "Snippety"), ("e heart", "Emoji"), ("def slovo", "Slovník"),
        ("svet tokyo", "Čas jinde ve světě"), ("heslo 20", "Silné náhodné heslo"), ("#ff8800", "Barva v RGB"), ("ukoncit", "Ukončit běžící appku"), ("mody", "Módy"), ("styl", "Styly"),
    ]

    var body: some View {
        VStack(spacing: 4) {
            table("Klávesy", keys)
            table("Slova v poli (za slovem mezera)", words)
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
