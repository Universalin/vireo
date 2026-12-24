import AppKit

/// Unit conversion such as "12 km to mi" or "70 kg to lb".
enum Units {
    private static let table: [String: Dimension] = [
        "mm": UnitLength.millimeters, "cm": UnitLength.centimeters, "m": UnitLength.meters,
        "km": UnitLength.kilometers, "mi": UnitLength.miles, "ft": UnitLength.feet, "in": UnitLength.inches,
        "yd": UnitLength.yards,
        "g": UnitMass.grams, "kg": UnitMass.kilograms, "lb": UnitMass.pounds, "oz": UnitMass.ounces,
        "t": UnitMass.metricTons,
        "c": UnitTemperature.celsius, "f": UnitTemperature.fahrenheit, "k": UnitTemperature.kelvin,
        "ml": UnitVolume.milliliters, "l": UnitVolume.liters, "gal": UnitVolume.gallons,
        "kmh": UnitSpeed.kilometersPerHour, "mph": UnitSpeed.milesPerHour, "ms": UnitSpeed.metersPerSecond,
        "kb": UnitInformationStorage.kilobytes, "mb": UnitInformationStorage.megabytes,
        "gb": UnitInformationStorage.gigabytes, "tb": UnitInformationStorage.terabytes,
        "s": UnitDuration.seconds, "min": UnitDuration.minutes, "h": UnitDuration.hours,
    ]

    static func convert(_ input: String) -> String? {
        let pattern = #/^\s*(-?[0-9]+(?:[.,][0-9]+)?)\s*([a-z]+)\s+(?:na|to|in|do)\s+([a-z]+)\s*$/#
        guard let match = input.lowercased().wholeMatch(of: pattern),
              let value = Double(match.1.replacingOccurrences(of: ",", with: ".")),
              let from = table[String(match.2)], let to = table[String(match.3)],
              type(of: from).baseUnit().symbol == type(of: to).baseUnit().symbol else { return nil }
        let base = from.converter.baseUnitValue(fromValue: value)
        let result = to.converter.value(fromBaseUnitValue: base)
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.maximumFractionDigits = 4
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: result)).map { "\($0) \(match.3)" }
    }
}

/// Current time in other places, searched by time zone name.
enum WorldClock {
    static func find(_ query: String) -> [(city: String, time: String)] {
        let wanted = normalized(query)
        guard wanted.count > 1 else { return [] }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "HH:mm, EEEE, MMMM d"
        return TimeZone.knownTimeZoneIdentifiers
            .filter { normalized($0.replacingOccurrences(of: "_", with: " ")).contains(wanted) }
            .prefix(6).map { id in
                formatter.timeZone = TimeZone(identifier: id)
                return (id.replacingOccurrences(of: "_", with: " "), formatter.string(from: Date()))
            }
    }
}

/// Placeholders usable in snippets.
func expand(_ text: String) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US")
    formatter.dateFormat = "MMM d, yyyy"
    var result = text.replacingOccurrences(of: "{date}", with: formatter.string(from: Date()))
    formatter.dateFormat = "HH:mm"
    result = result.replacingOccurrences(of: "{time}", with: formatter.string(from: Date()))
    let clipboard = Prefs.shared.s.snippetClipboard ? NSPasteboard.general.string(forType: .string) ?? "" : ""
    return result.replacingOccurrences(of: "{clipboard}", with: clipboard)
}

/// Copies text and, if the user allowed it, pastes it into the app in front.
func deliver(_ text: String) {
    copyToClipboard(text)
    guard Prefs.shared.s.pasteDirectly, AXIsProcessTrusted() else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
        let source = CGEventSource(stateID: .combinedSessionState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }
}

/// Opens an app, folder, file or web address typed by the user.
func openTarget(_ target: String) {
    let text = target.trimmingCharacters(in: .whitespaces)
    if text.isEmpty { return }
    if text.hasPrefix("/") || text.hasPrefix("~") {
        NSWorkspace.shared.open(URL(fileURLWithPath: (text as NSString).expandingTildeInPath))
    } else if let url = URL(string: text), url.scheme != nil {
        if ["http", "https"].contains(url.scheme) && !Prefs.shared.s.allowWeb { return }
        NSWorkspace.shared.open(url)
    }
}

/// Random passwords from the system's secure generator.
enum Password {
    static func length(_ query: String) -> Int { min(max(Int(query) ?? 16, 8), 64) }

    static func make(_ length: Int, symbols: Bool) -> String {
        // Look-alike characters (l, I, 1, O, 0) are left out.
        let pool = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789" + (symbols ? "!#$%&*+-=?@_" : ""))
        return String((0..<length).map { _ in pool.randomElement()! })
    }
}

/// "#ff8800" to "rgb(255, 136, 0)".
enum Color24 {
    static func describe(_ input: String) -> String? {
        guard input.count == 7, input.hasPrefix("#"), input.dropFirst().allSatisfy(\.isHexDigit),
              let v = Int(input.dropFirst(), radix: 16) else { return nil }
        return "rgb(\(v >> 16 & 255), \(v >> 8 & 255), \(v & 255))"
    }
}

/// Copies a secret so that clipboard histories (ours included) skip it.
func copySecret(_ text: String) {
    let board = NSPasteboard.general
    board.clearContents()
    let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    board.declareTypes([.string, concealed], owner: nil)
    board.setString(text, forType: .string)
    board.setString("", forType: concealed)
}
