//
//  PlacePhoto.swift
//  Stashh
//

import SwiftUI

// MARK: - PlacePhoto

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
                RemotePhoto(url: source, maxPixels: maxPixels) { art }
                    // Another URL is another photo: it starts from its own cache entry.
                    .id(source)
            } else {
                art
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private var art: some View {
        Rectangle()
            .fill(AppGradient.category(category))
            .background(AppColor.surfaceCard)
            .overlay {
                CategoryGlyph(category: category, size: glyphSize).opacity(0.5)
            }
    }
}

// MARK: - RemotePhoto

/// A photo from its address, filling the frame it is given: grey until it is there.
struct RemotePhoto<Fallback: View>: View {
    let url: URL
    let maxPixels: Int
    /// For a photo that does not come, as without a connection.
    let fallback: Fallback
    @State private var image: UIImage?
    @State private var isMissing = false

    init(url: URL, maxPixels: Int, @ViewBuilder fallback: () -> Fallback) {
        self.url = url
        self.maxPixels = maxPixels
        self.fallback = fallback()
        // Already decoded: on screen in the first frame, with nothing to fade.
        _image = State(initialValue: ImagePipeline.cached(url, maxPixels: maxPixels))
    }

    var body: some View {
        AppColor.fill
            .overlay {
                if isMissing { fallback.transition(.opacity) }
            }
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
                let loaded = try? await ImagePipeline.shared.image(for: url, maxPixels: maxPixels)
                // Scrolled away before it came: it is asked for again on return.
                guard !Task.isCancelled else { return }
                withAnimation(Motion.fade) {
                    image = loaded
                    isMissing = loaded == nil
                }
            }
    }
}
