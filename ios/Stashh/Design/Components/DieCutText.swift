//
//  DieCutText.swift
//  Stashh
//

import SwiftUI

/// Words written on a map: a solid white edge follows the letters, like the edge of a sticker, so
/// they read over streets and sea without dimming the map.
///
/// The edge is a layer of its own. A `TextRenderer` that draws outside the letters makes SwiftUI lay
/// the text out in a wider box, which moves lines set to the right and cuts long names too late.
private struct DieCut: ViewModifier {
    let edge: CGFloat

    /// The blur reaches this far past the letters.
    private var reach: CGFloat { edge * 2 }

    func body(content: Content) -> some View {
        content.background {
            GeometryReader { text in
                Canvas { context, size in
                    guard let letters = context.resolveSymbol(id: 0) else { return }
                    // A blur spreads the letters, and the threshold turns everything it touched solid again.
                    context.addFilter(.alphaThreshold(min: 0.12, color: AppColor.white))
                    context.addFilter(.blur(radius: edge))
                    context.draw(letters, at: CGPoint(x: size.width / 2, y: size.height / 2))
                } symbols: {
                    content
                        .frame(width: text.size.width, height: text.size.height)
                        .tag(0)
                }
                .padding(-reach)
            }
            .accessibilityHidden(true)
        }
    }
}

extension View {
    /// A white edge around the letters of the text inside.
    func dieCut(edge: CGFloat) -> some View {
        modifier(DieCut(edge: edge))
    }
}
