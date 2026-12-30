//
//  DieCutText.swift
//  Stashh
//

import SwiftUI

/// Words written on a map: a solid white edge follows the letters, like the edge of a sticker, so
/// they read over streets and sea without dimming the map.
private struct DieCutRenderer: TextRenderer {
    let edge: CGFloat

    /// The edge is drawn outside the letters.
    var displayPadding: EdgeInsets {
        EdgeInsets(top: edge * 2, leading: edge * 2, bottom: edge * 2, trailing: edge * 2)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        // A blur spreads the letters, and the threshold turns everything it touched solid again.
        var outline = context
        outline.addFilter(.alphaThreshold(min: 0.12, color: AppColor.white))
        outline.addFilter(.blur(radius: edge))
        outline.drawLayer { layer in
            for line in layout { layer.draw(line) }
        }
        for line in layout { context.draw(line) }
    }
}

extension View {
    /// A white edge around the letters of the text inside.
    func dieCut(edge: CGFloat) -> some View {
        textRenderer(DieCutRenderer(edge: edge))
    }
}
