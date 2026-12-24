import SwiftUI

/// Logo inside the app, without the icon plate: Art/Logo.png.
struct Mark: View {
    var size: CGFloat
    private static let art = Bundle.main.url(forResource: "Logo", withExtension: "png").flatMap { NSImage(contentsOf: $0) } ?? NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "Vireo") ?? NSImage()

    var body: some View {
        Image(nsImage: Self.art).resizable().interpolation(.high).scaledToFit().frame(width: size, height: size)
    }
}
