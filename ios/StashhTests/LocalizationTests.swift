//
//  LocalizationTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("Languages")
struct LocalizationTests {
    private static let languages = ["ar", "en", "es", "fr", "hi", "tr", "zh-Hans"]

    /// Every text of a language as it is built into the app, plural forms one by one.
    private func texts(_ language: String) throws -> [String: [String]] {
        var texts: [String: [String]] = [:]
        for kind in ["strings", "stringsdict"] {
            guard let url = Bundle.main.url(forResource: "Localizable", withExtension: kind, subdirectory: nil, localization: language) else { continue }
            let table = try #require(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
            for (key, value) in table { texts[key] = forms(of: value) }
        }
        return texts
    }

    private func forms(of value: Any) -> [String] {
        if let text = value as? String { return [text] }
        guard let entry = value as? [String: Any] else { return [] }
        let plurals = entry.values.compactMap { $0 as? [String: Any] }
        return plurals.flatMap { plural in plural.filter { !$0.key.hasPrefix("NSStringFormat") }.values.compactMap { $0 as? String } }
    }

    /// What a text takes, whatever order it names it in.
    private func arguments(of text: String) -> [String] {
        text.matches(of: /%(?:(\d)\$)?(@|lld)/).enumerated().map { "\($1.output.1.map(String.init) ?? String($0 + 1))\($1.output.2)" }.sorted()
    }

    @Test("The app is in these languages")
    func isInTheseLanguages() {
        #expect(Bundle.main.localizations.filter { $0 != "Base" }.sorted() == Self.languages)
    }

    @Test("Every language says everything, with the same values in it", arguments: languages)
    func isComplete(language: String) throws {
        let english = try texts("en")
        let translated = try texts(language)
        #expect(english.count > 200)
        #expect(Set(translated.keys) == Set(english.keys))
        for (key, forms) in translated {
            let expected = arguments(of: try #require(english[key]?.max { arguments(of: $0).count < arguments(of: $1).count }))
            #expect(!forms.isEmpty && forms.allSatisfy { !$0.isEmpty }, "\(key)")
            // A plural form may spell its number out: "one place".
            if forms.count == 1 { #expect(arguments(of: forms[0]) == expected, "\(key)") }
            for form in forms { #expect(Set(arguments(of: form)).isSubset(of: expected), "\(key)") }
        }
    }
}
