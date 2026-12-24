import SwiftUI

struct Theme: Identifiable {
    let id: String
    let name: String
    let dark: Bool
    let background: Color
    let text: Color
    let accent: Color
    let onAccent: Color

    static let customID = "vlastni"

    static func custom(_ c: CustomColors) -> Theme {
        let luminance = 0.299 * Double(c.background >> 16 & 255) + 0.587 * Double(c.background >> 8 & 255)
            + 0.114 * Double(c.background & 255)
        return Theme(customID, "Custom", dark: luminance < 128, c.background, c.text, c.accent, c.onAccent)
    }

    static func rgb(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }

    private init(_ id: String, _ name: String, dark: Bool, _ background: Int, _ text: Int, _ accent: Int, _ onAccent: Int) {
        self.id = id
        self.name = name
        self.dark = dark
        self.background = Theme.rgb(background)
        self.text = Theme.rgb(text)
        self.accent = Theme.rgb(accent)
        self.onAccent = Theme.rgb(onAccent)
    }

    static let all = [
        Theme("vireo", "Vireo", dark: true, 0x1B2018, 0xF6F7F0, 0x6E8B1F, 0xFFFFFF),
        Theme("grafit", "Graphite", dark: true, 0x232428, 0xF4F4F5, 0x4C5466, 0xFFFFFF),
        Theme("ocean", "Ocean", dark: true, 0x0F1B2D, 0xFFFFFF, 0x2F6FED, 0xFFFFFF),
        Theme("les", "Forest", dark: true, 0x142019, 0xFFFFFF, 0x2E7D4F, 0xFFFFFF),
        Theme("svestka", "Plum", dark: true, 0x1E1628, 0xFFFFFF, 0x7C4DCC, 0xFFFFFF),
        Theme("cerna", "Black", dark: true, 0x050506, 0xF4F4F5, 0x3A3B40, 0xFFFFFF),
        Theme("pulnoc", "Midnight", dark: true, 0x0A0C18, 0xF2F3FF, 0x343C8C, 0xFFFFFF),
        Theme("uhel", "Coal", dark: true, 0x141414, 0xEDEDED, 0x8C3B2E, 0xFFFFFF),
        Theme("svetly", "Light", dark: false, 0xF2F2F4, 0x1C1C1E, 0x2F6FED, 0xFFFFFF),
        Theme("pisek", "Sand", dark: false, 0xF3EBDD, 0x2B2418, 0x8A6A45, 0xFFFFFF),
    ]

    static func named(_ id: String?) -> Theme { all.first { $0.id == id } ?? all[0] }
}
