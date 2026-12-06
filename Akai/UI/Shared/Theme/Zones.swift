import SwiftUI

enum Zones {
    static let panelRadius: CGFloat = 12
    static let gap: CGFloat = 8
}

struct PaperSurface: ViewModifier {
    var shape: AnyShape

    func body(content: Content) -> some View {
        content
            .background(shape.fill(Palette.sidebar))
            .overlay(shape.stroke(Palette.border, lineWidth: 0.5))
    }
}

extension View {
    func paperSurface(_ shape: some Shape) -> some View {
        modifier(PaperSurface(shape: AnyShape(shape)))
    }

    func sidePanel() -> some View {
        let shape = RoundedRectangle(cornerRadius: Zones.panelRadius, style: .continuous)
        return clipShape(shape)
            .padding([.trailing, .bottom], Zones.gap)
            .background(Palette.background)
    }
}
