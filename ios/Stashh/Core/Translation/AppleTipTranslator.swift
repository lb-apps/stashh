//
//  AppleTipTranslator.swift
//  Stashh
//

import Foundation
import Translation

/// The system's own translation: on the device, with Apple Intelligence where the iPhone has it.
struct AppleTipTranslator: TipTranslating {
    static let source = Locale.Language(identifier: "en")

    func readiness(into language: Locale.Language) async -> TranslationReadiness {
        switch await LanguageAvailability(preferredStrategy: .highFidelity).status(from: Self.source, to: language) {
        case .installed: .ready
        case .supported: .needsDownload
        case .unsupported: .unavailable
        @unknown default: .unavailable
        }
    }

    func translate(_ texts: [String], into language: Locale.Language) async throws -> [String: String] {
        let session = TranslationSession(installedSource: Self.source, target: language, preferredStrategy: .highFidelity)
        let answers = try await session.translations(from: texts.map { TranslationSession.Request(sourceText: $0) })
        return Dictionary(answers.map { ($0.sourceText, $0.targetText) }, uniquingKeysWith: { first, _ in first })
    }
}
