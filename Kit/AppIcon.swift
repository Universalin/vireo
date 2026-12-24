import SwiftUI

/// Base plate for app icons on the macOS grid (1024 canvas): gradient, top light, soft depth.
/// Put the app's own emblem in as content; it is drawn on an 824 pt plate.
public struct IconPlate<Content: View>: View {
    let top: Color
    let bottom: Color
    let size: CGFloat
    let content: Content

    public init(top: Color, bottom: Color, size: CGFloat, @ViewBuilder content: () -> Content) {
        self.top = top
        self.bottom = bottom
        self.size = size
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 186, style: .continuous)
        ZStack {
            shape.fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.3), radius: 18, y: 12)
            shape.fill(RadialGradient(colors: [.white.opacity(0.28), .clear],
                                      center: .init(x: 0.3, y: 0.05), startRadius: 0, endRadius: 640))
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.02)],
                                              startPoint: .top, endPoint: .bottom), lineWidth: 5)
            content
        }
        .frame(width: 824, height: 824)
        .frame(width: 1024, height: 1024)
        .scaleEffect(size / 1024)
        .frame(width: size, height: size)
    }
}
