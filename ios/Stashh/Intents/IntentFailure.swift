//
//  IntentFailure.swift
//  Stashh
//

import AppIntents

/// Why Siri could not do it, in words it can say.
enum IntentFailure: Error, CustomLocalizedStringResourceConvertible {
    case signedOut
    case needsLocation
    case locationNotFound
    case nothingSaved
    case nothingNearby
    case notSaved

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .signedOut: .intentSignedOut
        case .needsLocation: .intentNeedsLocation
        case .locationNotFound: .intentLocationNotFound
        case .nothingSaved: .widgetEmpty
        case .nothingNearby: .nearbyNone
        case .notSaved: .intentNotSaved
        }
    }
}
