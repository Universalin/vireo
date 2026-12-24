import SwiftUI

/// "Advanced": fine control over the launcher.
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
            FormGroup("Position") {
                Choice("Open on", $prefs.s.onMainScreen, [(false, "Screen with the mouse"), (true, "Main screen")])
                SliderRow("Left to right", $prefs.s.offsetX, 0...1, 0.01, unit: "%")
                SliderRow("Distance from top", $prefs.s.position, 0.05...0.4, 0.01, unit: "%")
                SliderRow("Width", $prefs.s.width, 480...900, 20)
                FormRow("Center") { Button("Center it") { prefs.s.offsetX = 0.5 } }
            }
            FormGroup("Closing") {
                Check("Click outside", "Close the launcher", $prefs.s.closeOnClickAway)
                Check("Esc key", "Clear the text first", $prefs.s.escClears)
                Check("Last query", "Keep it in the field", $prefs.s.keepQuery)
            }
        }
    }

    private var field: some View {
        Group {
            FormGroup("Size") {
                SliderRow("Field height", $prefs.s.fieldHeight, 40...72, 2)
                SliderRow("Font size", $prefs.s.fieldSize, 18...40, 1)
            }
            FormGroup("Content") {
                Check("Logo", "Show next to the field", $prefs.s.showLogo)
                FormRow("Placeholder text") {
                    TextField("e.g. Search…", text: $prefs.s.hint).textFieldStyle(.roundedBorder).labelsHidden()
                        .frame(width: 220)
                }
                Check("Empty field", "Show favorites", $prefs.s.favoritesOnEmpty)
            }
        }
    }

    private var list: some View {
        Group {
            FormGroup("Rows") {
                Choice("Visible at once", $prefs.s.maxResults, (3...12).map { ($0, "\($0)") })
                SliderRow("Row height", $prefs.s.rowHeight, 34...64, 2)
                SliderRow("Row spacing", $prefs.s.rowSpacing, 0...10, 1)
                SliderRow("Font size", $prefs.s.titleSize, 13...24, 1)
                SliderRow("Padding around icon", $prefs.s.iconInset, 6...24, 1)
            }
            FormGroup("Labels") {
                Check("Subtitles", "Show", $prefs.s.showSubtitles)
                Check("Numbers ⌘1 to ⌘9", "Show", $prefs.s.showNumbers)
                Check("Arrow keys", "Wrap from the end to the start", $prefs.s.wrapSelection)
            }
        }
    }

    private var ranking: some View {
        Group {
            FormGroup("Order") {
                Check("Frequent apps", "Rank them higher", $prefs.s.rankByUsage)
                Check("Fuzzy match", "Match letters that are not adjacent", $prefs.s.fuzzy, note: "For example, “fctm” finds FaceTime.")
            }
            FormGroup("Limits") {
                Choice("Maximum apps", $prefs.s.maxApps, [3, 5, 7, 9].map { ($0, "\($0)") })
                Choice("Maximum files", $prefs.s.maxFiles, [2, 4, 6, 8, 10].map { ($0, "\($0)") })
                Choice("Search files from", $prefs.s.fileLetters, [(2, "2 letters"), (3, "3 letters"), (4, "4 letters"), (5, "5 letters")])
            }
        }
    }

    private var data: some View {
        Group {
            FormGroup("Clipboard") {
                Choice("Items to keep", $prefs.s.clipboardSize, [20, 50, 100, 200, 500].map { ($0, "\($0)") })
                Choice("Longest text", $prefs.s.clipboardLength,
                       [(2_000, "2,000 characters"), (20_000, "20,000 characters"), (100_000, "100,000 characters")])
                Check("When Vireo quits", "Clear history", $prefs.s.clearOnQuit)
                FormRow("History") { Button("Clear now") { model.engine.history.clear() } }
            }
            FormGroup("Reset") {
                FormRow("Usage statistics") {
                    Button("Reset…") {
                        guard confirm("Reset usage statistics?") else { return }
                        var s = prefs.s
                        s.usageDays = [:]
                        s.launches = 0
                        prefs.s = s
                    }
                }
                FormRow("All options", note: "Shortcuts, searches, snippets and lists are kept.") {
                    Button("Restore defaults…") { resetAll() }
                }
                FormRow("Data") { Button("Open folder…") { NSWorkspace.shared.open(appHome) } }
            }
        }
    }

    private func confirm(_ question: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = question
        alert.informativeText = "This cannot be undone."
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Yes")
        return alert.runModal() == .alertSecondButtonReturn
    }

    private func resetAll() {
        guard confirm("Restore all options to default?") else { return }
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
