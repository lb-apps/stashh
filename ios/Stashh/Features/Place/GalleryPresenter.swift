//
//  GalleryPresenter.swift
//  Stashh
//

import SwiftUI
import UIKit

/// Opens a place's gallery out of the strip's photo and closes it back into the one in front, with
/// the system's zoom. The drag that closes it is ours: the system's own gives up on any drag that
/// is not almost straight down, and a thumb does not move straight down.
@MainActor
@Observable
final class GalleryPresenter {
    /// The gallery's photo in front, by URL: closing lands on it.
    private(set) var front: String?
    /// The strip's first photo. Turning a page takes it along, so the photo is there to land on.
    var leading: String?

    /// How far the photo in front is held from its place; nil while no finger holds it.
    private var drag: Drag?
    private var isClosing = false

    /// The strip's photos on screen, by URL.
    @ObservationIgnored private let sources = NSMapTable<NSString, UIView>.strongToWeakObjects()
    @ObservationIgnored private weak var controller: UIViewController?
    /// The view that shows the photo in front.
    @ObservationIgnored weak var frontPhoto: UIView?

    var isDragging: Bool { drag != nil }
    var scale: CGFloat { drag?.scale ?? 1 }
    var offset: CGSize { drag?.offset ?? .zero }
    /// The black behind the photo clears as the photo leaves.
    var backdropOpacity: CGFloat { isClosing ? 0 : 1 - (drag?.progress ?? 0) }

    func present(_ model: PlaceViewModel, at url: String) {
        guard let presenter = sources.object(forKey: url as NSString)?.nearestViewController else { return }
        front = url
        drag = nil
        isClosing = false

        let options = UIViewController.Transition.ZoomOptions()
        options.interactiveDismissShouldBegin = { _ in false }
        options.alignmentRectProvider = { [weak self] context in
            guard let photo = self?.frontPhoto else { return nil }
            // The part of the photo the strip shows, so the two lie on each other while one fades into the other.
            let shown = photo.bounds.centered(aspectRatio: context.sourceView.bounds.size)
            return photo.convert(shown, to: context.zoomedViewController.view)
        }
        let controller = UIHostingController(rootView: PhotoGallery(model: model, presenter: self))
        // Over the place, which shows again as soon as the photo is held.
        controller.modalPresentationStyle = .overFullScreen
        controller.modalPresentationCapturesStatusBarAppearance = true
        controller.view.backgroundColor = .clear
        controller.preferredTransition = .zoom(options: options) { [weak self] _ in
            self?.front.flatMap { self?.sources.object(forKey: $0 as NSString) }
        }
        self.controller = controller
        presenter.present(controller, animated: true)
    }

    func turn(to url: String) {
        guard url != front else { return }
        front = url
        leading = url
    }

    func close() {
        // Gone before the photo is small, or the black would frame it on its way.
        withAnimation(Motion.fade.speed(2)) { isClosing = true }
        controller?.dismiss(animated: true)
    }

    // MARK: Drag

    func dragChanged(_ translation: CGPoint, from start: CGPoint, in size: CGSize) {
        guard !isClosing else { return }
        drag = Drag(translation: translation, start: start, size: size)
    }

    /// Lets go: closes when the photo was on its way down, puts it back otherwise.
    func dragEnded(velocity: CGPoint) {
        guard let drag, !isClosing else { return }
        if drag.closes(at: velocity) { close() } else { dragCancelled() }
    }

    func dragCancelled() {
        guard !isClosing else { return }
        withAnimation(Motion.pop) { drag = nil }
    }

    fileprivate func register(_ view: UIView, for url: String) {
        sources.setObject(view, forKey: url as NSString)
    }
}

// MARK: - Drag

private struct Drag {
    let translation: CGPoint
    /// Where the finger came down.
    let start: CGPoint
    let size: CGSize

    private static let smallest: CGFloat = 0.6
    /// How long a flick is followed on, in seconds.
    private static let carry: CGFloat = 0.15
    /// The part of the screen's height a photo has to be on its way over to close.
    private static let closingShare: CGFloat = 0.15

    /// 0 in its place, 1 half a screen down.
    var progress: CGFloat { min(max(translation.y / (size.height / 2), 0), 1) }
    var scale: CGFloat { 1 - (1 - Self.smallest) * progress }
    /// Shrinks around the finger, so it stays on the same spot of the photo.
    var offset: CGSize {
        CGSize(
            width: translation.x + (1 - scale) * (start.x - size.width / 2),
            height: translation.y + (1 - scale) * (start.y - size.height / 2)
        )
    }

    func closes(at velocity: CGPoint) -> Bool {
        velocity.y > -100 && translation.y + velocity.y * Self.carry > size.height * Self.closingShare
    }
}

// MARK: - Source

private extension CGRect {
    /// The largest rectangle of these proportions in the middle of this one.
    func centered(aspectRatio: CGSize) -> CGRect {
        guard aspectRatio.width > 0, aspectRatio.height > 0 else { return self }
        let scale = min(width / aspectRatio.width, height / aspectRatio.height)
        let size = CGSize(width: aspectRatio.width * scale, height: aspectRatio.height * scale)
        return CGRect(x: midX - size.width / 2, y: midY - size.height / 2, width: size.width, height: size.height)
    }
}

private extension UIView {
    var nearestViewController: UIViewController? {
        sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first
    }
}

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
