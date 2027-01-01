//
//  AnalyticsTests.swift
//  StashhTests
//

import Foundation
import SwiftUI
import Testing
@testable import Stashh

@MainActor
final class RecordingAnalytics: Analytics {
    enum Call: Equatable {
        case track(AnalyticsEvent)
        case identify(String)
        case profile(AnalyticsProfile)
        case reset
    }

    private(set) var calls: [Call] = []

    func track(_ event: AnalyticsEvent) { calls.append(.track(event)) }
    func identify(_ userId: String) { calls.append(.identify(userId)) }
    func setProfile(_ profile: AnalyticsProfile) { calls.append(.profile(profile)) }
    func reset() { calls.append(.reset) }
}

@Suite("Analytics catalog")
struct AnalyticsEventTests {
    @Test("Names and properties are the web's", arguments: [
        (AnalyticsEvent.instagramCTAClicked(surface: .invalidLink), "instagram_cta_clicked", ["surface": AnalyticsValue.text("invalid_link")]),
        (.mapLinkOpened, "map_link_opened", [:]),
        (.listViewed(entry: .home, placeCount: 4), "list_viewed", ["entry": .text("home"), "place_count": .count(4)]),
        (
            .categoryViewed(entry: .search, category: .other, placeCount: 1), "category_viewed",
            ["entry": .text("search"), "category": .text("default"), "place_count": .count(1)]
        ),
        (.nearbyMapOpened(placeCount: 2, hasLocation: true), "nearby_map_opened", ["place_count": .count(2), "has_location": .flag(true)]),
        (.placeViewed(entry: .mapPin), "place_viewed", ["entry": .text("map_pin")]),
        (.placeVisited(isVisited: false), "place_visited", ["is_visited": .flag(false)]),
        (.placeNoteSaved(hasNote: true), "place_note_saved", ["has_note": .flag(true)]),
        (.paywallViewed(.dm), "paywall_viewed", ["source": .text("dm")]),
        (.premiumPlanSelected(.yearly), "premium_plan_selected", ["period": .text("yearly"), "available": .flag(true)]),
        (
            .premiumPurchased(.monthly, price: 129.99, currency: "TRY"), "premium_purchased",
            ["period": .text("monthly"), "store": .text("app_store"), "price": .amount(129.99), "currency": .text("TRY")]
        ),
        (.sourcePostOpened, "source_post_opened", ["surface": .text("place")]),
        (
            .locationPermissionAnswered(isGranted: true, surface: .homePrompt), "location_permission_answered",
            ["is_granted": .flag(true), "surface": .text("home_prompt")]
        ),
    ])
    func catalog(_ event: AnalyticsEvent, _ name: String, _ properties: [String: AnalyticsValue]) {
        #expect(event.name == name)
        #expect(event.properties == properties)
    }
}

@MainActor
@Suite("Opening pages")
struct RouterTests {
    @Test("Opening something says what and from where, once")
    func opens() {
        let analytics = RecordingAnalytics()
        let router = Router(analytics: analytics)
        router.tab = .search
        router.open(PlaceList.fixture(id: "l", placeCount: 3), entry: .search)
        router.open(Place.fixture(id: "a"), entry: .list)
        #expect(router.searchPath == [.list("l")])
        #expect(router.openPlaceId == "a")
        #expect(analytics.calls == [.track(.listViewed(entry: .search, placeCount: 3)), .track(.placeViewed(entry: .list))])
    }

    @Test("A place opens halfway from every tab", arguments: [AppTab.discover, .map, .lists, .search])
    func opensHalfway(tab: AppTab) {
        let router = Router(analytics: RecordingAnalytics())
        router.tab = tab
        router.placeDetent = .large
        router.open(Place.fixture(id: "a"), entry: .home)
        #expect(router.placeDetent == .medium)
    }

    @Test("Every list shows on its tab, and a list opened there stays there")
    func lists() {
        let router = Router(analytics: RecordingAnalytics())
        router.listsPath = [.list("old")]
        router.showLists()
        #expect(router.tab == .lists)
        #expect(router.listsPath.isEmpty)
        router.open(PlaceList.fixture(id: "l", placeCount: 3), entry: .lists)
        #expect(router.listsPath == [.list("l")])
        #expect(router.discoverPath.isEmpty)
    }

    @Test("Going back from the map of what is near closes the place over it")
    func backFromNearbyMap() {
        let router = Router(analytics: RecordingAnalytics())
        #expect(router.mapInFront == nil)
        router.push(.nearby)
        #expect(router.mapInFront == .nearby)
        router.open(Place.fixture(id: "a"), entry: .nearby)
        router.discoverPath = []
        #expect(router.openPlaceId == nil)
        #expect(router.mapInFront == nil)
        router.tab = .map
        #expect(router.mapInFront == .library)
    }

    @Test("Another pin changes the place in the sheet that is up")
    func samePlaceSheet() {
        let router = Router(analytics: RecordingAnalytics())
        router.tab = .map
        router.open(Place.fixture(id: "a"), entry: .mapPin)
        let first = router.sheet?.id
        router.open(Place.fixture(id: "b"), entry: .mapPin)
        #expect(router.sheet?.id == first)
        #expect(router.openPlaceId == "b")
        #expect(router.placeDetent == .medium)
    }
}
