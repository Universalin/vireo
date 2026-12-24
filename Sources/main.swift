import SwiftUI
import Combine
import Carbon.HIToolbox

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let model = Model()
    var panel: Panel!
    var statusItem: NSStatusItem!
    var hosting: NSHostingController<LauncherView>!
    var top: CGFloat = 0
    let hotKey = HotKey()
    var settingsWindow: NSWindow?
    var watcher: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Mods.installExamples()
        hosting = NSHostingController(rootView: LauncherView(model: model))
        hosting.sizingOptions = [.preferredContentSize]
        panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 72),
                      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentViewController = hosting
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        applyAppearance()
        watcher = Prefs.shared.$s.dropFirst().receive(on: DispatchQueue.main).sink { [weak self] s in
            self?.applyAppearance()
            self?.statusItem?.isVisible = s.menuBarIcon
        }
        panel.delegate = self
        model.close = { [weak self] in self?.panel.orderOut(nil) }
        model.showLarge = { [weak self] in self?.showLargeType($0) }
        installEditMenu()

        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--demo-settings"), args.count > i + 2 {
            showSettings(pane: args[i + 1])
            let output = args[i + 2]
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.snapshot(self.settingsWindow!.contentView!.superview!, to: output)
            }
            return
        }

        let args_ = CommandLine.arguments
        if let demo = demoArguments() {
            show()
            model.query = demo.query
            if args_.contains("--actions") { model.openActions() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { self.snapshot(self.hosting.view, to: demo.output) }
            return
        }

        model.engine.history.start()
        installStatusItem()
        installHotKey()
        installKeys()
        showSettings()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if Prefs.shared.s.clearOnQuit && demoArguments() == nil { model.engine.history.clear() }
    }

    func applyAppearance() {
        panel.appearance = NSAppearance(named: Prefs.shared.theme.dark ? .darkAqua : .aqua)
        panel.hasShadow = Prefs.shared.s.shadow
    }

    func demoArguments() -> (query: String, output: String)? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--demo"), args.count > i + 2 else { return nil }
        return (args[i + 1], args[i + 2])
    }

    func snapshot(_ view: NSView, to path: String) {
        if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        }
        NSApp.terminate(nil)
    }

    func showSettings(pane: String? = nil) {
        panel.orderOut(nil)
        if settingsWindow == nil {
            let controller = NSHostingController(rootView: PreferencesView(model: model, hotKey: hotKey, open: pane))
            let window = NSWindow(contentViewController: controller)
            window.title = "Nastavení Vireo"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.appearance = NSAppearance(named: .darkAqua)
            window.setContentSize(NSSize(width: 1040, height: 700))
            window.isReleasedWhenClosed = false
            window.center()
            window.delegate = self
            settingsWindow = window
        }
        // Show a Dock icon only while the settings window is open.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        hotKey.finish()
        NSApp.setActivationPolicy(.accessory)
    }

    // Opening the app again from Finder or Launchpad shows settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    func show() {
        model.reset()
        model.engine.rescan()
        let mouse = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
        let screen = (Prefs.shared.s.onMainScreen ? NSScreen.screens.first : mouse) ?? NSScreen.main!
        let frame = screen.visibleFrame
        top = frame.maxY - frame.height * Prefs.shared.s.position
        panel.setFrameTopLeftPoint(NSPoint(x: frame.minX + (frame.width - Prefs.shared.s.width) * Prefs.shared.s.offsetX, y: top))
        if demoArguments() == nil { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
    }

    /// Shows text huge in the middle of the screen until clicked or a key is pressed.
    func showLargeType(_ text: String) {
        let screen = NSScreen.main!.visibleFrame
        let view = Text(text).font(.system(size: 110, weight: .semibold)).minimumScaleFactor(0.15)
            .multilineTextAlignment(.center).foregroundStyle(.white).padding(48)
            .frame(width: screen.width * 0.9, height: screen.height * 0.5)
            .background(.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 20))
        let window = Panel(contentRect: NSRect(x: screen.midX - screen.width * 0.45, y: screen.midY - screen.height * 0.25,
                                               width: screen.width * 0.9, height: screen.height * 0.5),
                           styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: view)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        var monitor: Any?
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { _ in
            window.close()
            if let monitor { NSEvent.removeMonitor(monitor) }
            return nil
        }
    }

    func toggle() { panel.isVisible ? panel.orderOut(nil) : show() }

    // Keep the top edge still while the result list grows and shrinks.
    func windowDidResize(_ notification: Notification) {
        guard notification.object as? NSWindow === panel else { return }
        if abs(panel.frame.maxY - top) > 0.5 {
            panel.setFrameTopLeftPoint(NSPoint(x: panel.frame.minX, y: top))
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        if notification.object as? NSWindow === settingsWindow { hotKey.finish() }
        else if demoArguments() == nil && Prefs.shared.s.closeOnClickAway { panel.orderOut(nil) }
    }

    func installKeys() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, panel.isKeyWindow else { return event }
            let command = event.modifierFlags.contains(.command)
            switch Int(event.keyCode) {
            case kVK_Escape:
                if model.closeActions() { break }
                if Prefs.shared.s.escClears && !model.query.isEmpty { model.query = "" } else { panel.orderOut(nil) }
            case kVK_Tab: model.openActions()
            case kVK_DownArrow: model.move(1)
            case kVK_UpArrow: model.move(-1)
            case kVK_Return, kVK_ANSI_KeypadEnter: model.run(model.selected)
            default:
                guard command, let key = event.charactersIgnoringModifiers else { return event }
                if key == "s" { model.saveSnippet(); return nil }
                if key == "l" { model.largeType(); return nil }
                if key == "," { showSettings(); return nil }
                // Number row by key code so Czech keyboard layouts work too.
                let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                              kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
                guard let index = digits.firstIndex(of: Int(event.keyCode)) else { return event }
                model.run(index)
            }
            return nil
        }
    }

    func installHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            let delegate = Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue()
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &id)
            if id.id == 1 { delegate.toggle() } else { delegate.hotKey.action(for: id.id)?.targets.forEach(openTarget) }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        hotKey.register()
    }

    /// Needed so ⌘C, ⌘V and ⌘A work in the search field.
    func installEditMenu() {
        let main = NSMenu()
        let item = NSMenuItem()
        let edit = NSMenu(title: "Úpravy")
        edit.addItem(withTitle: "Vyjmout", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Kopírovat", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Vložit", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Vybrat vše", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        item.submenu = edit
        main.addItem(item)
        NSApp.mainMenu = main
    }

    func installStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "Vireo")
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector) {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        add("Otevřít Vireo", #selector(openPanel))
        add("Nastavení…", #selector(openSettings))
        let styles = NSMenu()
        for theme in Theme.all {
            let item = styles.addItem(withTitle: theme.name, action: #selector(pickTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.id
        }
        styles.delegate = self
        let styleItem = NSMenuItem(title: "Styl", action: nil, keyEquivalent: "")
        styleItem.submenu = styles
        menu.addItem(styleItem)
        add("Složka s módy a daty", #selector(openFolder))
        add("Smazat historii schránky", #selector(clearHistory))
        menu.addItem(.separator())
        add("Ukončit Vireo", #selector(quit))
        statusItem.menu = menu
        statusItem.isVisible = Prefs.shared.s.menuBarIcon
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        for item in menu.items {
            item.state = item.representedObject as? String == Prefs.shared.s.theme ? .on : .off
        }
    }

    @objc func pickTheme(_ item: NSMenuItem) { Prefs.shared.s.theme = Theme.named(item.representedObject as? String).id }
    @objc func openSettings() { showSettings() }
    @objc func openPanel() { show() }
    @objc func openFolder() { NSWorkspace.shared.open(appHome) }
    @objc func clearHistory() { model.engine.history.clear() }
    @objc func quit() { NSApp.terminate(nil) }
}

MainActor.assumeIsolated {
    let args = CommandLine.arguments
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
