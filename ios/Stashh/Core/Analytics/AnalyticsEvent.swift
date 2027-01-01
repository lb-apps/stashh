//
//  AnalyticsEvent.swift
//  Stashh
//
//  Every product event the app sends to Mixpanel, with the names and properties of the web's
//  catalog (`web/lib/analytics/events.ts`), so one report covers both. Rules:
//  docs/analytics-plan.md. No personal data in properties: no usernames, note text or links.
//

import Foundation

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
    /// `system` is the app's own: Spotlight, Siri and Shortcuts.
    enum ListEntry: String, Sendable { case home, lists, search, system }
    enum AreaEntry: String, Sendable { case home, areas, search }
    /// `library` is the app's own: the web's library has no categories.
    enum CategoryEntry: String, Sendable { case home, search }
    /// `widget` and `system` (Spotlight, Siri and Shortcuts) are the app's own.
    enum PlaceEntry: String, Sendable { case mapPin = "map_pin", home, list, search, area, nearby, recent, category, scan, widget, system }
    /// `map` is the app's own.
    enum LocationSurface: String, Sendable { case profile, homePrompt = "home_prompt", map }
}
