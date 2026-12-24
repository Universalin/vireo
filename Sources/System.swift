import AppKit

/// Built-in entries: System Settings pages and safe system commands.
enum System {
    static let panes: [(name: String, symbol: String, id: String)] = [
        ("Wi-Fi", "wifi", "com.apple.wifi-settings-extension"),
        ("Bluetooth", "dot.radiowaves.left.and.right", "com.apple.BluetoothSettings"),
        ("Síť", "network", "com.apple.Network-Settings.extension"),
        ("Zvuk", "speaker.wave.2.fill", "com.apple.Sound-Settings.extension"),
        ("Monitory (displeje)", "display", "com.apple.Displays-Settings.extension"),
        ("Baterie", "battery.75", "com.apple.Battery-Settings.extension"),
        ("Klávesnice", "keyboard", "com.apple.Keyboard-Settings.extension"),
        ("Trackpad", "hand.point.up.left.fill", "com.apple.Trackpad-Settings.extension"),
        ("Soukromí a zabezpečení", "hand.raised.fill", "com.apple.settings.PrivacySecurity.extension"),
        ("Úložiště", "internaldrive", "com.apple.settings.Storage"),
        ("Aktualizace softwaru", "arrow.down.circle", "com.apple.Software-Update-Settings.extension"),
    ]

    static let commands: [(name: String, detail: String, symbol: String, path: String, args: [String])] = [
        ("Uspat Mac", "Sleep", "moon.fill", "/usr/bin/pmset", ["sleepnow"]),
        ("Vypnout displej", "Zhasne obrazovku", "display", "/usr/bin/pmset", ["displaysleepnow"]),
        ("Spořič obrazovky", "Screensaver", "sparkles", "/usr/bin/open", ["-a", "ScreenSaverEngine"]),
        ("Otevřít Koš", "Trash", "trash", "/usr/bin/open", [NSHomeDirectory() + "/.Trash"]),
    ]

    static func run(_ path: String, _ args: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        try? process.run()
    }
}
