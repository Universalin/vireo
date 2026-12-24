import SwiftUI

final class Model: ObservableObject {
    let engine = Engine()
    @Published var query = "" { didSet { if query != oldValue { refresh() } } }
    @Published var results: [Result] = []
    @Published var selected = 0
    var close: () -> Void = {}
    var showLarge: (String) -> Void = { _ in }
    /// Results hidden while the action list of one result is open.
    private var beforeActions: (results: [Result], selected: Int)?
    var inActions: Bool { beforeActions != nil }
    private var generation = 0

    var visible: Int { min(results.count, Prefs.shared.s.maxResults) }

    func reset() {
        if !Prefs.shared.s.keepQuery { query = "" }
        beforeActions = nil
        if query.isEmpty { results = engine.results(for: "") }
        selected = 0
    }

    private func refresh() {
        generation += 1
        let current = generation
        let text = query
        let prefs = Prefs.shared.s
        selected = 0
        beforeActions = nil

        if text.hasPrefix("mody ") { results = modResults(); return }
        if text.hasPrefix("styl ") { results = themeResults(String(text.dropFirst(5))); return }
        results = engine.results(for: text)

        if let (keyword, rest) = Engine.keywordParts(text) {
            if let mod = engine.enabledMods.first(where: { $0.keyword == keyword }) {
                guard mod.script != nil else { return }
                later(current) { [engine] in
                    let lines = Mods.run(mod, query: rest)
                    return { engine.scriptResults(lines, icon: modIcon(mod)) }
                }
                return
            }
            if ["c", "s", "e", "def", "heslo", "svet", "ukoncit"].contains(keyword) || prefs.webSearches.contains(where: { $0.keyword == keyword }) {
                return
            }
        }
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return }
        let fallback = prefs.webFallback && prefs.allowWeb
        if fallback { results.append(engine.webSearch(trimmed)) }
        if trimmed.count >= prefs.fileLetters && (prefs.files || prefs.folders) {
            later(current) { [engine] in
                let paths = Engine.files(trimmed, settings: prefs)
                return { [weak self] in
                    var list = self?.results ?? []
                    // Keep the web search last.
                    let end = fallback ? max(list.count - 1, 0) : list.count
                    list.insert(contentsOf: paths.map(engine.fileResult), at: end)
                    return list
                }
            }
        }
    }

    /// Runs slow work after a short pause and drops it if the query changed meanwhile.
    private func later(_ current: Int, _ work: @escaping () -> () -> [Result]) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self, current == generation else { return }
            DispatchQueue.global(qos: .userInitiated).async {
                let finish = work()
                DispatchQueue.main.async {
                    guard current == self.generation else { return }
                    self.results = finish()
                }
            }
        }
    }

    private func modResults() -> [Result] {
        let installed = engine.enabledMods.map { mod in
            Result(icon: modIcon(mod), title: mod.name,
                   subtitle: "Klíčové slovo: \(mod.keyword)", fill: mod.keyword + " ") {}
        }
        let new = Result(icon: symbol("plus.square"), title: "Vytvořit nový mód",
                         subtitle: "Otevře složku se šablonou") {
            if let dir = Mods.create() { NSWorkspace.shared.open(dir) }
        }
        return [new] + installed
    }

    private func themeResults(_ query: String) -> [Result] {
        Theme.all.filter { query.isEmpty || normalized($0.name).contains(normalized(query)) }.map { item in
            Result(icon: symbol(item.id == Prefs.shared.s.theme ? "checkmark.circle.fill" : "paintpalette"),
                   title: item.name, subtitle: item.dark ? "Tmavý styl" : "Světlý styl") {
                Prefs.shared.s.theme = item.id
            }
        }
    }

    func move(_ step: Int) {
        guard visible > 0 else { return }
        selected = Prefs.shared.s.wrapSelection ? (selected + step + visible) % visible
            : min(max(selected + step, 0), visible - 1)
    }

    func run(_ index: Int) {
        guard index < visible else { return }
        let result = results[index]
        if let text = result.fill { type(text); return }
        close()
        Prefs.shared.countUse()
        result.action()
    }

    /// Tab: list what else can be done with the selected result.
    func openActions() {
        guard !inActions, selected < visible else { return }
        let item = results[selected]
        var list = [Result(icon: symbol("return"), title: "Otevřít", subtitle: item.title, action: item.action)]
        if let path = item.path {
            let url = URL(fileURLWithPath: path)
            let favorite = Prefs.shared.s.favorites.contains(path)
            if Prefs.shared.s.allowReveal {
                list.append(Result(icon: symbol("folder"), title: "Ukázat ve Finderu", subtitle: path) {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                })
            }
            list.append(Result(icon: symbol("doc.on.doc"), title: "Zkopírovat cestu", subtitle: path) { copyToClipboard(path) })
            if Prefs.shared.s.allowTerminal {
                list.append(Result(icon: symbol("terminal"), title: "Otevřít složku v Terminálu", subtitle: "Terminal") {
                    System.run("/usr/bin/open", ["-a", "Terminal", url.deletingLastPathComponent().path])
                })
            }
            list += [
                Result(icon: symbol(favorite ? "star.slash" : "star"),
                       title: favorite ? "Odebrat z oblíbených" : "Přidat do oblíbených",
                       subtitle: "Oblíbené se ukazují v prázdném poli") {
                    if favorite { Prefs.shared.s.favorites.removeAll { $0 == path } }
                    else { Prefs.shared.s.favorites.append(path) }
                },
                Result(icon: symbol("eye.slash"), title: "Skrýt z výsledků", subtitle: "Vrátíš v nastavení, Hledání") {
                    Prefs.shared.s.hidden.append(path)
                },
            ]
        }
        let text = item.text ?? item.title
        list += [
            Result(icon: symbol("textformat.size.larger"), title: "Zobrazit velkým písmem", subtitle: text) { [weak self] in
                self?.showLarge(text)
            },
            Result(icon: symbol("doc.on.clipboard"), title: "Zkopírovat text", subtitle: text) { copyToClipboard(text) },
        ]
        beforeActions = (results, selected)
        results = list
        selected = 0
    }

    /// Returns false when there is no action list to leave.
    func closeActions() -> Bool {
        guard let before = beforeActions else { return false }
        beforeActions = nil
        results = before.results
        selected = before.selected
        return true
    }

    func largeType() {
        guard selected < visible else { return }
        let text = results[selected].text ?? results[selected].title
        close()
        showLarge(text)
    }

    func saveSnippet() {
        guard results.indices.contains(selected), let text = results[selected].snippetSource else { return }
        engine.addSnippet(text)
        type("s ")
    }

    /// Puts text in the field with the cursor at the end.
    private func type(_ text: String) {
        query = text
        DispatchQueue.main.async { (NSApp.keyWindow?.firstResponder as? NSText)?.moveToEndOfDocument(nil) }
    }
}

struct LauncherView: View {
    @ObservedObject var model: Model
    @ObservedObject var prefs = Prefs.shared
    @FocusState private var focused: Bool

    var body: some View {
        let theme = prefs.theme
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    TextField(prefs.s.hint, text: $model.query)
                        .textFieldStyle(.plain)
                        .font(.system(size: prefs.s.fieldSize, weight: .light))
                        .focused($focused)
                    if model.inActions { Text("akce · Esc zpět").font(.system(size: 11)).opacity(0.6) }
                }
                .padding(.horizontal, 12)
                .frame(height: prefs.s.fieldHeight)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: inner))
                if prefs.s.showLogo { Mark(size: prefs.s.fieldHeight - 2) }
            }

            if !model.results.isEmpty {
                VStack(spacing: prefs.s.rowSpacing) {
                    ForEach(Array(model.results.prefix(prefs.s.maxResults).enumerated()), id: \.element.id) { index, result in
                        row(index, result, theme)
                    }
                }
            }
        }
        .padding(10)
        .frame(width: prefs.s.width)
        .foregroundStyle(theme.text)
        .tint(theme.accent)
        .background(theme.background.opacity(prefs.s.opacity))
        .background { if prefs.s.blur { Blur() } }
        .clipShape(RoundedRectangle(cornerRadius: prefs.s.corner))
        .overlay(RoundedRectangle(cornerRadius: prefs.s.corner).strokeBorder(theme.text.opacity(prefs.s.border ? 0.14 : 0), lineWidth: 1))
        .onAppear { focused = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            focused = true
        }
    }

    private var inner: Double { max(prefs.s.corner - 4, 0) }

    private func row(_ index: Int, _ result: Result, _ theme: Theme) -> some View {
        let active = index == model.selected
        let height = prefs.s.rowHeight
        return HStack(spacing: 12) {
            Image(nsImage: result.icon).resizable().scaledToFit().frame(width: height - prefs.s.iconInset, height: height - prefs.s.iconInset)
            VStack(alignment: .leading, spacing: 1) {
                Text(result.title).font(.system(size: prefs.s.titleSize)).lineLimit(1)
                if prefs.s.showSubtitles && height >= 42 && !(result.path?.hasSuffix(".app") ?? false) {
                    Text(result.subtitle).font(.system(size: 12)).opacity(active ? 0.8 : 0.5).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 8)
            Text(active ? "↩" : prefs.s.showNumbers && index < 9 ? "⌘\(index + 1)" : "")
                .font(.system(size: 14, weight: .medium)).monospacedDigit().opacity(active ? 0.85 : 0.45)
        }
        .padding(.horizontal, 10)
        .frame(height: height)
        .foregroundStyle(active ? theme.onAccent : theme.text)
        .background(active ? theme.accent : .clear, in: RoundedRectangle(cornerRadius: inner))
        .contentShape(Rectangle())
        .onTapGesture { model.run(index) }
    }
}

/// The system's blur of whatever is behind the floating panel.
private struct Blur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
