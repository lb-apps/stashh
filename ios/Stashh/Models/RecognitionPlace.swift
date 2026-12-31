//
//  RecognitionPlace.swift
//  Stashh
//

import Foundation

/// A place the analysis found.
struct RecognitionPlace: Codable, Sendable, Hashable {
    let name: String?
    let googlePlaceId: String?
}
