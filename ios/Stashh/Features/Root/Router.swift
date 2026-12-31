//
//  Router.swift
//  Stashh
//

import Observation
import SwiftUI

// MARK: - Destinations

enum AppTab: Hashable {
    case discover, map, search
}

/// Pages that push onto a tab's stack: drill-downs into the library.
enum Route: Hashable {
    case library
    case recent
    case areas
    case list(String)
    case category(PlaceCategory)
    case area(String)
}

/// Tasks and things, presented over whatever is on screen.
enum SheetRoute: Identifiable, Hashable {
    case place(String)
    case newList
    case editList(String)
    case profile
    case premium(AnalyticsEvent.PaywallSource)

    /// One for all places: tapping another pin changes the place in the sheet that is up.
    var id: String {
        switch self {
        case .place: "place"
        case .newList: "newList"
        case .editList(let id): "editList.\(id)"
        case .profile: "profile"
        case .premium: "premium"
        }
    }
}

/// What another screen asks the map to show.
struct MapRequest: Equatable {
    enum Frame: Equatable {
        /// Around the person.
        case nearby
        /// All of these.
        case points([Coordinate])
    }

    let frame: Frame
    var filters = PlaceFilters()
    /// Places to go through one by one, as cards along the bottom of the map.
    var cards: [String] = []
}

// MARK: - Router

/// Where the person is: the tab, each tab's stack, and the sheet over them.
@MainActor
@Observable
final class Router {
    var tab: AppTab = .discover
    var discoverPath: [Route] = []
    var searchPath: [Route] = []
    var sheet: SheetRoute?
    /// Taken by the map once it is on screen.
    var mapRequest: MapRequest?

    /// How far up the place's sheet is. Every place opens halfway: a first look, and the page behind stays in sight.
    var placeDetent = PresentationDetent.medium

    /// The place whose sheet is up, for the pin that stands for it.
    var openPlaceId: String? {
        if case .place(let id) = sheet { id } else { nil }
    }

    private let analytics: any Analytics

    init(analytics: any Analytics) {
        self.analytics = analytics
    }

    func open(_ place: Place, entry: AnalyticsEvent.PlaceEntry) {
        prepare(entry: entry)
        sheet = .place(place.id)
    }

    /// For a place that opens over a sheet, which presents it itself.
    func prepare(entry: AnalyticsEvent.PlaceEntry) {
        analytics.track(.placeViewed(entry: entry))
        placeDetent = .medium
    }

    func open(_ list: PlaceList, entry: AnalyticsEvent.ListEntry) {
        analytics.track(.listViewed(entry: entry, placeCount: list.placeCount))
        push(.list(list.id))
    }

    func open(_ category: CategoryCount, entry: AnalyticsEvent.CategoryEntry) {
        analytics.track(.categoryViewed(entry: entry, category: category.category, placeCount: category.count))
        push(.category(category.category))
    }

    func open(_ area: Area, entry: AnalyticsEvent.AreaEntry) {
        analytics.track(.areaViewed(entry: entry, placeCount: area.count))
        push(.area(area.name))
    }

    /// Pushes onto the stack in front. The map has none: its pages open in Discover.
    func push(_ route: Route) {
        switch tab {
        case .search:
            searchPath.append(route)
        case .discover, .map:
            tab = .discover
            discoverPath.append(route)
        }
    }

    func showOnMap(_ request: MapRequest) {
        mapRequest = request
        tab = .map
    }

    /// Back to a first launch, for the next person who signs in.
    func reset() {
        tab = .discover
        discoverPath = []
        searchPath = []
        sheet = nil
        mapRequest = nil
    }
}
