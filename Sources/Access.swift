import SwiftUI
import ServiceManagement
import ApplicationServices

/// "Přístup": what macOS granted and what Vireo allows itself to do.
struct AccessPage: View {
    let id: String
    @ObservedObject var prefs = Prefs.shared
    @State private var trusted = AXIsProcessTrusted()
    @State private var fullDisk = AccessPage.hasFullDisk()

    var body: some View {
        switch id {
        case "folders": folders
        case "kinds": kinds
        case "apps": apps
        case "privacy": privacy
        case "actions": actions
        default: permissions
        }
    }

    /// Reading this file works only with Full Disk Access and never shows a prompt.
    private static func hasFullDisk() -> Bool {
        FileHandle(forReadingAtPath: NSHomeDirectory() + "/Library/Application Support/com.apple.TCC/TCC.db") != nil
    }

    private var permissions: some View {
        Group {
            FormGroup("Povolení od systému") {
                status("Zpřístupnění", trusted, "Jen pro vkládání textu rovnou do appky.", "Privacy_Accessibility")
                status("Úplný přístup k disku", fullDisk, "Vireo ho nepotřebuje. Klidně ho nech vypnutý.", "Privacy_AllFiles")
                pane("Soubory a složky", "Plocha, Dokumenty, Stažené a další.", "Privacy_FilesAndFolders")
                pane("Automatizace", "Ovládání jiných appek skripty z módů.", "Privacy_Automation")
                FormRow("Oznámení", note: "Časovač je posílá přes Editor skriptů.") {
                    Button("Otevřít…") { open("x-apple.systempreferences:com.apple.Notifications-Settings.extension") }
                }
                FormRow("Po přihlášení") {
                    badge(SMAppService.mainApp.status == .enabled, "Spouští se", "Nespouští se")
                    Button("Otevřít…") { open("x-apple.systempreferences:com.apple.LoginItems-Settings.extension") }
                }
            }
            FormGroup("Rychlá volba") {
                FormRow("Úsporný režim", note: "Vypne soubory, schránku, skripty, web a vkládání.") {
                    Button("Povolit jen appky") { lockDown() }
                }
                FormRow("Běžný režim", note: "Vrátí všechny přepínače v Přístupu na výchozí.") {
                    Button("Obnovit výchozí") { unlock() }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            trusted = AXIsProcessTrusted()
            fullDisk = AccessPage.hasFullDisk()
        }
    }

    private func badge(_ on: Bool, _ yes: String, _ no: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: on ? "checkmark.circle.fill" : "minus.circle.fill")
                .foregroundStyle(on ? Color.green : Color.gray)
            Text(on ? yes : no)
        }
        .frame(width: 130, alignment: .leading)
    }

    private func status(_ name: String, _ on: Bool, _ note: String, _ anchor: String) -> some View {
        FormRow(name, note: note) {
            badge(on, "Povoleno", "Nepovoleno")
            Button("Otevřít…") { open("x-apple.systempreferences:com.apple.preference.security?" + anchor) }
        }
    }

    private func pane(_ name: String, _ note: String, _ anchor: String) -> some View {
        FormRow(name, note: note) {
            Text("Spravuje macOS").foregroundStyle(.secondary).frame(width: 130, alignment: .leading)
            Button("Otevřít…") { open("x-apple.systempreferences:com.apple.preference.security?" + anchor) }
        }
    }

    private func lockDown() {
        var s = prefs.s
        s.files = false; s.folders = false; s.clipboard = false; s.snippetClipboard = false; s.pasteDirectly = false
        s.allowScripts = false; s.allowQuit = false; s.allowWeb = false; s.allowTerminal = false
        s.allowReveal = false; s.allowTimers = false; s.systemCommands = false; s.systemSettings = false
        prefs.s = s
    }

    private func unlock() {
        let d = Settings()
        var s = prefs.s
        s.files = d.files; s.folders = d.folders; s.clipboard = d.clipboard; s.snippetClipboard = d.snippetClipboard
        s.pasteDirectly = d.pasteDirectly; s.allowScripts = d.allowScripts; s.allowQuit = d.allowQuit
        s.allowWeb = d.allowWeb; s.allowTerminal = d.allowTerminal; s.allowReveal = d.allowReveal
        s.allowTimers = d.allowTimers; s.systemCommands = d.systemCommands; s.systemSettings = d.systemSettings
        s.wholeHome = d.wholeHome; s.hiddenFiles = d.hiddenFiles; s.libraryFiles = d.libraryFiles
        s.skippedKinds = d.skippedKinds; s.skippedAppFolders = d.skippedAppFolders
        prefs.s = s
    }

    private var folders: some View {
        let home = NSHomeDirectory()
        let standard: [(String, String)] = [
            ("Plocha", home + "/Desktop"), ("Dokumenty", home + "/Documents"), ("Stažené", home + "/Downloads"),
            ("Obrázky", home + "/Pictures"), ("Filmy", home + "/Movies"), ("Hudba", home + "/Music"),
            ("iCloud Drive", home + "/Library/Mobile Documents/com~apple~CloudDocs"),
        ]
        let ownRoots = Binding<[String]>(
            get: { prefs.s.fileRoots.filter { root in !standard.contains { $0.1 == root } } },
            set: { own in
                prefs.s.fileRoots = prefs.s.fileRoots.filter { root in standard.contains { $0.1 == root } } + own
            })
        return Group {
            FormGroup("Rozsah") {
                Choice("Vireo smí hledat", $prefs.s.wholeHome,
                       [(true, "V celé domovské složce"), (false, "Jen ve vybraných")])
                Check("Soubory", "Hledat soubory", $prefs.s.files)
                Check("Složky", "Hledat složky", $prefs.s.folders)
            }
            FormGroup("Vybrané složky") {
                ForEach(standard, id: \.1) { item in
                    Check(item.0, "Povolit", $prefs.s.fileRoots.contains(item.1))
                }
            }
            .disabled(prefs.s.wholeHome)
            .opacity(prefs.s.wholeHome ? 0.45 : 1)
            if !prefs.s.wholeHome {
                FormGroup("Další povolené složky") { PathList(paths: ownRoots, empty: "Žádné další složky.") }
            }
            FormGroup("Zakázané složky (vždy vynechat)") {
                PathList(paths: $prefs.s.excludedFolders, empty: "Nic není zakázané.")
            }
            FormGroup("Skrytá místa") {
                Check("Skryté soubory", "Zahrnout (začínají tečkou)", $prefs.s.hiddenFiles)
                Check("Knihovna", "Zahrnout složku Library", $prefs.s.libraryFiles)
            }
        }
    }

    private var kinds: some View {
        Group {
            FormGroup("Povolené druhy") {
                ForEach(fileKinds, id: \.id) { item in
                    Check(item.name, "Ukazovat", $prefs.s.skippedKinds.contains(item.id, inverted: true))
                }
            }
            FormGroup("Všechny najednou") {
                FormRow("Druhy souborů") {
                    Button("Povolit vše") { prefs.s.skippedKinds = [] }
                    Button("Zakázat vše") { prefs.s.skippedKinds = fileKinds.map(\.id) }
                }
            }
        }
        .disabled(!prefs.s.files)
    }

    private var apps: some View {
        let names = [
            "/Applications": "Aplikace", "/Applications/Utilities": "Nástroje",
            "/System/Applications": "Appky od Applu", "/System/Applications/Utilities": "Systémové nástroje",
            NSHomeDirectory() + "/Applications": "Moje aplikace", coreServices: "Vnitřní části systému",
        ]
        return Group {
            FormGroup("Appky") {
                Check("Výsledky", "Nabízet appky", $prefs.s.apps)
            }
            FormGroup("Prohledávané složky") {
                ForEach(standardAppFolders, id: \.self) { folder in
                    Check(names[folder] ?? folder, "Prohledávat", $prefs.s.skippedAppFolders.contains(folder, inverted: true))
                }
            }
            FormGroup("Další složky s appkami") {
                PathList(paths: $prefs.s.extraAppFolders, empty: "Žádné další složky.")
            }
            FormGroup("Zakázané appky a soubory") {
                PathList(paths: $prefs.s.hidden, empty: "Nic není zakázané.", apps: true)
            }
        }
    }

    private var privacy: some View {
        Group {
            FormGroup("Čtení schránky") {
                Check("Historie", "Ukládat zkopírované texty", $prefs.s.clipboard)
                Check("Snippety", "Smí vložit obsah schránky", $prefs.s.snippetClipboard, note: "Zástupný text {schranka}.")
                FormRow("Hesla") {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                    Text("Tajné položky se neukládají nikdy").foregroundStyle(.secondary)
                }
            }
            FormGroup("Psaní do appek") {
                Check("Vkládání", "Vložit rovnou do appky", $prefs.s.pasteDirectly, note: "Potřebuje Zpřístupnění.")
            }
            FormGroup("Z těchto appek historii neukládat") {
                PathList(paths: $prefs.s.ignoredApps, empty: "Ukládá se ze všech appek.", apps: true)
            }
        }
    }

    private var actions: some View {
        Group {
            FormGroup("Spouštění") {
                Check("Skriptové módy", "Povolit", $prefs.s.allowScripts, note: "Skript může na Macu dělat cokoliv.")
                Check("Ukončování appek", "Povolit „ukoncit“", $prefs.s.allowQuit)
                Check("Systémové příkazy", "Povolit uspání, Koš a další", $prefs.s.systemCommands)
                Check("Nastavení systému", "Otevírat jeho stránky", $prefs.s.systemSettings)
                Check("Časovače", "Povolit upozornění", $prefs.s.allowTimers)
            }
            FormGroup("Jiné appky") {
                Check("Internet", "Otevírat adresy v prohlížeči", $prefs.s.allowWeb,
                      note: "Vypne hledání na webu i webové módy.")
                Check("Finder", "Ukázat soubor ve Finderu", $prefs.s.allowReveal)
                Check("Terminál", "Otevřít složku v Terminálu", $prefs.s.allowTerminal)
                Check("Slovník", "Otevírat slova", $prefs.s.dictionary)
            }
        }
    }
}
