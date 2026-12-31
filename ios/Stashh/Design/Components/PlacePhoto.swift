//
//  PlacePhoto.swift
//  Stashh
//

import SwiftUI

/// A place's photo: plain grey while it loads, the category's gradient and symbol where there is none.
/// Fills the frame it is given; the caller sets the size and the shape.
struct PlacePhoto: View {
    let url: String?
    let category: PlaceCategory
    /// The longest side it is drawn at, in points: what the photo is decoded to.
    let drawnSize: CGFloat
    var glyphSize: CGFloat = 40

    /// iPhone screens draw at three pixels a point.
    private static let pixelsPerPoint: CGFloat = 3

    private var source: URL? { url.flatMap(URL.init(string:)) }
    private var maxPixels: Int { Self.maxPixels(drawnSize: drawnSize) }

    /// The size a photo drawn this large is decoded to, and so cached under.
    static func maxPixels(drawnSize: CGFloat) -> Int { Int(drawnSize * pixelsPerPoint) }

    var body: some View {
        Group {
            if let source {
                RemotePhoto(url: source, maxPixels: maxPixels) {
                    CategoryArt(category: category, glyphSize: glyphSize)
                }
                    // Another URL is another photo: it starts from its own cache entry.
                    .id(source)
            } else {
                CategoryArt(category: category, glyphSize: glyphSize)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}
