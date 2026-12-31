//
//  PhotoGallery.swift
//  Stashh
//

import SwiftUI

/// A place's photos one at a time, full screen: swipe to the next, pinch or double-tap to look
/// closer, drag down to take it back to the strip.
struct PhotoGallery: View {
    let model: PlaceViewModel
    let presenter: GalleryPresenter

    @State private var scroll = ScrollPosition(idType: String.self)

    private var position: Int { presenter.front.flatMap(model.photos.firstIndex(of:)) ?? 0 }

    var body: some View {
        NavigationStack {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(model.photos.enumerated()), id: \.element) { index, url in
                        GalleryPage(url: url, isInFront: url == presenter.front, presenter: presenter)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .accessibilityElement()
                            .accessibilityAddTraits(.isImage)
                            .accessibilityLabel(Text(.placePhotoNumber(index + 1, model.photoCount)))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition($scroll)
            .scrollIndicators(.hidden)
            // The photo runs under the bar untouched; the bar's parts bring their own glass.
            .scrollEdgeEffectHidden(true, for: .all)
            // The cover opens before its pages have a width: the first photo is gone to once they do.
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                if width > 0, let front = presenter.front { scroll.scrollTo(id: front) }
            }
            .onScrollPhaseChange { _, phase in
                if phase == .idle, let front = scroll.viewID(type: String.self) { presenter.turn(to: front) }
            }
            .ignoresSafeArea()
            .background { AppColor.photoBackdrop.opacity(presenter.backdropOpacity).ignoresSafeArea() }
            .containerBackground(.clear, for: .navigation)
            .toolbarVisibility(presenter.isDragging ? .hidden : .visible, for: .navigationBar)
            .animation(Motion.fade, value: presenter.isDragging)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    if model.photoCount > 1 {
                        Text(verbatim: "\(position + 1) / \(model.photoCount)")
                            .textStyle(.numeralCaption)
                            .contentTransition(.numericText(value: Double(position)))
                            .animation(Motion.fade, value: position)
                            .padding(.horizontal, Spacing.lg)
                            .padding(.vertical, Spacing.sm)
                            .glassEffect()
                            .accessibilityHidden(true)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { presenter.close() }.tint(AppColor.white)
                }
            }
            .toolbarTitleDisplayMode(.inline)
            .statusBarHidden()
        }
        // Photos are looked at on black; the bar's glass and text follow.
        .environment(\.colorScheme, .dark)
        .onChange(of: position, initial: true) { _, position in
            // The next ones are asked for only once the last one here is reached.
            if position == model.photos.count - 1 { Task { await model.loadMorePhotos() } }
        }
        .accessibilityAction(.escape) { presenter.close() }
        .sensoryFeedback(.selection, trigger: position)
    }
}

// MARK: - GalleryPage

/// The strip's decoded image at once, the whole photo as soon as it is decoded.
private struct GalleryPage: View {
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

// MARK: - ZoomableImage

/// SwiftUI has no zooming scroll view; `UIScrollView` is the one Photos uses, with its own
/// pinch, bounce and panning, and it hands a swipe at the edge on to the gallery.
private struct ZoomableImage: UIViewRepresentable {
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

private final class ZoomingScrollView: UIScrollView, UIScrollViewDelegate {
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

// MARK: - DragDownRecognizer

/// A drag on a whole photo that goes more down than sideways: it holds the photo, and letting go
/// closes the gallery. The pager waits until this one has ruled itself out.
private final class DragDownRecognizer: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    init() {
        super.init(target: nil, action: nil)
        maximumNumberOfTouches = 1
        delegate = self
    }

    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        // Close up, a drag moves the photo.
        guard let photo = view as? UIScrollView, photo.zoomScale == photo.minimumZoomScale else { return false }
        let velocity = velocity(in: photo.window)
        return velocity.y > abs(velocity.x)
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        other is UIPanGestureRecognizer && other.view is UIScrollView && other.view !== view
    }
}
