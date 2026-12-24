import AppKit

/// Built-in entries: System Settings pages and safe system commands.
enum System {
    static let panes: [(name: String, symbol: String, id: String)] = [
        ("Wi-Fi", "wifi", "com.apple.wifi-settings-extension"),
        ("Bluetooth", "dot.radiowaves.left.and.right", "com.apple.BluetoothSettings"),
        ("Network", "network", "com.apple.Network-Settings.extension"),
        ("Sound", "speaker.wave.2.fill", "com.apple.Sound-Settings.extension"),
        ("Displays", "display", "com.apple.Displays-Settings.extension"),
        ("Battery", "battery.75", "com.apple.Battery-Settings.extension"),
        ("Keyboard", "keyboard", "com.apple.Keyboard-Settings.extension"),
        ("Trackpad", "hand.point.up.left.fill", "com.apple.Trackpad-Settings.extension"),
        ("Privacy & Security", "hand.raised.fill", "com.apple.settings.PrivacySecurity.extension"),
        ("Storage", "internaldrive", "com.apple.settings.Storage"),
        ("Software Update", "arrow.down.circle", "com.apple.Software-Update-Settings.extension"),
    ]

    static let commands: [(name: String, detail: String, symbol: String, path: String, args: [String])] = [
        ("Put Mac to sleep", "Sleep", "moon.fill", "/usr/bin/pmset", ["sleepnow"]),
        ("Turn off display", "Blanks the screen", "display", "/usr/bin/pmset", ["displaysleepnow"]),
        ("Screen saver", "Screensaver", "sparkles", "/usr/bin/open", ["-a", "ScreenSaverEngine"]),
        ("Open Trash", "Trash", "trash", "/usr/bin/open", [NSHomeDirectory() + "/.Trash"]),
    ]

    static func run(_ path: String, _ args: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        try? process.run()
    }
}
