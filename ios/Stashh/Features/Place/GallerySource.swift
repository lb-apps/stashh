//
//  GallerySource.swift
//  Stashh
//

import SwiftUI
import UIKit

/// A photo of the strip in a view of its own, which is what UIKit's zoom starts from.
struct GallerySource<Photo: View>: UIViewControllerRepresentable {
    let url: String
    let radius: CGFloat
    let presenter: GalleryPresenter
    @ViewBuilder let photo: Photo

    func makeUIViewController(context: Context) -> UIHostingController<Photo> {
        let controller = UIHostingController(rootView: photo)
        controller.safeAreaRegions = []
        controller.view.backgroundColor = .clear
        controller.view.layer.cornerRadius = radius
        controller.view.layer.cornerCurve = .continuous
        controller.view.clipsToBounds = true
        // The strip's button takes the taps.
        controller.view.isUserInteractionEnabled = false
        return controller
    }

    func updateUIViewController(_ controller: UIHostingController<Photo>, context: Context) {
        controller.rootView = photo
        presenter.register(controller.view, for: url)
    }
}
