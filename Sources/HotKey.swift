import SwiftUI
import Carbon.HIToolbox

/// Global hotkeys: id 1 opens the launcher, higher ids run user shortcuts.
final class HotKey: ObservableObject {
    /// nil, "main" or the id of the shortcut whose hotkey is being recorded.
    @Published var recording: String?
    @Published var failed = false
    private var refs: [EventHotKeyRef] = []
    private var actions: [UInt32: Action] = [:]
    private var monitor: Any?

    func action(for id: UInt32) -> Action? { actions[id] }

    func register() {
        unregister()
        let s = Prefs.shared.s
        failed = !add(s.keyCode, s.modifiers, id: 1)
        var id: UInt32 = 1
        for action in s.actions {
            guard let code = action.keyCode, let modifiers = action.modifiers else { continue }
            id += 1
            if add(code, modifiers, id: id) { actions[id] = action }
        }
    }

    private func add(_ code: Int, _ modifiers: Int, id: UInt32) -> Bool {
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(code), UInt32(modifiers), EventHotKeyID(signature: 0x434D5053, id: id),
                                         GetApplicationEventTarget(), 0, &ref)
        if let ref { refs.append(ref) }
        return status == noErr
    }

    private func unregister() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        actions = [:]
    }

    func record(_ target: String) {
        guard recording == nil else { return }
        recording = target
        unregister()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if Int(event.keyCode) == kVK_Escape { finish(); return nil }
            let flags = event.modifierFlags
            guard !flags.intersection([.command, .option, .control]).isEmpty else { return nil }
            var carbon = 0
            var label = ""
            if flags.contains(.control) { carbon |= controlKey; label += "⌃" }
            if flags.contains(.option) { carbon |= optionKey; label += "⌥" }
            if flags.contains(.shift) { carbon |= shiftKey; label += "⇧" }
            if flags.contains(.command) { carbon |= cmdKey; label += "⌘" }
            label += Int(event.keyCode) == kVK_Space ? "Mezerník" : (event.charactersIgnoringModifiers ?? "?").uppercased()
            var s = Prefs.shared.s
            if recording == "main" {
                s.keyCode = Int(event.keyCode)
                s.modifiers = carbon
                s.keyLabel = label
            } else if let i = s.actions.firstIndex(where: { $0.id.uuidString == self.recording }) {
                s.actions[i].keyCode = Int(event.keyCode)
                s.actions[i].modifiers = carbon
                s.actions[i].keyLabel = label
            }
            Prefs.shared.s = s
            finish()
            return nil
        }
    }

    func finish() {
        guard recording != nil else { return }
        recording = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        register()
    }
}
