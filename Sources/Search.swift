import AppKit
import UniformTypeIdentifiers

struct Result: Identifiable {
    let id = UUID()
    let icon: NSImage
    let title: String
    let subtitle: String
    var fill: String? = nil
    var snippetSource: String? = nil
    var path: String? = nil
    var text: String? = nil
    let action: () -> Void
}

private let tileColors: [String: NSColor] = [
    "equal.square": .systemOrange, "arrow.left.arrow.right.square": .systemTeal, "clock": .systemIndigo,
    "globe": .systemBlue, "bolt.fill": .systemYellow, "book.closed": .systemBrown,
    "puzzlepiece.extension": .systemGreen, "plus.square": .systemGreen, "paintpalette": .systemPink,
    "doc.on.clipboard": .systemOrange, "text.quote": .systemPink, "star": .systemYellow, "star.slash": .systemYellow,
    "play.rectangle.fill": .systemRed, "cart.fill": .systemOrange, "tag.fill": .systemIndigo,
    "envelope.fill": .systemRed, "externaldrive.fill": .systemGreen, "photo.fill": .systemTeal,
    "bubble.left.and.bubble.right.fill": .systemOrange, "chevron.left.forwardslash.chevron.right": .darkGray,
    "film.fill": .systemRed, "music.note": .systemGreen, "map.fill": .systemGreen, "character.bubble.fill": .systemBlue,
    "books.vertical.fill": .darkGray,
    "key.fill": .systemGreen, "eyedropper": .systemPurple,
    "power": .systemRed, "trash": .systemRed, "xmark.circle": .systemRed,
]

private let siteSymbols = [
    "youtube": "play.rectangle.fill", "amazon": "cart.fill", "alza": "cart.fill", "ebay": "tag.fill",
    "heureka": "tag.fill", "bazos": "tag.fill", "gmail": "envelope.fill", "drive": "externaldrive.fill",
    "img": "photo.fill", "reddit": "bubble.left.and.bubble.right.fill",
    "gh": "chevron.left.forwardslash.chevron.right", "netflix": "film.fill", "csfd": "film.fill",
    "spotify": "music.note", "mapy": "map.fill", "tr": "character.bubble.fill", "wiki": "books.vertical.fill",
]

/// The user's own PNG for a keyword, rounded and inset so it lines up with app icons.
func customIcon(_ keyword: String) -> NSImage? {
    guard !keyword.contains("/"),
          let logo = NSImage(contentsOf: appHome.appendingPathComponent("Icons/\(keyword).png")) else { return nil }
    return NSImage(size: NSSize(width: 128, height: 128), flipped: false) { rect in
        let box = rect.insetBy(dx: 11, dy: 11)
        NSBezierPath(roundedRect: box, xRadius: 24, yRadius: 24).addClip()
        NSGraphicsContext.current?.imageInterpolation = .high
        logo.draw(in: box)
        return true
    }
}

/// Icon of a custom web search.
func siteIcon(_ keyword: String) -> NSImage {
    customIcon(keyword) ?? symbol(siteSymbols[keyword] ?? "globe")
}

/// White SF Symbol on a rounded tile, drawn to line up with app icons.
func symbol(_ name: String) -> NSImage {
    let color = tileColors[name] ?? .systemGray
    let config = NSImage.SymbolConfiguration(pointSize: 56, weight: .medium)
        .applying(.init(paletteColors: [.white]))
    let glyph = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    return NSImage(size: NSSize(width: 128, height: 128), flipped: false) { rect in
        let tile = NSBezierPath(roundedRect: rect.insetBy(dx: 11, dy: 11), xRadius: 24, yRadius: 24)
        NSGradient(starting: color.blended(withFraction: 0.18, of: .white) ?? color,
                   ending: color.blended(withFraction: 0.12, of: .black) ?? color)?.draw(in: tile, angle: -90)
        if let glyph {
            let scale = min(1, 72 / max(glyph.size.width, glyph.size.height))
            let size = NSSize(width: glyph.size.width * scale, height: glyph.size.height * scale)
            glyph.draw(in: NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                                  width: size.width, height: size.height))
        }
        return true
    }
}

func copyToClipboard(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
}

func open(_ string: String) {
    if let url = URL(string: string) { NSWorkspace.shared.open(url) }
}

func normalized(_ text: String) -> String {
    text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
}

/// Higher is better, nil means no match.
func score(_ name: String, _ query: String) -> Int? {
    let n = normalized(name), q = normalized(query)
    if n.hasPrefix(q) { return 400 - n.count }
    if n.split(separator: " ").contains(where: { $0.hasPrefix(q) }) { return 300 - n.count }
    if n.contains(q) { return 200 - n.count }
    var rest = Substring(q)
    for character in n where character == rest.first { rest = rest.dropFirst() }
    return Prefs.shared.s.fuzzy && rest.isEmpty && q.count > 1 ? 100 - n.count : nil
}

final class Engine {
    let history = ClipboardHistory()
    private var usage = load([String: Int].self, "usage.json") ?? [:]
    private lazy var apps: [(name: String, path: String)] = scanApps()

    func rescan() { apps = scanApps() }

    private func scanApps() -> [(name: String, path: String)] {
        let fm = FileManager.default
        let folders = Prefs.shared.s.appFolders
        var found: [(String, String)] = []
        for folder in folders {
            for item in (try? fm.contentsOfDirectory(atPath: folder)) ?? [] where item.hasSuffix(".app") {
                let path = folder + "/" + item
                var name = fm.displayName(atPath: path)
                if name.hasSuffix(".app") { name.removeLast(4) }
                found.append((name, path))
            }
        }
        return found
    }

    private var prefs: Settings { Prefs.shared.s }

    static func keywordParts(_ query: String) -> (keyword: String, rest: String)? {
        let parts = query.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        return parts.count > 1 ? (parts[0], parts[1]) : nil
    }

    var enabledMods: [Mod] {
        Mods.all().filter {
            !prefs.disabledMods.contains($0.folder.lastPathComponent)
                && ($0.script == nil || prefs.allowScripts) && ($0.url == nil || prefs.allowWeb)
        }
    }

    /// Results that are available immediately.
    func results(for query: String) -> [Result] {
        if let (keyword, rest) = Engine.keywordParts(query) {
            if keyword == "svet" {
                return WorldClock.find(rest).map { place in
                    Result(icon: symbol("clock"), title: place.time, subtitle: place.city, text: place.time) {
                        deliver(place.time)
                    }
                }
            }
            if keyword == "heslo" { return passwords(rest) }
            if keyword == "ukoncit" { return prefs.allowQuit ? running(rest) : [] }
            if keyword == "c" { return clipboard(rest) }
            if keyword == "s" { return snippets(rest) }
            if keyword == "e" { return emoji(rest) }
            if let mod = enabledMods.first(where: { $0.keyword == keyword }) {
                return mod.url == nil ? [] : [urlResult(mod.name, mod.url ?? "", rest)]
            }
            if prefs.allowWeb, let web = prefs.webSearches.first(where: { $0.keyword == keyword }) {
                return [urlResult(web.name, web.url, rest, icon: siteIcon(web.keyword))]
            }
            if prefs.dictionary && keyword == "def" && !rest.isEmpty {
                return [Result(icon: symbol("book.closed"), title: "Slovník: \(rest)", subtitle: "Otevře aplikaci Slovník") {
                    open("dict://" + Engine.encoded(rest))
                }]
            }
        }
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return prefs.favoritesOnEmpty ? prefs.favorites.map(pathResult) : [] }

        if let rgb = Color24.describe(trimmed) {
            return [Result(icon: symbol("eyedropper"), title: rgb, subtitle: "Enter zkopíruje", text: rgb) { deliver(rgb) }]
        }

        var list: [Result] = prefs.actions.filter {
            !$0.keyword.isEmpty && normalized($0.keyword).hasPrefix(normalized(trimmed)) || matches($0.name, trimmed)
        }.map(actionResult)
        if prefs.units, let value = Units.convert(trimmed) {
            list.append(Result(icon: symbol("arrow.left.arrow.right.square"), title: value,
                               subtitle: "Enter zkopíruje převod", text: value) { deliver(value) })
        }
        if prefs.calculator, let value = Calculator.evaluate(trimmed) {
            list.append(Result(icon: symbol("equal.square"), title: value, subtitle: "Enter zkopíruje výsledek", text: value) {
                deliver(value)
            })
        }

        if prefs.apps {
            let ranked = apps.compactMap { app -> (Int, String, String)? in
                if prefs.hidden.contains(app.path) { return nil }
                guard let base = score(app.name, trimmed) ?? score((app.path as NSString).lastPathComponent, trimmed)
                else { return nil }
                return (base + (prefs.rankByUsage ? min(usage[app.path] ?? 0, 20) * 10 : 0), app.name, app.path)
            }.sorted { $0.0 > $1.0 }.prefix(prefs.maxApps)

            list += ranked.map { _, name, path in
                Result(icon: NSWorkspace.shared.icon(forFile: path), title: name, subtitle: path, path: path) { [weak self] in
                    guard let self else { return }
                    usage[path, default: 0] += 1
                    save(usage, "usage.json")
                    NSWorkspace.shared.open(URL(fileURLWithPath: path))
                }
            }
        }

        if prefs.systemCommands {
            list += System.commands.filter { matches($0.name + " " + $0.detail, trimmed) }.prefix(3).map { command in
                Result(icon: symbol(command.symbol), title: command.name, subtitle: "Systémový příkaz") {
                    System.run(command.path, command.args)
                }
            }
        }
        if prefs.systemSettings {
            list += System.panes.filter { matches($0.name, trimmed) }.prefix(3).map { pane in
                Result(icon: symbol(pane.symbol), title: pane.name, subtitle: "Nastavení systému") {
                    open("x-apple.systempreferences:" + pane.id)
                }
            }
        }
        list += prefs.webSearches.filter { prefs.allowWeb && (matches($0.name, trimmed) || matches($0.keyword, trimmed)) }.prefix(3).map { web in
            Result(icon: siteIcon(web.keyword), title: "Hledat: \(web.name)",
                   subtitle: "Napiš „\(web.keyword) “ a co hledáš", fill: web.keyword + " ") {}
        }
        for mod in enabledMods where score(mod.keyword, trimmed) != nil || matches(mod.name, trimmed) {
            list.append(Result(icon: modIcon(mod), title: mod.name,
                               subtitle: "Mód: napiš „\(mod.keyword) “", fill: mod.keyword + " ") {})
        }
        return list
    }

    /// Word prefix match, stricter than the fuzzy app search.
    private func matches(_ name: String, _ query: String) -> Bool {
        query.count > 1 && (score(name, query) ?? 0) >= 150
    }

    static func encoded(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    }

    func webSearch(_ query: String) -> Result {
        let engine = engines.first { $0.id == prefs.engine } ?? engines[0]
        return Result(icon: symbol("globe"), title: "Hledat „\(query)“ na webu", subtitle: engine.name) {
            open(engine.url + Engine.encoded(query))
        }
    }

    private func urlResult(_ name: String, _ template: String, _ query: String, icon: NSImage? = nil) -> Result {
        let target = template.replacingOccurrences(of: "{query}", with: Engine.encoded(query))
        return Result(icon: icon ?? symbol("magnifyingglass.circle"), title: "\(name): \(query)", subtitle: target) {
            open(target)
        }
    }

    func scriptResults(_ lines: [[String]], icon: NSImage) -> [Result] {
        lines.map { line in
            let value = line.count > 2 ? line[2] : line[0]
            return Result(icon: icon, title: line[0],
                          subtitle: line.count > 1 ? line[1] : "") {
                let links = ["https://", "http://", "facetime://", "facetime-audio://", "mailto:"]
                if value.hasPrefix("timer:") { if Prefs.shared.s.allowTimers { startTimer(value) } }
                else if links.contains(where: value.hasPrefix) && Prefs.shared.s.allowWeb { open(value) }
                else { copyToClipboard(value) }
            }
        }
    }

    /// Emoji search by their English Unicode names.
    private func emoji(_ query: String) -> [Result] {
        let wanted = query.uppercased()
        guard wanted.count > 1 else { return [] }
        var found: [Result] = []
        for range in [0x1F300...0x1FAF8, 0x2600...0x27BF] {
            for code in range where found.count < 8 {
                guard let scalar = Unicode.Scalar(code), scalar.properties.isEmojiPresentation,
                      let name = scalar.properties.name, name.contains(wanted) else { continue }
                let character = String(scalar)
                found.append(Result(icon: symbol("face.smiling"), title: "\(character)  \(name.lowercased())",
                                    subtitle: "Enter zkopíruje", text: character) { deliver(character) })
            }
        }
        return found
    }

    func pathResult(_ path: String) -> Result {
        var name = FileManager.default.displayName(atPath: path)
        if name.hasSuffix(".app") { name.removeLast(4) }
        return Result(icon: NSWorkspace.shared.icon(forFile: path), title: name,
                      subtitle: (path as NSString).abbreviatingWithTildeInPath, path: path) {
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        }
    }

    func actionResult(_ action: Action) -> Result {
        Result(icon: symbol("bolt.fill"), title: action.name,
               subtitle: action.targets.joined(separator: ", ")) {
            action.targets.forEach(openTarget)
        }
    }

    private func passwords(_ query: String) -> [Result] {
        let length = Password.length(query)
        return [true, false].map { symbols in
            let value = Password.make(length, symbols: symbols)
            return Result(icon: symbol("key.fill"), title: value,
                          subtitle: "\(length) znaků\(symbols ? " se znaky" : ", jen písmena a čísla"), Enter zkopíruje") {
                copySecret(value)
            }
        }
    }

    private func running(_ query: String) -> [Result] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .filter { query.isEmpty || score($0.localizedName ?? "", query) != nil }
            .prefix(9).map { app in
                Result(icon: app.icon ?? symbol("app"), title: "Ukončit \(app.localizedName ?? "")",
                       subtitle: "Appka se zeptá na uložení jako obvykle") { app.terminate() }
            }
    }

    private func clipboard(_ query: String) -> [Result] {
        history.items.filter { query.isEmpty || normalized($0).contains(normalized(query)) }
            .prefix(12).map { text in
                Result(icon: symbol("doc.on.clipboard"),
                       title: text.replacingOccurrences(of: "\n", with: " "),
                       subtitle: "Enter zkopíruje, ⌘S uloží jako snippet", snippetSource: text, text: text) {
                    deliver(text)
                }
            }
    }

    private func snippets(_ query: String) -> [Result] {
        Prefs.shared.snippets
            .filter { query.isEmpty || normalized($0.name + " " + $0.text).contains(normalized(query)) }
            .prefix(12).map { snippet in
                Result(icon: symbol("text.quote"), title: snippet.name,
                       subtitle: snippet.text.replacingOccurrences(of: "\n", with: " "), text: snippet.text) {
                    deliver(expand(snippet.text))
                }
            }
    }

    func addSnippet(_ text: String) {
        guard !Prefs.shared.snippets.contains(where: { $0.text == text }) else { return }
        let name = String(text.split(separator: "\n").first?.prefix(40) ?? "Snippet")
        Prefs.shared.snippets.append(Snippet(name: name, text: text))
    }

    /// Spotlight file name search in the allowed folders. Blocking, call off the main thread.
    static func files(_ query: String, settings: Settings) -> [String] {
        var found: [String] = []
        for root in settings.searchRoots {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/mdfind")
            process.arguments = ["-onlyin", root, "-name", query]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else { continue }
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                if process.isRunning { process.terminate() }
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            for line in String(decoding: data, as: UTF8.self).split(separator: "\n").prefix(600) {
                let path = String(line)
                var isFolder: ObjCBool = false
                FileManager.default.fileExists(atPath: path, isDirectory: &isFolder)
                if !found.contains(path) && settings.allows(file: path, folder: isFolder.boolValue) { found.append(path) }
                if found.count >= settings.maxFiles { return found }
            }
        }
        return found
    }

    func fileResult(_ path: String) -> Result {
        Result(icon: NSWorkspace.shared.icon(forFile: path), title: (path as NSString).lastPathComponent,
               subtitle: (path as NSString).abbreviatingWithTildeInPath, path: path) {
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        }
    }
}

/// "timer:seconds:label" shows a notification later, even if Vireo quits meanwhile.
func startTimer(_ value: String) {
    let parts = value.split(separator: ":", maxSplits: 2).map(String.init)
    guard parts.count == 3, let seconds = Int(parts[1]), seconds > 0, seconds <= 86_400 else { return }
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/bin/zsh")
    // The label is passed as an argument, never pasted into the script text.
    process.arguments = ["-c", #"sleep "$1"; osascript -e 'on run a' -e 'display notification (item 1 of a) with title "Vireo" sound name "Glass"' -e 'end run' -- "$2""#,
                         "timer", String(seconds), parts[2]]
    try? process.run()
}
