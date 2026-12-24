import SwiftUI
import Charts

/// How often the launcher was used in the last four weeks.
struct UsagePane: View {
    @ObservedObject var prefs = Prefs.shared

    private var days: [(date: Date, count: Int)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<28).reversed().map { back in
            let date = calendar.date(byAdding: .day, value: -back, to: today)!
            return (date, prefs.s.usageDays[Prefs.day.string(from: date)] ?? 0)
        }
    }

    var body: some View {
        let data = days
        let total = data.reduce(0) { $0 + $1.count }
        let text = "In the last 28 days you used Vireo \(total)×. \(prefs.s.launches)× in total."
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Text(text)
                Spacer()
                Button("Copy") { copyToClipboard(text) }
            }
            .padding(14)
            .background(RailStyle.header)
            Divider()
            Chart(data, id: \.date) { day in
                AreaMark(x: .value("Day", day.date), y: .value("Uses", day.count))
                    .foregroundStyle(Color.accentColor.opacity(0.55))
                LineMark(x: .value("Day", day.date), y: .value("Uses", day.count))
                    .foregroundStyle(Color.accentColor)
            }
            .chartYScale(domain: 0...max(4, data.map(\.count).max() ?? 0))
            .padding(28)
        }
    }
}

/// Style list on the left, the launcher over the desktop picture on the right.
struct AppearancePane: View {
    @ObservedObject var prefs = Prefs.shared
    @State private var tab = 0

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Theme.all) { theme in
                        row(theme.name, theme.dark ? "Dark style" : "Light style", theme.background, theme.accent,
                            chosen: prefs.s.theme == theme.id) { prefs.s.theme = theme.id }
                    }
                }
                .padding(6)
            }
            .frame(width: 236)
            .background(RailStyle.list)

            VStack(spacing: 0) {
                Picker("Show", selection: $tab) {
                    Text("Preview").tag(0)
                    Text("Colors and glass").tag(1)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                .padding(10)
                if tab == 0 { stage } else { options }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func row(_ name: String, _ detail: String, _ fill: Color, _ stripe: Color, chosen: Bool,
                     pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            HStack(spacing: 10) {
                HStack(spacing: 0) { fill; stripe.frame(width: 8) }
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(.white.opacity(0.35)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(name).font(.system(size: 13))
                    Text(detail).font(.system(size: 11)).opacity(0.65)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(height: 44)
            .background(chosen ? Color.white.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var options: some View {
        ScrollView {
            VStack(spacing: 4) {
                FormGroup("Settings window color") {
                    HStack(spacing: 8) {
                        ForEach(RailPalette.all) { palette in
                            Button { prefs.s.tint = palette.id } label: {
                                Text(palette.name).font(.system(size: 11)).foregroundStyle(.white)
                                    .frame(width: 92, height: 34)
                                    .background(palette.rail, in: RoundedRectangle(cornerRadius: 5))
                                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(
                                        prefs.s.tint == palette.id ? Color.white : .white.opacity(0.2),
                                        lineWidth: prefs.s.tint == palette.id ? 2 : 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                FormGroup("Glass and edges") {
                    SliderRow("Background opacity", $prefs.s.opacity, 0.5...1.0, 0.01, unit: "%")
                    SliderRow("Corner radius", $prefs.s.corner, 0...24, 1)
                    Check("Blur", "Blur what is behind the window", $prefs.s.blur)
                    Check("Shadow", "Show under the window", $prefs.s.shadow)
                    Check("Border", "Thin line around", $prefs.s.border)
                }
                FormGroup("Custom colors") {
                    color("Background", \.background)
                    color("Text", \.text)
                    color("Selected row", \.accent)
                    color("Selected row text", \.onAccent)
                    Note("Changing a color switches to the custom style.")
                }
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
    }

    private func color(_ title: String, _ key: WritableKeyPath<CustomColors, Int>) -> some View {
        FormRow(title) {
            ColorPicker(title, selection: Binding(
                get: { Theme.rgb(prefs.s.colors[keyPath: key]) },
                set: { new in
                    guard let c = NSColor(new).usingColorSpace(.sRGB) else { return }
                    var s = prefs.s
                    s.colors[keyPath: key] = Int(c.redComponent * 255) << 16 | Int(c.greenComponent * 255) << 8
                        | Int(c.blueComponent * 255)
                    s.theme = Theme.customID
                    prefs.s = s
                }), supportsOpacity: false)
                .labelsHidden()
        }
    }

    private var wallpaper: NSImage? {
        NSScreen.main.flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }.flatMap { NSImage(contentsOf: $0) }
    }

    private var stage: some View {
        let theme = prefs.theme
        let rows = [("Calendar", "Calendar"), ("Calculator", "Calculator"), ("Contacts", "Contacts"),
                    ("Font Book", "Font Book")]
        return ZStack {
            if let wallpaper {
                Color.clear.overlay(Image(nsImage: wallpaper).resizable().scaledToFill()).clipped()
            } else {
                LinearGradient(colors: [RailStyle.tint, RailStyle.rail], startPoint: .top, endPoint: .bottom)
            }
            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    Text("ca").font(.system(size: 28, weight: .light))
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: max(prefs.s.corner - 4, 0)))
                    if prefs.s.showLogo { Mark(size: 42) }
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { index, item in
                    HStack(spacing: 10) {
                        AppIconImage(item.1, size: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.0).font(.system(size: 15))
                            if prefs.s.showSubtitles { Text("Applications").font(.system(size: 11)).opacity(0.6) }
                        }
                        Spacer()
                        Text(index == 0 ? "↩" : prefs.s.showNumbers ? "⌘\(index + 1)" : "").font(.system(size: 13)).opacity(0.7)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 46)
                    .foregroundStyle(index == 0 ? theme.onAccent : theme.text)
                    .background(index == 0 ? theme.accent : .clear,
                                in: RoundedRectangle(cornerRadius: max(prefs.s.corner - 4, 0)))
                }
            }
            .padding(10)
            .foregroundStyle(theme.text)
            .background(theme.background.opacity(prefs.s.opacity))
            .clipShape(RoundedRectangle(cornerRadius: prefs.s.corner))
            .overlay(RoundedRectangle(cornerRadius: prefs.s.corner).stroke(theme.text.opacity(0.18)))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
            .padding(.horizontal, 50)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

