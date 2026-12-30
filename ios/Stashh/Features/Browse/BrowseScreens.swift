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
        PlacesPage(places: library.places, surface: "recent", entry: .recent)
            .refreshable { await library.refresh(isAsked: true) }
            .navigationTitle(Text(.homeSavedSpots))
            .toolbarTitleDisplayMode(.large)
    }
}

// MARK: - CategoryScreen

struct CategoryScreen: View {
    let category: PlaceCategory
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let places = library.index.places(in: category)
        PlacesPage(places: places, surface: "category.\(category.rawValue)", entry: .category, known: .category)
            .navigationTitle(Text(category.label))
            .toolbarTitleDisplayMode(.large)
            .toolbar {
                ShowOnMapButton(places: places, filters: PlaceFilters(category: category))
            }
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
        PlacesPage(places: places, surface: "list.\(listId)", entry: .list, emptyMessage: .listEmpty) {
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
        PlacesPage(places: places, surface: "area.\(name)", entry: .area, known: .area) {
            AreaMap(places: places)
                .frame(height: Self.mapHeight)
                // Pulled down, the map stretches instead of leaving a gap.
                .visualEffect { content, proxy in
                    let pull = max(0, proxy.frame(in: .scrollView).minY)
                    return content.scaleEffect(1 + pull / proxy.size.height, anchor: .bottom)
                }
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
        if let region = MapViewModel.region(around: places.compactMap(\.location)) {
            Map(initialPosition: .region(region), interactionModes: []) {
                ForEach(places.filter { $0.location != nil }) { place in
                    if let location = place.location {
                        Annotation(place.name, coordinate: location.clLocation, anchor: .center) {
                            Button { router.open(place, entry: .area, from: nil) } label: {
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

// MARK: - ShowOnMapButton

/// Takes the page's places to the map tab.
private struct ShowOnMapButton: ToolbarContent {
    let places: [Place]
    let filters: PlaceFilters
    @Environment(Router.self) private var router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(.homeShowOnMap, systemImage: "map") {
                router.showOnMap(MapRequest(frame: .points(places.compactMap(\.location)), filters: filters))
            }
            .disabled(places.allSatisfy { $0.location == nil })
        }
    }
}
