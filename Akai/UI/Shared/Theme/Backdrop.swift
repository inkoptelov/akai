import SwiftUI

extension Palette {
    static let backdropTop = background
    static let backdropBottom = dynamic(0xE8EDFA, 0x1C2130)

    static func backdrop(_ edge: VerticalEdge) -> Color {
        edge == .top ? backdropTop : backdropBottom
    }
}

struct Backdrop: View {
    var body: some View {
        LinearGradient(
            stops: [
                Gradient.Stop(color: Palette.backdropTop, location: 0),
                Gradient.Stop(color: Palette.backdropTop, location: 0.25),
                Gradient.Stop(color: Palette.backdropBottom, location: 0.88),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .allowsHitTesting(false)
    }
}
