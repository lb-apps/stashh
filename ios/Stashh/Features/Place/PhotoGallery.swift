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
                            .accessibilityZoomAction { presenter.zoom($0.direction) }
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
