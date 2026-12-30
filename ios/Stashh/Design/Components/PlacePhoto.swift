//
//  PlacePhoto.swift
//  Stashh
//

import SwiftUI

// MARK: - PlacePhoto

/// A place's photo over its category's gradient, which shows while the photo loads and stays when
/// there is none. Fills the frame it is given; the caller sets the size and the shape.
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
        Rectangle()
            .fill(AppGradient.category(category))
            .background(AppColor.surfaceCard)
            .overlay {
                CategoryGlyph(category: category, size: glyphSize).opacity(0.5)
            }
            .overlay {
                if let source {
                    LoadedPhoto(url: source, maxPixels: maxPixels)
                        // Another URL is another photo: it starts from its own cache entry.
                        .id(source)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

// MARK: - LoadedPhoto

private struct LoadedPhoto: View {
    let url: URL
    let maxPixels: Int
    @State private var image: UIImage?

    init(url: URL, maxPixels: Int) {
        self.url = url
        self.maxPixels = maxPixels
        // Already decoded: on screen in the first frame, with nothing to fade.
        _image = State(initialValue: ImagePipeline.cached(url, maxPixels: maxPixels))
    }

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .task {
                guard image == nil else { return }
                guard let loaded = try? await ImagePipeline.shared.image(for: url, maxPixels: maxPixels) else { return }
                withAnimation(Motion.fade) { image = loaded }
            }
    }
}
