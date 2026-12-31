//
//  BrowseScreens.swift
//  Stashh
//
//  The pages home and search push: newest saves, a category, a list, a neighbourhood.
//

import MapKit
import SwiftUI

// MARK: - RecentScreen

struct RecentScreen: View {
    @Environment(LibraryStore.self) private var library

    var body: some View {
        PlacesPage(places: library.places, entry: .recent)
            .refreshable { await library.refresh(isAsked: true) }
            .navigationTitle(Text(.homeSavedSpots))
            .toolbarTitleDisplayMode(.large)
    }
}

// MARK: - CategoryScreen

/// A category: a banner in its colour, running under the bar, and its places below.
struct CategoryScreen: View {
    let category: PlaceCategory
    @Environment(LibraryStore.self) private var library
    @State private var isBannerGone = false
    @State private var scroll = BannerScroll()

    var body: some View {
        let places = library.index.places(in: category)
        PlacesPage(places: places, entry: .category, known: .category) {
            // The banner's place in the page; it is drawn over the page, below.
            Color.clear
                .frame(height: CategoryBanner.height)
                .onScrollVisibilityChange(threshold: 0.35) { isBannerGone = !$0 }
                .accessibilityElement()
                .accessibilityLabel(Text(category.label))
                .accessibilityAddTraits(.isHeader)
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { scroll.offset = $1 }
        // Over the bar's veil, not under it: the system turns the status bar light only while it draws the
        // veil (iOS 27), so the veil stays and the banner covers it.
        .overlay(alignment: .top) { ScrollingBanner(category: category, scroll: scroll) }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            // The banner's name moves up into the bar once the banner is scrolled away.
            ToolbarItem(placement: .principal) {
                Text(category.label)
                    .textStyle(.label)
                    .foregroundStyle(AppColor.textPrimary)
                    .opacity(isBannerGone ? 1 : 0)
                    .accessibilityHidden(!isBannerGone)
            }
            ShowOnMapButton(places: places, filters: PlaceFilters(category: category), tint: isBannerGone ? AppColor.accent : AppColor.textOnAccent)
        }
        .toolbarColorScheme(isBannerGone ? .light : .dark, for: .navigationBar)
        .animation(Motion.fade, value: isBannerGone)
    }
}

/// How far the page is scrolled. Apart from the page, so that only the banner follows every step.
@MainActor
@Observable
private final class BannerScroll {
    var offset: CGFloat = 0
}

/// The banner drawn over the page, moving with it as if it were in it. Pulled down, it stretches.
private struct ScrollingBanner: View {
    let category: PlaceCategory
    let scroll: BannerScroll

    var body: some View {
        if scroll.offset < CategoryBanner.height {
            CategoryBanner(category: category, stretch: max(0, -scroll.offset))
                .offset(y: -max(0, scroll.offset))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// The category as a poster: its colour, its symbol large and cropped behind, its sticker and its name.
private struct CategoryBanner: View {
    let category: PlaceCategory
    let stretch: CGFloat

    @Environment(\.dynamicTypeSize) private var typeSize

    static let height: CGFloat = 268
    private static let backdropSize: CGFloat = 260
    private static let stickerWidth: CGFloat = 104

    var body: some View {
        AppGradient.banner(category)
            .frame(height: Self.height + stretch)
            .overlay(alignment: .topTrailing) {
                CategoryGlyph(category: category, size: Self.backdropSize)
                    .opacity(0.14)
                    .rotationEffect(.degrees(-14))
                    .offset(forward: Self.backdropSize * 0.24, y: -Spacing.lg)
            }
            .overlay(alignment: .bottomTrailing) {
                if !typeSize.isAccessibilitySize {
                    CategorySticker(category: category, width: Self.stickerWidth)
                        .padding(Spacing.section)
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text(category.label)
                    .textStyle(.display1)
                    .foregroundStyle(AppColor.textOnAccent)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                    .padding(.horizontal, Spacing.gutter)
                    .padding(.bottom, Spacing.section)
                    .padding(.trailing, typeSize.isAccessibilitySize ? 0 : Self.stickerWidth + Spacing.section)
            }
            .clipped()
    }
}

// MARK: - ListScreen

struct ListScreen: View {
    let listId: String
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let list = library.list(listId)
        let places = library.index.places(inList: listId)
        PlacesPage(places: places, entry: .list, emptyMessage: .listEmpty) {
            if let description = list?.description, !description.isEmpty {
                Text(description)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .padding(.horizontal, Spacing.gutter)
            }
        }
        .navigationTitle(Text(list?.title ?? ""))
        .toolbarTitleDisplayMode(.large)
        .toolbar {
            ShowOnMapButton(places: places, filters: PlaceFilters(listId: listId))
            ToolbarItem(placement: .topBarTrailing) {
                Button(.listEdit, systemImage: "pencil") { router.sheet = .editList(listId) }
            }
        }
    }
}

// MARK: - AreaScreen

/// A neighbourhood: its map on top, running under the bar, and its places below.
struct AreaScreen: View {
    let name: String
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    private static let mapHeight: CGFloat = 340

    var body: some View {
        let places = library.index.places(inDistrict: name).nearestFirst(to: location.coordinate)
        PlacesPage(places: places, entry: .area, known: .area) {
            AreaMap(places: places)
                .frame(height: Self.mapHeight)
                .stretchesWhenPulled()
            Text(name)
                .textStyle(.display2)
                .foregroundStyle(AppColor.textPrimary)
                .padding(.horizontal, Spacing.gutter)
                .accessibilityAddTraits(.isHeader)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ShowOnMapButton(places: places, filters: PlaceFilters())
        }
    }
}

/// The area's pins on a still map: it scrolls with the page, and a pin opens its place.
private struct AreaMap: View {
    let places: [Place]
    @Environment(Router.self) private var router

    /// The status bar and the glass buttons over the map: pins are framed below them.
    private static let barHeight: CGFloat = 96

    var body: some View {
        if let region = MKCoordinateRegion(around: places.compactMap(\.location)) {
            Map(initialPosition: .region(region), interactionModes: []) {
                ForEach(places.filter { $0.location != nil }) { place in
                    if let location = place.location {
                        Annotation(place.name, coordinate: location.clLocation, anchor: .center) {
                            Button { router.open(place, entry: .area) } label: {
                                MapPinView(
                                    category: place.categoryGroup,
                                    name: place.name,
                                    isSelected: router.openPlaceId == place.id,
                                    scale: 0.75
                                )
                                .animation(Motion.pop, value: router.openPlaceId)
                            }
                            .buttonStyle(.pressableTight)
                            .accessibilityLabel(Text(place.name))
                        }
                        .annotationTitles(.hidden)
                    }
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .safeAreaPadding(.top, Self.barHeight)
        }
    }
}

// MARK: - AreasScreen

struct AreasScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(spacing: Spacing.rowGap), GridItem()], spacing: Spacing.rowGap) {
                ForEach(library.index.neighbourhoods) { area in
                    AreaTile(area: area) { router.open(area, entry: .areas) }
                }
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.vertical, Spacing.lg)
        }
        .navigationTitle(Text(.homeNeighbourhoods))
        .toolbarTitleDisplayMode(.large)
        .pageBackground()
    }
}

private extension View {
    /// Pulled down, the header of a page stretches instead of leaving a gap above it.
    func stretchesWhenPulled() -> some View {
        visualEffect { content, proxy in
            let pull = max(0, proxy.frame(in: .scrollView).minY)
            return content.scaleEffect(1 + pull / proxy.size.height, anchor: .bottom)
        }
    }
}

// MARK: - ShowOnMapButton

/// Takes the page's places to the map tab.
private struct ShowOnMapButton: ToolbarContent {
    let places: [Place]
    let filters: PlaceFilters
    var tint = AppColor.accent
    @Environment(Router.self) private var router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(.homeShowOnMap, systemImage: "map") {
                router.showOnMap(MapRequest(frame: .points(places.compactMap(\.location)), filters: filters))
            }
            .disabled(places.allSatisfy { $0.location == nil })
            .tint(tint)
        }
    }
}
