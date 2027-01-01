//
//  TipTranslationsTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@MainActor
@Suite("Tips in the person's language")
struct TipTranslationsTests {
    private let translator = FakeTranslator()
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let places = [
        Place.fixture(id: "a", tips: [.init(summary: "Try the soup", kind: .dish), .init(summary: "Go early", kind: .timing)]),
        Place.fixture(id: "b", tips: [.init(summary: "Try the soup", kind: .dish)]),
    ]
    private var soup: VenueRecommendation { places[0].recommendations[0] }

    private func store(_ language: String) -> TipTranslations {
        TipTranslations(language: language, translator: translator, directory: folder)
    }

    @Test("Each tip is translated once, and is there the next time the app opens")
    func translatesOnce() async {
        let first = store("tr")
        await first.translate(places)
        #expect(first.text(for: soup) == "tr: Try the soup")
        #expect(await translator.asked == [["Try the soup", "Go early"]])

        let next = store("tr")
        await next.translate(places)
        #expect(next.text(for: soup) == "tr: Try the soup")
        #expect(await translator.asked.count == 1)
    }

    @Test("In English there is nothing to translate")
    func english() async {
        let store = store("en")
        await store.translate(places)
        #expect(store.text(for: soup) == nil && store.readiness == .unavailable)
        #expect(await translator.asked.isEmpty)
    }

    @Test("Without the language it waits, and goes on once the language is there")
    func download() async throws {
        await translator.set(.needsDownload)
        let store = store("fr")
        await store.translate(places)
        #expect(store.readiness == .needsDownload && store.text(for: soup) == nil)

        await translator.set(.ready)
        store.languageArrived()
        for _ in 0..<100 where store.text(for: soup) == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(store.text(for: soup) == "fr: Try the soup")
    }

    @Test("Another language starts afresh, and leaving forgets everything")
    func forgets() async {
        await store("tr").translate(places)
        let french = store("fr")
        await french.translate(places)
        #expect(french.text(for: soup) == "fr: Try the soup")

        await french.clear()
        #expect(french.text(for: soup) == nil)
        await store("fr").translate(places)
        #expect(await translator.asked.count == 3)
    }
}

private actor FakeTranslator: TipTranslating {
    private(set) var asked: [[String]] = []
    private var state = TranslationReadiness.ready

    func set(_ state: TranslationReadiness) { self.state = state }

    func readiness(into language: Locale.Language) -> TranslationReadiness { state }

    func translate(_ texts: [String], into language: Locale.Language) -> [String: String] {
        asked.append(texts)
        let code = language.languageCode?.identifier ?? ""
        return Dictionary(uniqueKeysWithValues: texts.map { ($0, "\(code): \($0)") })
    }
}
