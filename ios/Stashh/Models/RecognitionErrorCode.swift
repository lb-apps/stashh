//
//  RecognitionErrorCode.swift
//  Stashh
//

import Foundation

/// Why an analysis failed, in terms a person can act on.
enum RecognitionErrorCode: String, Codable, Sendable {
    case isPrivate = "private"
    case temporarilyUnavailable = "temporarily_unavailable"
    case unreadable
}
