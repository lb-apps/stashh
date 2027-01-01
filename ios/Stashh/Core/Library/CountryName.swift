//
//  CountryName.swift
//  Stashh
//

import Foundation

/// Google's countries come in English; the app says them in the person's language.
enum CountryName {
    private static let codes: [String: String] = {
        let english = Locale(identifier: "en_US")
        return Dictionary(
            Locale.Region.isoRegions.compactMap { region in
                english.localizedString(forRegionCode: region.identifier).map { ($0.foldedForSearch, region.identifier) }
            },
            uniquingKeysWith: { first, _ in first }
        )
    }()

    /// The stored name itself where the system does not know it.
    static func localized(_ stored: String, in locale: Locale) -> String {
        codes[stored.foldedForSearch].flatMap(locale.localizedString(forRegionCode:)) ?? stored
    }
}
