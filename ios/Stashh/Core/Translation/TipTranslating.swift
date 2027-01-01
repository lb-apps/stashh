//
//  TipTranslating.swift
//  Stashh
//

import Foundation

/// Turns tips, which Stashh writes in English, into the person's language.
protocol TipTranslating: Sendable {
    func readiness(into language: Locale.Language) async -> TranslationReadiness
    /// The translation of each text, by the text. Only when `ready`.
    func translate(_ texts: [String], into language: Locale.Language) async throws -> [String: String]
}
