//
//  GalleryPage.swift
//  Stashh
//

import SwiftUI

/// The strip's decoded image at once, the whole photo as soon as it is decoded.
struct GalleryPage: View {
    let url: String
    let isInFront: Bool
    let presenter: GalleryPresenter

    @State private var image: UIImage?

    /// A portrait photo as wide as Stashh keeps it is up to this tall.
    private static let maxPixels = 2400

    init(url: String, isInFront: Bool, presenter: GalleryPresenter) {
        self.url = url
        self.isInFront = isInFront
        self.presenter = presenter
        _image = State(initialValue: Self.small(url))
    }

    private static func small(_ url: String) -> UIImage? {
        URL(string: url).flatMap { ImagePipeline.cached($0, maxPixels: PlacePhoto.maxPixels(drawnSize: PhotoStrip.leadWidth)) }
    }

    var body: some View {
        Group {
            if let image {
                ZoomableImage(image: image, isInFront: isInFront, presenter: presenter)
                    .scaleEffect(isInFront ? presenter.scale : 1)
                    .offset(isInFront ? presenter.offset : .zero)
            } else {
                ProgressView()
            }
        }
        .task {
            guard let source = URL(string: url) else { return }
            if let loaded = try? await ImagePipeline.shared.image(for: source, maxPixels: Self.maxPixels) { image = loaded }
        }
        // A whole photo takes some 15 MB: the pages swiped past let go of theirs.
        .onDisappear { image = Self.small(url) }
    }
}
