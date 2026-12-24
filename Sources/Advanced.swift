import SwiftUI

/// "Pokročilé": fine control over the launcher.
struct AdvancedPage: View {
    let id: String
    let model: Model
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        switch id {
        case "field": field
        case "list": list
        case "ranking": ranking
        case "data": data
        default: window
        }
    }

    private var window: some View {
        Group {
            FormGroup("Umístění") {
                Choice("Otevřít na", $prefs.s.onMainScreen, [(false, "Obrazovce s myší"), (true, "Hlavní obrazovce")])
                SliderRow("Zleva doprava", $prefs.s.offsetX, 0...1, 0.01, unit: "%")
                SliderRow("Odsazení shora", $prefs.s.position, 0.05...0.4, 0.01, unit: "%")
                SliderRow("Šířka", $prefs.s.width, 480...900, 20)
                FormRow("Na střed") { Button("Vycentrovat") { prefs.s.offsetX = 0.5 } }
            }
            FormGroup("Zavírání") {
                Check("Klik jinam", "Zavřít spouštěč", $prefs.s.closeOnClickAway)
                Check("Klávesa Esc", "Nejdřív smazat text", $prefs.s.escClears)
                Check("Poslední dotaz", "Nechat v poli", $prefs.s.keepQuery)
            }
        }
    }

    private var field: some View {
        Group {
            FormGroup("Rozměry") {
                SliderRow("Výška pole", $prefs.s.fieldHeight, 40...72, 2)
                SliderRow("Velikost písma", $prefs.s.fieldSize, 18...40, 1)
            }
            FormGroup("Obsah") {
                Check("Logo", "Zobrazit vedle pole", $prefs.s.showLogo)
                FormRow("Text v prázdném poli") {
                    TextField("např. Hledej…", text: $prefs.s.hint).textFieldStyle(.roundedBorder).labelsHidden()
                        .frame(width: 220)
                }
                Check("Prázdné pole", "Ukazovat oblíbené", $prefs.s.favoritesOnEmpty)
            }
        }
    }

    private var list: some View {
        Group {
            FormGroup("Řádky") {
                Choice("Najednou vidět", $prefs.s.maxResults, (3...12).map { ($0, "\($0)") })
                SliderRow("Výška řádku", $prefs.s.rowHeight, 34...64, 2)
                SliderRow("Mezera mezi řádky", $prefs.s.rowSpacing, 0...10, 1)
                SliderRow("Velikost písma", $prefs.s.titleSize, 13...24, 1)
                SliderRow("Okraj kolem ikony", $prefs.s.iconInset, 6...24, 1)
            }
            FormGroup("Popisky") {
                Check("Podtitulky", "Zobrazit", $prefs.s.showSubtitles)
                Check("Čísla ⌘1 až ⌘9", "Zobrazit", $prefs.s.showNumbers)
                Check("Šipky", "Z konce skočit na začátek", $prefs.s.wrapSelection)
            }
        }
    }

    private var ranking: some View {
        Group {
            FormGroup("Pořadí") {
                Check("Časté appky", "Řadit výš", $prefs.s.rankByUsage)
                Check("Volná shoda", "Najít i z písmen na přeskáčku", $prefs.s.fuzzy, note: "Například „fctm“ najde FaceTime.")
            }
            FormGroup("Limity") {
                Choice("Nejvíc appek", $prefs.s.maxApps, [3, 5, 7, 9].map { ($0, "\($0)") })
                Choice("Nejvíc souborů", $prefs.s.maxFiles, [2, 4, 6, 8, 10].map { ($0, "\($0)") })
                Choice("Soubory hledat od", $prefs.s.fileLetters, [(2, "2 písmen"), (3, "3 písmen"), (4, "4 písmen"), (5, "5 písmen")])
            }
        }
    }

    private var data: some View {
        Group {
            FormGroup("Schránka") {
                Choice("Kolik položek držet", $prefs.s.clipboardSize, [20, 50, 100, 200, 500].map { ($0, "\($0)") })
                Choice("Nejdelší text", $prefs.s.clipboardLength,
                       [(2_000, "2 000 znaků"), (20_000, "20 000 znaků"), (100_000, "100 000 znaků")])
                Check("Po ukončení Virea", "Historii smazat", $prefs.s.clearOnQuit)
                FormRow("Historie") { Button("Smazat teď") { model.engine.history.clear() } }
            }
            FormGroup("Obnovení") {
                FormRow("Statistika využití") {
                    Button("Vynulovat…") {
                        guard confirm("Vynulovat statistiku využití?") else { return }
                        var s = prefs.s
                        s.usageDays = [:]
                        s.launches = 0
                        prefs.s = s
                    }
                }
                FormRow("Všechny volby", note: "Zkratky, hledání, snippety a seznamy zůstanou.") {
                    Button("Obnovit výchozí…") { resetAll() }
                }
                FormRow("Data") { Button("Otevřít složku…") { NSWorkspace.shared.open(appHome) } }
            }
        }
    }

    private func confirm(_ question: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = question
        alert.informativeText = "Tohle nejde vrátit."
        alert.addButton(withTitle: "Zrušit")
        alert.addButton(withTitle: "Ano")
        return alert.runModal() == .alertSecondButtonReturn
    }

    private func resetAll() {
        guard confirm("Vrátit všechny volby na výchozí?") else { return }
        let old = prefs.s
        var s = Settings()
        s.sitesAdded = true
        s.webSearches = old.webSearches
        s.actions = old.actions
        s.favorites = old.favorites
        s.hidden = old.hidden
        s.excludedFolders = old.excludedFolders
        s.ignoredApps = old.ignoredApps
        s.disabledMods = old.disabledMods
        s.usageDays = old.usageDays
        s.launches = old.launches
        prefs.s = s
    }
}
