//
//  TranslationReadiness.swift
//  Stashh
//

enum TranslationReadiness: Equatable, Sendable {
    case ready
    /// The person has to let the system fetch the language first.
    case needsDownload
    /// Not between these languages, or not on this device.
    case unavailable
}
