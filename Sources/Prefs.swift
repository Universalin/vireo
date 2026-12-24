import SwiftUI

/// User shortcut: keyword and optional global hotkey that open one or more targets.
struct Action: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "Nová zkratka"
    var keyword = ""
    var targets: [String] = []
    var keyCode: Int? = nil
    var modifiers: Int? = nil
    var keyLabel: String? = nil
}

struct CustomColors: Codable, Equatable {
    var background = 0x20242C
    var text = 0xFFFFFF
    var accent = 0xC6E04A
    var onAccent = 0x1C2406
}

struct WebSearch: Codable, Identifiable, Equatable {
    var id = UUID()
    var keyword: String
    var name: String
    var url: String
}

/// Sites added after the first release; old settings get them once.
let moreSites = [
    WebSearch(keyword: "youtube", name: "YouTube", url: "https://www.youtube.com/results?search_query={query}"),
    WebSearch(keyword: "amazon", name: "Amazon", url: "https://www.amazon.de/s?k={query}"),
    WebSearch(keyword: "ebay", name: "eBay", url: "https://www.ebay.de/sch/i.html?_nkw={query}"),
    WebSearch(keyword: "alza", name: "Alza", url: "https://www.alza.cz/search.htm?exps={query}"),
    WebSearch(keyword: "heureka", name: "Heureka", url: "https://www.heureka.cz/?h%5Bfraze%5D={query}"),
    WebSearch(keyword: "bazos", name: "Bazoš", url: "https://www.bazos.cz/search.php?hledat={query}"),
    WebSearch(keyword: "gmail", name: "Gmail", url: "https://mail.google.com/mail/u/0/#search/{query}"),
    WebSearch(keyword: "drive", name: "Disk Google", url: "https://drive.google.com/drive/search?q={query}"),
    WebSearch(keyword: "img", name: "Obrázky Google", url: "https://www.google.com/search?tbm=isch&q={query}"),
    WebSearch(keyword: "reddit", name: "Reddit", url: "https://www.reddit.com/search/?q={query}"),
    WebSearch(keyword: "gh", name: "GitHub", url: "https://github.com/search?q={query}"),
    WebSearch(keyword: "netflix", name: "Netflix", url: "https://www.netflix.com/search?q={query}"),
    WebSearch(keyword: "spotify", name: "Spotify", url: "https://open.spotify.com/search/{query}"),
    WebSearch(keyword: "csfd", name: "ČSFD", url: "https://www.csfd.cz/hledat/?q={query}"),
]

let coreServices = "/System/Library/CoreServices"

/// Folders that can be scanned for apps.
let standardAppFolders = [
    "/Applications", "/Applications/Utilities", "/System/Applications", "/System/Applications/Utilities",
    NSHomeDirectory() + "/Applications", coreServices,
]

/// File groups the user can leave out of search.
let fileKinds: [(id: String, name: String, extensions: Set<String>)] = [
    ("documents", "Dokumenty a PDF", ["pdf", "doc", "docx", "txt", "rtf", "md", "pages", "odt"]),
    ("tables", "Tabulky a prezentace", ["xls", "xlsx", "csv", "numbers", "ppt", "pptx", "key"]),
    ("images", "Obrázky", ["jpg", "jpeg", "png", "gif", "heic", "tiff", "webp", "svg", "psd"]),
    ("audio", "Hudba a zvuk", ["mp3", "m4a", "wav", "aac", "flac", "aiff"]),
    ("video", "Video", ["mp4", "mov", "mkv", "avi", "m4v", "webm"]),
    ("archives", "Archivy a instalátory", ["zip", "rar", "7z", "gz", "tar", "dmg", "pkg", "iso"]),
    ("code", "Zdrojový kód", ["swift", "py", "js", "ts", "html", "css", "json", "sh", "c", "h", "cpp", "java", "php"]),
    ("other", "Všechno ostatní", []),
]

func kind(of path: String) -> String {
    let ext = (path as NSString).pathExtension.lowercased()
    return fileKinds.first { $0.extensions.contains(ext) }?.id ?? "other"
}

extension Settings {
    var searchRoots: [String] { wholeHome ? [NSHomeDirectory()] : fileRoots }

    var appFolders: [String] { standardAppFolders.filter { !skippedAppFolders.contains($0) } + extraAppFolders }

    /// May a found file be shown?
    func allows(file path: String, folder: Bool) -> Bool {
        if excludedFolders.contains(where: { path == $0 || path.hasPrefix($0 + "/") }) { return false }
        if !libraryFiles && path.contains("/Library/") { return false }
        if !hiddenFiles && path.contains("/.") { return false }
        if path.hasSuffix(".app") { return false }
        return folder ? folders : files && !skippedKinds.contains(kind(of: path))
    }
}

/// Everything the user can change, stored in settings.json. Missing values fall back to defaults.
struct Settings: Codable, Equatable {
    var theme = "vireo"
    var tint = "vireo"
    var usageDays: [String: Int] = [:]
    var opacity = 0.82
    var showSubtitles = true
    var showNumbers = true
    var keepQuery = false
    var closeOnClickAway = true
    var onMainScreen = false
    var keyCode = 49
    var modifiers = 2560
    var keyLabel = "⌥⇧Mezerník"
    var menuBarIcon = true
    var maxResults = 8

    var apps = true
    var files = true
    var folders = true
    var calculator = true
    var systemSettings = true
    var systemCommands = true
    var dictionary = true
    var webFallback = true
    var engine = "duckduckgo"
    var fileRoots: [String] = []

    var clipboard = true
    var clipboardSize = 100

    var disabledMods: [String] = []
    var actions: [Action] = []
    var colors = CustomColors()
    var width = 680.0
    var rowHeight = 54.0
    var titleSize = 18.0
    var corner = 12.0
    var position = 0.18
    var showLogo = true
    var hint = ""
    var favoritesOnEmpty = true
    var favorites: [String] = []
    var hidden: [String] = []
    var pasteDirectly = false
    var units = true
    var launches = 0
    var webSearches = [
        WebSearch(keyword: "g", name: "Google", url: "https://www.google.com/search?q={query}"),
        WebSearch(keyword: "wiki", name: "Wikipedie", url: "https://cs.wikipedia.org/w/index.php?search={query}"),
        WebSearch(keyword: "mapy", name: "Mapy.cz", url: "https://mapy.cz/zakladni?q={query}"),
        WebSearch(keyword: "tr", name: "Překladač", url: "https://translate.google.com/?sl=auto&tl=cs&text={query}"),
    ] + moreSites
    var sitesAdded = false

    // Access
    var wholeHome = true
    var excludedFolders: [String] = []
    var skippedKinds: [String] = []
    var hiddenFiles = false
    var libraryFiles = false
    var skippedAppFolders: [String] = [coreServices]
    var extraAppFolders: [String] = []
    var ignoredApps: [String] = []
    var snippetClipboard = true
    var allowScripts = true
    var allowQuit = true
    var allowWeb = true
    var allowTerminal = true
    var allowReveal = true
    var allowTimers = true

    // Behaviour
    var maxApps = 5
    var maxFiles = 4
    var fileLetters = 3
    var clipboardLength = 20_000
    var clearOnQuit = false
    var rankByUsage = true
    var fuzzy = true
    var wrapSelection = true
    var escClears = false
    var offsetX = 0.5
    var fieldSize = 32.0
    var fieldHeight = 52.0
    var rowSpacing = 0.0
    var iconInset = 14.0
    var blur = true
    var shadow = true
    var border = true

    init() {}

    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ value: inout T) {
            if let stored = try? c.decode(T.self, forKey: key) { value = stored }
        }
        read(.theme, &theme); read(.tint, &tint); read(.usageDays, &usageDays); read(.opacity, &opacity)
        read(.showSubtitles, &showSubtitles); read(.showNumbers, &showNumbers); read(.keepQuery, &keepQuery)
        read(.closeOnClickAway, &closeOnClickAway); read(.onMainScreen, &onMainScreen)
        read(.keyCode, &keyCode); read(.modifiers, &modifiers); read(.keyLabel, &keyLabel)
        read(.menuBarIcon, &menuBarIcon); read(.maxResults, &maxResults); read(.apps, &apps); read(.files, &files)
        read(.folders, &folders); read(.calculator, &calculator); read(.systemSettings, &systemSettings)
        read(.systemCommands, &systemCommands); read(.dictionary, &dictionary); read(.webFallback, &webFallback)
        read(.engine, &engine); read(.fileRoots, &fileRoots); read(.clipboard, &clipboard)
        read(.clipboardSize, &clipboardSize); read(.disabledMods, &disabledMods); read(.webSearches, &webSearches)
        read(.actions, &actions); read(.colors, &colors); read(.width, &width); read(.rowHeight, &rowHeight)
        read(.titleSize, &titleSize); read(.corner, &corner); read(.position, &position); read(.showLogo, &showLogo)
        read(.hint, &hint); read(.favoritesOnEmpty, &favoritesOnEmpty); read(.favorites, &favorites)
        read(.hidden, &hidden); read(.pasteDirectly, &pasteDirectly); read(.units, &units); read(.launches, &launches)
        read(.sitesAdded, &sitesAdded)
        wholeHome = fileRoots.isEmpty
        read(.wholeHome, &wholeHome); read(.excludedFolders, &excludedFolders); read(.skippedKinds, &skippedKinds)
        read(.hiddenFiles, &hiddenFiles); read(.libraryFiles, &libraryFiles)
        read(.skippedAppFolders, &skippedAppFolders); read(.extraAppFolders, &extraAppFolders)
        read(.ignoredApps, &ignoredApps); read(.snippetClipboard, &snippetClipboard)
        read(.allowScripts, &allowScripts); read(.allowQuit, &allowQuit); read(.allowWeb, &allowWeb)
        read(.allowTerminal, &allowTerminal); read(.allowReveal, &allowReveal); read(.allowTimers, &allowTimers)
        read(.maxApps, &maxApps); read(.maxFiles, &maxFiles); read(.fileLetters, &fileLetters)
        read(.clipboardLength, &clipboardLength); read(.clearOnQuit, &clearOnQuit)
        read(.rankByUsage, &rankByUsage); read(.fuzzy, &fuzzy); read(.wrapSelection, &wrapSelection)
        read(.escClears, &escClears); read(.offsetX, &offsetX); read(.fieldSize, &fieldSize)
        read(.fieldHeight, &fieldHeight); read(.rowSpacing, &rowSpacing); read(.iconInset, &iconInset)
        read(.blur, &blur); read(.shadow, &shadow); read(.border, &border)
        if !sitesAdded {
            webSearches += moreSites.filter { new in !webSearches.contains { $0.keyword == new.keyword } }
            sitesAdded = true
        }
    }
}

final class Prefs: ObservableObject {
    static let shared = Prefs()
    @Published var s: Settings = load(Settings.self, "settings.json") ?? Settings() {
        didSet { if s != oldValue { save(s, "settings.json") } }
    }
    @Published var snippets: [Snippet] = load([Snippet].self, "snippets.json") ?? [] {
        didSet { save(snippets, "snippets.json") }
    }
    static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    func countUse() {
        var next = s
        next.launches += 1
        next.usageDays[Prefs.day.string(from: Date()), default: 0] += 1
        s = next
    }

    var theme: Theme { s.theme == Theme.customID ? Theme.custom(s.colors) : Theme.named(s.theme) }
}

let engines: [(id: String, name: String, url: String)] = [
    ("duckduckgo", "DuckDuckGo", "https://duckduckgo.com/?q="),
    ("google", "Google", "https://www.google.com/search?q="),
    ("seznam", "Seznam", "https://search.seznam.cz/?q="),
    ("bing", "Bing", "https://www.bing.com/search?q="),
]
