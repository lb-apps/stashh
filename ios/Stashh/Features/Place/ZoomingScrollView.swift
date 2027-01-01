//
//  ZoomingScrollView.swift
//  Stashh
//

import SwiftUI

final class ZoomingScrollView: UIScrollView, UIScrollViewDelegate {
    private static let closest: CGFloat = 4
    private static let doubleTapped: CGFloat = 2.5

    let imageView = UIImageView()
    private let presenter: GalleryPresenter
    /// Where the drag that holds the photo came down, in the window: this view moves with it.
    private var dragStart: CGPoint = .zero
    /// What the image is laid out for now; a zoomed image is left alone until that changes.
    private var laidOut: (bounds: CGSize, image: CGSize) = (.zero, .zero)

    var image: UIImage? {
        get { imageView.image }
        set {
            guard newValue !== imageView.image else { return }
            imageView.image = newValue
            setNeedsLayout()
        }
    }

    init(presenter: GalleryPresenter) {
        self.presenter = presenter
        super.init(frame: .zero)
        delegate = self
        maximumZoomScale = Self.closest
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        imageView.accessibilityIgnoresInvertColors = true
        addSubview(imageView)
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
        let dragDown = DragDownRecognizer()
        dragDown.addTarget(self, action: #selector(hold))
        addGestureRecognizer(dragDown)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        fitImage()
        centerImage()
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }
    func scrollViewDidZoom(_ scrollView: UIScrollView) { centerImage() }

    /// The whole image inside the screen. The sharp copy has the small one's shape, give or take a
    /// rounded pixel, so replacing it does not undo a zoom.
    private func fitImage() {
        guard let size = image?.size, size.width > 0, size.height > 0, bounds.width > 0, bounds.height > 0 else { return }
        let isSameShape = laidOut.image != .zero
            && abs(laidOut.image.width / laidOut.image.height - size.width / size.height) < 0.01
        guard laidOut.bounds != bounds.size || !isSameShape else { return }
        laidOut = (bounds.size, size)
        zoomScale = 1
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        imageView.frame = CGRect(x: 0, y: 0, width: size.width * scale, height: size.height * scale)
        contentSize = imageView.frame.size
    }

    /// Smaller than the screen in a direction: in the middle of it.
    private func centerImage() {
        let inset = UIEdgeInsets(
            top: max(0, (bounds.height - contentSize.height) / 2),
            left: max(0, (bounds.width - contentSize.width) / 2),
            bottom: 0, right: 0
        )
        if contentInset != inset { contentInset = inset }
    }

    @objc private func hold(_ drag: UIPanGestureRecognizer) {
        guard let window else { return }
        switch drag.state {
        case .began:
            let point = drag.location(in: window)
            let moved = drag.translation(in: window)
            dragStart = CGPoint(x: point.x - moved.x, y: point.y - moved.y)
        case .changed:
            presenter.dragChanged(drag.translation(in: window), from: dragStart, in: window.bounds.size)
        case .ended:
            presenter.dragEnded(velocity: drag.velocity(in: window))
        case .cancelled, .failed:
            presenter.dragCancelled()
        default:
            break
        }
    }

    /// Closer at the finger, or back to the whole photo.
    @objc private func toggleZoom(_ tap: UITapGestureRecognizer) {
        guard zoomScale == minimumZoomScale else { return setZoomScale(minimumZoomScale, animated: true) }
        let point = tap.location(in: imageView)
        let size = CGSize(width: bounds.width / Self.doubleTapped, height: bounds.height / Self.doubleTapped)
        zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
    }
}
