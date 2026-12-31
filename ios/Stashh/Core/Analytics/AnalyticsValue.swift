//
//  AnalyticsValue.swift
//  Stashh
//

import Foundation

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
