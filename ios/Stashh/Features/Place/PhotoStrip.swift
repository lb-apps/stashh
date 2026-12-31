//
//  PhotoStrip.swift
//  Stashh
//

import SwiftUI

/// A tap opens the gallery on that photo.
struct PhotoStrip: View {
    let place: Place
    let model: PlaceViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var gallery = GalleryPresenter()

    static let leadWidth: CGFloat = 280
    private static let height: CGFloat = 200
    private static let width: CGFloat = 180

    var body: some View {
        if !model.photos.isEmpty || model.pendingPhotos > 0 {
            ScrollView(.horizontal) {
                LazyHStack(spacing: Spacing.md) {
                    ForEach(Array(model.photos.enumerated()), id: \.element) { position, url in
                        Button { gallery.present(model, at: url) } label: {
                            GallerySource(url: url, radius: Radius.cta, presenter: gallery) {
                                // One picture: the zoom fades it, and the gradient under it would show through.
                                PlacePhoto(url: url, category: place.categoryGroup, drawnSize: Self.leadWidth)
                                    .drawingGroup()
                            }
                            .frame(width: position == 0 ? Self.leadWidth : Self.width, height: Self.height)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.pressable)
                        // The photo itself is hidden as decoration, and a button hides with its label.
                        .accessibilityElement()
                        .accessibilityAddTraits([.isButton, .isImage])
                        .accessibilityLabel(Text(.placePhotoNumber(position + 1, model.photoCount)))
                        .accessibilityAction { gallery.present(model, at: url) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.95)
                        }
                    }
                    if model.pendingPhotos > 0 {
                        // Coming into view is what asks for the next ones.
                        ForEach(0..<model.pendingPhotos, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: Radius.cta)
                                .fill(AppColor.fill)
                                .frame(width: Self.width, height: Self.height)
                        }
                        .onAppear { Task { await model.loadMorePhotos() } }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $gallery.leading, anchor: .leading)
            .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
            .scrollIndicators(.hidden)
            .frame(height: Self.height)
            .animation(Motion.fade, value: model.photos)
        }
    }
}
