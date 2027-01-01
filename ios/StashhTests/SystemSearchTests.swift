//
//  SystemSearchTests.swift
//  StashhTests
//

import CoreSpotlight
import Foundation
import Testing
@testable import Stashh

@Suite("Spotlight and Siri")
struct SystemSearchTests {
    @Test("Only what is new or shown differently is sent, and what is gone is taken out")
    func changes() {
        let changes = SpotlightChanges(indexed: ["a": "1", "b": "1", "c": "1"], current: ["a": "1", "b": "2", "d": "1"])
        #expect(changes.changed == ["b", "d"])
        #expect(changes.gone == ["c"])
    }

    @Test("Spotlight learns a place's name, kind and whereabouts, and never the person's note or a tip")
    func placeAttributes() {
        let place = Place.fixture(
            id: "a", name: "Köşe Kahve", district: "Kadıköy", city: "İstanbul", location: Coordinate(latitude: 41, longitude: 29),
            category: .coffee, notes: "secret note", tips: [.init(summary: "secret tip", kind: .drink)]
        )
        let attributes = PlaceEntity(place).attributeSet
        #expect(attributes.displayName == "Köşe Kahve")
        #expect(attributes.keywords?.contains("Kadıköy") == true)
        #expect(attributes.latitude == 41 && attributes.supportsNavigation == true)
        #expect(!attributes.debugDescription.contains("secret") && !attributes.description.contains("secret"))
    }

    /// Siri drops a phrase that does not name the app, and one that lost its place or list.
    @Test("Every language has every phrase, with the app's name and the same values in it", arguments: ["ar", "en", "es", "fr", "hi", "tr", "zh-Hans"])
    func phrases(language: String) throws {
        let url = try #require(Bundle.main.url(forResource: "AppShortcuts", withExtension: "strings", subdirectory: nil, localization: language))
        let phrases = try #require(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: String])
        // One of the three in three wordings, the others in two.
        #expect(phrases.count == 7)
        for (key, phrase) in phrases {
            #expect(phrase.contains("${applicationName}"), "\(phrase)")
            #expect(phrase.contains("${target}") == key.contains("${target}"), "\(phrase)")
        }
    }
}
