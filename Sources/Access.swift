import SwiftUI
import ServiceManagement
import ApplicationServices

/// "Access": what macOS granted and what Vireo allows itself to do.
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
            FormGroup("System permissions") {
                status("Accessibility", trusted, "Only for pasting text straight into an app.", "Privacy_Accessibility")
                status("Full Disk Access", fullDisk, "Vireo does not need it. Feel free to leave it off.", "Privacy_AllFiles")
                pane("Files and Folders", "Desktop, Documents, Downloads and more.", "Privacy_FilesAndFolders")
                pane("Automation", "Controlling other apps from mod scripts.", "Privacy_Automation")
                FormRow("Notifications", note: "Timers send them through Script Editor.") {
                    Button("Open…") { open("x-apple.systempreferences:com.apple.Notifications-Settings.extension") }
                }
                FormRow("At login") {
                    badge(SMAppService.mainApp.status == .enabled, "Starts", "Does not start")
                    Button("Open…") { open("x-apple.systempreferences:com.apple.LoginItems-Settings.extension") }
                }
            }
            FormGroup("Quick choice") {
                FormRow("Restricted mode", note: "Turns off files, clipboard, scripts, web and pasting.") {
                    Button("Allow apps only") { lockDown() }
                }
                FormRow("Normal mode", note: "Resets all Access switches to default.") {
                    Button("Restore defaults") { unlock() }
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
            badge(on, "Allowed", "Not allowed")
            Button("Open…") { open("x-apple.systempreferences:com.apple.preference.security?" + anchor) }
        }
    }

    private func pane(_ name: String, _ note: String, _ anchor: String) -> some View {
        FormRow(name, note: note) {
            Text("Managed by macOS").foregroundStyle(.secondary).frame(width: 130, alignment: .leading)
            Button("Open…") { open("x-apple.systempreferences:com.apple.preference.security?" + anchor) }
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
            ("Desktop", home + "/Desktop"), ("Documents", home + "/Documents"), ("Downloads", home + "/Downloads"),
            ("Pictures", home + "/Pictures"), ("Movies", home + "/Movies"), ("Music", home + "/Music"),
            ("iCloud Drive", home + "/Library/Mobile Documents/com~apple~CloudDocs"),
        ]
        let ownRoots = Binding<[String]>(
            get: { prefs.s.fileRoots.filter { root in !standard.contains { $0.1 == root } } },
            set: { own in
                prefs.s.fileRoots = prefs.s.fileRoots.filter { root in standard.contains { $0.1 == root } } + own
            })
        return Group {
            FormGroup("Scope") {
                Choice("Vireo may search", $prefs.s.wholeHome,
                       [(true, "The whole home folder"), (false, "Selected folders only")])
                Check("Files", "Search files", $prefs.s.files)
                Check("Folders", "Search folders", $prefs.s.folders)
            }
            FormGroup("Selected folders") {
                ForEach(standard, id: \.1) { item in
                    Check(item.0, "Allow", $prefs.s.fileRoots.contains(item.1))
                }
            }
            .disabled(prefs.s.wholeHome)
            .opacity(prefs.s.wholeHome ? 0.45 : 1)
            if !prefs.s.wholeHome {
                FormGroup("Other allowed folders") { PathList(paths: ownRoots, empty: "No other folders.") }
            }
            FormGroup("Blocked folders (always skipped)") {
                PathList(paths: $prefs.s.excludedFolders, empty: "Nothing is blocked.")
            }
            FormGroup("Hidden places") {
                Check("Hidden files", "Include (names starting with a dot)", $prefs.s.hiddenFiles)
                Check("Library", "Include the Library folder", $prefs.s.libraryFiles)
            }
        }
    }

    private var kinds: some View {
        Group {
            FormGroup("Allowed types") {
                ForEach(fileKinds, id: \.id) { item in
                    Check(item.name, "Show", $prefs.s.skippedKinds.contains(item.id, inverted: true))
                }
            }
            FormGroup("All at once") {
                FormRow("File types") {
                    Button("Allow all") { prefs.s.skippedKinds = [] }
                    Button("Block all") { prefs.s.skippedKinds = fileKinds.map(\.id) }
                }
            }
        }
        .disabled(!prefs.s.files)
    }

    private var apps: some View {
        let names = [
            "/Applications": "Applications", "/Applications/Utilities": "Utilities",
            "/System/Applications": "Apple apps", "/System/Applications/Utilities": "System utilities",
            NSHomeDirectory() + "/Applications": "My applications", coreServices: "System internals",
        ]
        return Group {
            FormGroup("Apps") {
                Check("Results", "Offer apps", $prefs.s.apps)
            }
            FormGroup("Searched folders") {
                ForEach(standardAppFolders, id: \.self) { folder in
                    Check(names[folder] ?? folder, "Search", $prefs.s.skippedAppFolders.contains(folder, inverted: true))
                }
            }
            FormGroup("More app folders") {
                PathList(paths: $prefs.s.extraAppFolders, empty: "No other folders.")
            }
            FormGroup("Blocked apps and files") {
                PathList(paths: $prefs.s.hidden, empty: "Nothing is blocked.", apps: true)
            }
        }
    }

    private var privacy: some View {
        Group {
            FormGroup("Reading the clipboard") {
                Check("History", "Save copied texts", $prefs.s.clipboard)
                Check("Snippets", "May insert clipboard contents", $prefs.s.snippetClipboard, note: "The {clipboard} placeholder.")
                FormRow("Passwords") {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                    Text("Secret items are never saved").foregroundStyle(.secondary)
                }
            }
            FormGroup("Typing into apps") {
                Check("Pasting", "Paste straight into the app", $prefs.s.pasteDirectly, note: "Needs Accessibility.")
            }
            FormGroup("Do not save history from these apps") {
                PathList(paths: $prefs.s.ignoredApps, empty: "History is saved from all apps.", apps: true)
            }
        }
    }

    private var actions: some View {
        Group {
            FormGroup("Running") {
                Check("Script mods", "Allow", $prefs.s.allowScripts, note: "A script can do anything on your Mac.")
                Check("Quitting apps", "Allow “quit”", $prefs.s.allowQuit)
                Check("System commands", "Allow sleep, Trash and more", $prefs.s.systemCommands)
                Check("System Settings", "Open its pages", $prefs.s.systemSettings)
                Check("Timers", "Allow notifications", $prefs.s.allowTimers)
            }
            FormGroup("Other apps") {
                Check("Internet", "Open addresses in the browser", $prefs.s.allowWeb,
                      note: "Turns off web search and web mods.")
                Check("Finder", "Show file in Finder", $prefs.s.allowReveal)
                Check("Terminal", "Open folder in Terminal", $prefs.s.allowTerminal)
                Check("Dictionary", "Open words", $prefs.s.dictionary)
            }
        }
    }
}
