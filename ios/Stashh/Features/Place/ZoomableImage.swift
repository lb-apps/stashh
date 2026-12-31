//
//  ZoomableImage.swift
//  Stashh
//

import SwiftUI

/// SwiftUI has no zooming scroll view; `UIScrollView` is the one Photos uses, with its own
/// pinch, bounce and panning, and it hands a swipe at the edge on to the gallery.
struct ZoomableImage: UIViewRepresentable {
    let image: UIImage
    let isInFront: Bool
    let presenter: GalleryPresenter

    func makeUIView(context: Context) -> ZoomingScrollView { ZoomingScrollView(presenter: presenter) }

    func updateUIView(_ view: ZoomingScrollView, context: Context) {
        view.image = image
        // Swiped away while close up: it is whole again on return.
        if isInFront { presenter.frontPhoto = view.imageView } else { view.zoomScale = view.minimumZoomScale }
    }
}
