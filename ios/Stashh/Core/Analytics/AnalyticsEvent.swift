//
//  AnalyticsEvent.swift
//  Stashh
//
//  Every product event the app sends to Mixpanel, with the names and properties of the web's
//  catalog (`web/lib/analytics/events.ts`), so one report covers both. Rules:
//  docs/analytics-plan.md. No personal data in properties: no usernames, note text or links.
//

import Foundation

// MARK: - AnalyticsEvent

enum AnalyticsEvent: Equatable, Sendable {
    /// The welcome screen's Instagram button.
    case instagramCTAClicked(surface: CTASurface)
    /// A DM link signed the person in, or could not.
    case mapLinkOpened
    case mapLinkFailed

    case listCreated(entry: ListCreationEntry)
    case listViewed(entry: ListEntry, placeCount: Int)
    case placeAddedToList

    case areaViewed(entry: AreaEntry, placeCount: Int)
    case categoryViewed(entry: CategoryEntry, category: PlaceCategory, placeCount: Int)
    /// Home's Near you opened on the map.
    case nearbyMapOpened(placeCount: Int, hasLocation: Bool)

    case placeViewed(entry: PlaceEntry)
    case placeVisited(isVisited: Bool)
    case placeNoteSaved(hasNote: Bool)
    case placeRemoved
    case directionsOpened
    case sourcePostOpened

    case locationPermissionAnswered(isGranted: Bool, surface: LocationSurface)
    case userSignedOut

    /// The Premium sheet opened for someone on Free.
    case paywallViewed(PaywallSource)
    case premiumPeriodChanged(PremiumPeriod)
    /// The paywall's button, on its way to the store's own sheet.
    case premiumPlanSelected(PremiumPeriod)
    case premiumCheckoutClosed(PremiumPeriod)
    case premiumCheckoutFailed(PremiumPeriod)
    case premiumPurchased(PremiumPeriod, price: Decimal, currency: String)
    case subscriptionManageOpened

    // MARK: Where from

    enum PaywallSource: String, Sendable { case dm, profile }

    enum CTASurface: String, Sendable { case signedOut = "signed_out", invalidLink = "invalid_link" }
    enum ListCreationEntry: String, Sendable { case place, empty }
    /// `search` is the app's own: the web counts such a list as opened from home.
    enum ListEntry: String, Sendable { case home, library, search }
    enum AreaEntry: String, Sendable { case home, areas, search, library }
    /// `library` is the app's own: the web's library has no categories.
    enum CategoryEntry: String, Sendable { case home, search, library }
    /// `widget` is the app's own.
    enum PlaceEntry: String, Sendable { case mapPin = "map_pin", home, list, search, area, nearby, recent, category, scan, widget }
    /// `map` is the app's own.
    enum LocationSurface: String, Sendable { case profile, homePrompt = "home_prompt", map }
}

// MARK: - What is sent

/// A property's value, in the types the catalog uses.
enum AnalyticsValue: Equatable, Sendable {
    case text(String)
    case count(Int)
    case flag(Bool)
    /// Money, in units of its currency.
    case amount(Decimal)
}

extension AnalyticsEvent {
    var name: String {
        switch self {
        case .instagramCTAClicked: "instagram_cta_clicked"
        case .mapLinkOpened: "map_link_opened"
        case .mapLinkFailed: "map_link_failed"
        case .listCreated: "list_created"
        case .listViewed: "list_viewed"
        case .placeAddedToList: "place_added_to_list"
        case .areaViewed: "area_viewed"
        case .categoryViewed: "category_viewed"
        case .nearbyMapOpened: "nearby_map_opened"
        case .placeViewed: "place_viewed"
        case .placeVisited: "place_visited"
        case .placeNoteSaved: "place_note_saved"
        case .placeRemoved: "place_removed"
        case .directionsOpened: "directions_opened"
        case .sourcePostOpened: "source_post_opened"
        case .locationPermissionAnswered: "location_permission_answered"
        case .userSignedOut: "user_signed_out"
        case .paywallViewed: "paywall_viewed"
        case .premiumPeriodChanged: "premium_period_changed"
        case .premiumPlanSelected: "premium_plan_selected"
        case .premiumCheckoutClosed: "premium_checkout_closed"
        case .premiumCheckoutFailed: "premium_checkout_failed"
        case .premiumPurchased: "premium_purchased"
        case .subscriptionManageOpened: "subscription_manage_opened"
        }
    }

    var properties: [String: AnalyticsValue] {
        switch self {
        case .instagramCTAClicked(let surface):
            ["surface": .text(surface.rawValue)]
        case .listCreated(let entry):
            ["entry": .text(entry.rawValue)]
        case .listViewed(let entry, let count):
            ["entry": .text(entry.rawValue), "place_count": .count(count)]
        case .areaViewed(let entry, let count):
            ["entry": .text(entry.rawValue), "place_count": .count(count)]
        case .categoryViewed(let entry, let category, let count):
            ["entry": .text(entry.rawValue), "category": .text(category.rawValue), "place_count": .count(count)]
        case .nearbyMapOpened(let count, let hasLocation):
            ["place_count": .count(count), "has_location": .flag(hasLocation)]
        case .placeViewed(let entry):
            ["entry": .text(entry.rawValue)]
        case .placeVisited(let isVisited):
            ["is_visited": .flag(isVisited)]
        case .placeNoteSaved(let hasNote):
            ["has_note": .flag(hasNote)]
        case .sourcePostOpened:
            ["surface": .text("place")]
        case .locationPermissionAnswered(let isGranted, let surface):
            ["is_granted": .flag(isGranted), "surface": .text(surface.rawValue)]
        case .paywallViewed(let source):
            ["source": .text(source.rawValue)]
        case .premiumPlanSelected(let period):
            // The app only draws the button when there is something to sell.
            ["period": .text(period.rawValue), "available": .flag(true)]
        case .premiumPeriodChanged(let period), .premiumCheckoutClosed(let period), .premiumCheckoutFailed(let period):
            ["period": .text(period.rawValue)]
        case .premiumPurchased(let period, let price, let currency):
            [
                "period": .text(period.rawValue), "store": .text("app_store"),
                "price": .amount(price), "currency": .text(currency),
            ]
        case .mapLinkOpened, .mapLinkFailed, .placeAddedToList, .placeRemoved, .directionsOpened, .userSignedOut,
             .subscriptionManageOpened:
            [:]
        }
    }
}
