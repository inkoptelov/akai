import SwiftUI

extension Palette {
    static let window = dynamic(0xEBEBEE, 0x000000)
    static let composerBand = dynamic(0xF7F7F8, 0x191919)
#if os(macOS)
    static let sidebarPanel = background
#else
    static let sidebarPanel = sidebar
#endif
}

enum Zones {
    static let panelRadius: CGFloat = 12
    static let gap: CGFloat = 8
    static let bandTop: CGFloat = 12
}

struct ComposerBand: View {
    var body: some View {
        Palette.composerBand
            .overlay(alignment: .top) {
                Palette.border
                    .frame(height: 1)
            }
            .allowsHitTesting(false)
    }
}

extension View {
    func chatPanel() -> some View {
        let shape = RoundedRectangle(cornerRadius: Zones.panelRadius, style: .continuous)
        return background(Palette.background, in: shape)
            .clipShape(shape)
            .padding([.horizontal, .bottom], Zones.gap)
            .background(Palette.window)
    }

    func sidePanel() -> some View {
        let shape = RoundedRectangle(cornerRadius: Zones.panelRadius, style: .continuous)
        return clipShape(shape)
            .padding([.trailing, .bottom], Zones.gap)
            .background(Palette.window)
    }
}
