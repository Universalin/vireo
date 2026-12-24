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
        SubPage(id: "results", title: "Výchozí výsledky", short: "Druhy a počty", detail: "Co Vireo nabízí a kolik toho ukáže.", app: "Launchpad"),
        SubPage(id: "files", title: "Soubory a oblíbené", short: "Oblíbené, skryté", detail: "Co se ukazuje přednostně a co vůbec.", app: "Finder"),
        SubPage(id: "web", title: "Hledání na webu", short: "Vlastní adresy", detail: "Vlastní hledání přes klíčové slovo.", app: "Safari"),
        SubPage(id: "clipboard", title: "Historie schránky", short: "Historie kopírování", detail: "Co jsi kopíroval dřív, najdeš přes „c “.", app: "Notes"),
        SubPage(id: "snippets", title: "Snippety", short: "Uložené texty", detail: "Texty, které píšeš pořád dokola.", app: "Stickies"),
        SubPage(id: "calculator", title: "Kalkulačka", short: "Výpočty a převody", detail: "Počítá rovnou v poli hledání.", app: "Calculator"),
        SubPage(id: "dictionary", title: "Slovník", short: "Pravopis, významy", detail: "Napiš „def“ a slovo.", app: "Dictionary"),
        SubPage(id: "system", title: "Systém", short: "Příkazy a nastavení", detail: "Uspání, spořič, Koš a stránky Nastavení systému.", app: "System Settings"),
        SubPage(id: "shortcuts", title: "Zkratky", short: "Vlastní akce a klávesy", detail: "Otevři víc věcí jedním slovem nebo klávesou.", app: "Shortcuts"),
    ],
    "access": [
        SubPage(id: "permissions", title: "Oprávnění macOS", short: "Co povolil systém", detail: "Skutečný stav. Měnit ho můžeš jen ty v Nastavení systému.", app: "System Settings"),
        SubPage(id: "folders", title: "Složky", short: "Kde smí hledat", detail: "Soubory mimo povolené složky Vireo neukáže.", app: "Finder"),
        SubPage(id: "kinds", title: "Typy souborů", short: "Co smí ukázat", detail: "Vypnuté druhy se ve výsledcích neobjeví.", app: "Preview"),
        SubPage(id: "apps", title: "Appky", short: "Které nabízet", detail: "Složky s appkami a zakázané appky.", app: "Launchpad"),
        SubPage(id: "privacy", title: "Schránka a vkládání", short: "Kopírování, psaní", detail: "Co smí Vireo číst ze schránky a kam psát.", app: "Passwords"),
        SubPage(id: "actions", title: "Akce a web", short: "Co smí spouštět", detail: "Skripty, ukončování appek, prohlížeč a další.", app: "Terminal"),
    ],
    "advanced": [
        SubPage(id: "window", title: "Okno", short: "Umístění, zavírání", detail: "Kde se spouštěč objeví a kdy zmizí.", app: "Mission Control"),
        SubPage(id: "field", title: "Pole hledání", short: "Velikost, text, logo", detail: "Horní část spouštěče.", app: "TextEdit"),
        SubPage(id: "list", title: "Seznam výsledků", short: "Řádky a popisky", detail: "Jak vypadá a chová se seznam pod polem.", app: "Reminders"),
        SubPage(id: "ranking", title: "Řazení a hledání", short: "Pořadí, limity", detail: "Jak Vireo vybírá, co dát nahoru.", app: "Activity Monitor"),
        SubPage(id: "data", title: "Data a obnovení", short: "Mazání, výchozí", detail: "Všechno zůstává jen v tomto Macu.", app: "Disk Utility"),
    ],
]

/// Words the search field in the top bar can jump to: (what, extra words, page).
private let preferenceIndex: [(String, String, String)] = [
    ("Zkratka pro otevření", "klávesa hotkey mezerník", "general"), ("Spouštět po přihlášení", "start login", "general"),
    ("Ikona v horní liště", "menu", "general"), ("Vyhledávač", "google duckduckgo seznam web", "general"),
    ("Oprávnění macOS", "zpřístupnění disk oznámení automatizace", "access:permissions"),
    ("Povolené složky", "plocha dokumenty stažené zakázat soubory", "access:folders"),
    ("Typy souborů", "obrázky video hudba archivy skryté", "access:kinds"),
    ("Povolené appky", "zakázat aplikace složky", "access:apps"),
    ("Vkládání do appky", "paste schránka hesla ignorovat", "access:privacy"),
    ("Skripty a akce", "terminál finder ukončit web časovač", "access:actions"),
    ("Výsledky a jejich počet", "aplikace soubory", "features:results"), ("Oblíbené a skryté", "soubory", "features:files"),
    ("Vlastní hledání na webu", "adresy", "features:web"), ("Historie schránky", "kopírování clipboard", "features:clipboard"),
    ("Snippety", "texty", "features:snippets"), ("Kalkulačka", "počítání převody jednotek", "features:calculator"),
    ("Slovník", "def", "features:dictionary"), ("Systémové příkazy", "uspat koš nastavení", "features:system"),
    ("Vlastní zkratky", "akce prace", "features:shortcuts"), ("Módy a galerie", "pluginy rozšíření", "mods"),
    ("Styl a barvy", "vzhled téma", "appearance"), ("Průhlednost, stín a rozostření", "pozadí rámeček", "appearance"),
    ("Umístění okna", "monitor displej esc", "advanced:window"), ("Pole hledání", "písmo logo výška text", "advanced:field"),
    ("Seznam výsledků", "řádky podtitulky čísla ikony", "advanced:list"), ("Řazení", "pořadí limity fuzzy", "advanced:ranking"),
    ("Obnovit výchozí nastavení", "reset smazat data", "advanced:data"),
    ("Klávesy", "nápověda", "help"), ("Využití", "statistika graf", "usage"), ("Záloha", "obnovit verze", "about"),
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
            RailSection("general", "Obecné", symbol: "magnifyingglass"),
            RailSection("features", "Funkce", symbol: "switch.2"),
            RailSection("access", "Přístup", symbol: "lock.shield.fill"),
            RailSection("mods", "Módy", symbol: "puzzlepiece.extension.fill"),
            RailSection("appearance", "Vzhled", symbol: "paintpalette.fill"),
            RailSection("advanced", "Pokročilé", symbol: "slider.horizontal.3"),
            RailSection("usage", "Využití", symbol: "chart.xyaxis.line", bottom: true),
            RailSection("help", "Nápověda", symbol: "questionmark.circle.fill", bottom: true),
            RailSection("about", "O appce", symbol: "info.circle.fill", bottom: true),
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
                if found.isEmpty { Text("Nic nenalezeno").foregroundStyle(.secondary).padding(8) }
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
        case "help": FeaturePage("Nápověda", detail: "Klávesy a slova, která můžeš psát.", app: "Tips") { HelpPane() }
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
                FormGroup("Spuštění") {
                    Check("Po zapnutí Macu", "Spouštět po přihlášení", Binding(get: { loginItem }, set: setLoginItem),
                          note: loginError.isEmpty ? nil : loginError)
                    Check("Horní lišta", "Zobrazit ikonu Virea", $prefs.s.menuBarIcon)
                    FormRow("Běžící Vireo") { Button("Ukončit") { NSApp.terminate(nil) } }
                }
                FormGroup("Otevírání") {
                    FormRow("Zkratka Virea", note: hotKey.failed ? "Tuhle zkratku nejde použít, zvol jinou."
                            : "Klikni a stiskni novou zkratku.") {
                        Button { hotKey.record("main") } label: {
                            Text(hotKey.recording == "main" ? "Stiskni zkratku…" : prefs.s.keyLabel)
                                .font(.system(size: 17)).padding(.horizontal, 10)
                                .frame(width: 220, height: 34)
                                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }
                    Choice("Otevřít na", $prefs.s.onMainScreen, [(false, "Obrazovce s myší"), (true, "Hlavní obrazovce")])
                }
                FormGroup("Web") {
                    Choice("Vyhledávač", $prefs.s.engine, engines.map { ($0.id, $0.name) })
                    Check("Když hledám", "Nabídnout hledání na webu", $prefs.s.webFallback)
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
            loginError = "Nepodařilo se změnit. Zkontroluj Položky po přihlášení."
        }
        loginItem = SMAppService.mainApp.status == .enabled
    }
}
