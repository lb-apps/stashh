//
//  TipTranslations.swift
//  Stashh
//

import Foundation
import Observation
import Translation
import os

/// The tips of the whole library in the language the app is in, ready before a place is opened.
@MainActor
@Observable
final class TipTranslations {
    private(set) var readiness: TranslationReadiness = .unavailable
    private var texts: [String: String] = [:]

    /// A library's worth at once would hold back the first ones.
    private static let batch = 20

    private let language: String
    private let translator: any TipTranslating
    private let file: TranslatedTipsFile
    private var hasLoaded = false
    /// What the library last asked for, to go on once the language is there.
    private var wanted: [String] = []
    private var afterDownload: Task<Void, Never>?

    init(
        language: String = Bundle.main.preferredLocalizations.first ?? "en",
        translator: any TipTranslating = AppleTipTranslator(),
        directory: URL = .applicationSupportDirectory
    ) {
        self.language = language
        self.translator = translator
        file = TranslatedTipsFile(directory: directory)
    }

    /// `nil` until it is translated, and in English.
    func text(for tip: VenueRecommendation) -> String? { texts[tip.summary] }

    /// Translates the tips not translated yet, newest places first. Cancelled when the person leaves.
    func translate(_ places: [Place]) async {
        guard Locale.Language(identifier: language).languageCode != .english else { return }
        if !hasLoaded {
            texts = await file.load(language: language)
            hasLoaded = true
        }
        var seen: Set<String> = []
        wanted = places.flatMap(\.recommendations).map(\.summary).filter { seen.insert($0).inserted }
        await translateWanted()
    }

    /// What to ask the system for when it does not have the language.
    var request: TranslationSession.Configuration {
        .init(source: AppleTipTranslator.source, target: Locale.Language(identifier: language), preferredStrategy: .highFidelity)
    }

    /// The person has let the system fetch the language.
    func languageArrived() {
        afterDownload = Task { await translateWanted() }
    }

    /// For the next person on this device.
    func clear() async {
        afterDownload?.cancel()
        await afterDownload?.value
        texts = [:]
        wanted = []
        hasLoaded = false
        await file.clear()
    }

    private func translateWanted() async {
        let missing = wanted.filter { texts[$0] == nil }
        guard !missing.isEmpty else { return }
        let target = Locale.Language(identifier: language)
        readiness = await translator.readiness(into: target)
        guard readiness == .ready else { return }
        for start in stride(from: 0, to: missing.count, by: Self.batch) {
            do {
                let translated = try await translator.translate(Array(missing[start..<min(start + Self.batch, missing.count)]), into: target)
                guard !Task.isCancelled else { return }
                texts.merge(translated) { $1 }
            } catch {
                Log.library.error("Tips not translated: \(error.localizedDescription, privacy: .public)")
                break
            }
        }
        // Only what the library still has.
        let kept = Set(wanted)
        await file.save(.init(language: language, texts: texts.filter { kept.contains($0.key) }))
    }
}
