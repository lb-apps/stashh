//
//  PlaceTiles.swift
//  Stashh
//
//  A place as something to tap: a square tile in a grid, a wide card on a rail, a row in a list.
//

import SwiftUI

// MARK: - PlaceTile

/// Two to a row: a square photo with the category sticker and the open sign, and the caption under it.
struct PlaceTile: View {
    let place: Place
    /// Names this spot for the zoom into the place.
    let zoomId: String
    var known: PlaceMeta.Known?
    let action: () -> Void

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: 220)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(.rounded(Radius.cta))
                    .background {
                        RoundedRectangle(cornerRadius: Radius.cta).fill(AppColor.surfaceCard).elevation(.thumb)
                    }
                    .overlay(alignment: .bottomLeading) {
                        CategorySticker(category: place.categoryGroup)
                            .padding(Spacing.md)
                    }
                    .overlay(alignment: .topLeading) {
                        OpenChip(place: place).padding(Spacing.md)
                    }
                    .zoomSource(zoomId, radius: Radius.cta)
                PlaceCaption(
                    name: place.name,
                    meta: PlaceMeta(place, origin: location.coordinate, locale: locale, known: known)
                )
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - PlaceCard

/// On a rail: one and a half to a screen, a 4:3 photo with the sticker straddling its bottom edge.
struct PlaceCard: View {
    let place: Place
    let zoomId: String
    let action: () -> Void

    static let width: CGFloat = 214
    private static let photoHeight: CGFloat = 160

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: Self.width)
                    .frame(width: Self.width, height: Self.photoHeight)
                    .overlay(alignment: .topLeading) {
                        OpenChip(place: place).padding(Spacing.md)
                    }
                PlaceCaption(
                    name: place.name,
                    meta: PlaceMeta(place, origin: location.coordinate, locale: locale)
                )
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.xxl)
                .padding(.bottom, Spacing.xl)
            }
            .overlay(alignment: .topLeading) {
                CategorySticker(category: place.categoryGroup, width: 36)
                    .offset(x: Spacing.lg, y: Self.photoHeight - 19)
            }
            .frame(width: Self.width)
            .background(AppColor.surfaceCard)
            .clipShape(.rounded(Radius.card))
            .background {
                RoundedRectangle(cornerRadius: Radius.card).fill(AppColor.surfaceCard).elevation(.card)
            }
            .zoomSource(zoomId, radius: Radius.card)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - PlaceGrid

/// Places two to a row (one at accessibility text sizes), each opening its place.
struct PlaceGrid: View {
    let places: [Place]
    /// Where this grid is, so the same place on another rail keeps its own zoom.
    let surface: String
    let entry: AnalyticsEvent.PlaceEntry
    var known: PlaceMeta.Known?

    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Spacing.xl, alignment: .top),
            count: typeSize.isAccessibilitySize ? 1 : 2
        )
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.section) {
            ForEach(places) { place in
                let zoomId = "\(surface).\(place.id)"
                PlaceTile(place: place, zoomId: zoomId, known: known) {
                    router.open(place, entry: entry, from: zoomId)
                }
            }
        }
    }
}

// MARK: - PlaceRail

/// Cards that snap to the edge and ease back as they leave it.
struct PlaceRail: View {
    let places: [Place]
    let surface: String
    let entry: AnalyticsEvent.PlaceEntry

    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.rowGap) {
                ForEach(places) { place in
                    let zoomId = "\(surface).\(place.id)"
                    PlaceCard(place: place, zoomId: zoomId) { router.open(place, entry: entry, from: zoomId) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
                        }
                        .transition(reduceMotion ? .opacity : .scale(scale: Motion.enterScale).combined(with: .opacity))
                }
            }
            .scrollTargetLayout()
            // Room for the cards' shadows, which the rail would clip.
            .padding(.vertical, Spacing.xl)
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.xl)
    }
}
