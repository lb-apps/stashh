//
//  Router.swift
//  Stashh
//

import Observation
import SwiftUI

/// Where the person is: the tab, each tab's stack, and the sheet over them.
@MainActor
@Observable
final class Router {
    var tab: AppTab = .discover
    var discoverPath: [Route] = [] {
        // Back from the map takes the card that lies over it along.
        didSet { if oldValue.last == .nearby, discoverPath.last != .nearby { closePlace() } }
    }
    var listsPath: [Route] = []
    var searchPath: [Route] = []
    var sheet: SheetRoute? {
        didSet { if openPlaceId == nil { isPlaceUp = false } }
    }
    /// The place's sheet has started to come up. Building it takes a moment after `sheet` is set.
    private(set) var isPlaceUp = false
    /// Taken by the map once it is on screen.
    var mapRequest: MapRequest?

    /// How far up the place's sheet is. Every place opens halfway: a first look, and the page behind stays in sight.
    var placeDetent = PresentationDetent.medium

    /// The place whose sheet is up, for the pin that stands for it.
    var openPlaceId: String? {
        if case .place(let id) = sheet { id } else { nil }
    }

    /// The map the person is looking at: a place opens over it without covering it for touches.
    var mapInFront: MapPage? {
        if tab == .map { return .library }
        return tab == .discover && discoverPath.last == .nearby ? .nearby : nil
    }

    private let analytics: any Analytics

    init(analytics: any Analytics) {
        self.analytics = analytics
    }

    func open(_ place: Place, entry: AnalyticsEvent.PlaceEntry) {
        prepare(entry: entry)
        sheet = .place(place.id)
    }

    func placeAppeared() {
        isPlaceUp = openPlaceId != nil
    }

    func closePlace() {
        if openPlaceId != nil { sheet = nil }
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
        case .lists:
            listsPath.append(route)
        case .search:
            searchPath.append(route)
        case .discover, .map:
            tab = .discover
            discoverPath.append(route)
        }
    }

    /// Every list, whatever page of that tab was open before.
    func showLists() {
        listsPath = []
        tab = .lists
    }

    func showOnMap(_ request: MapRequest) {
        mapRequest = request
        tab = .map
    }

    /// Back to a first launch, for the next person who signs in.
    func reset() {
        tab = .discover
        discoverPath = []
        listsPath = []
        searchPath = []
        sheet = nil
        mapRequest = nil
    }
}
