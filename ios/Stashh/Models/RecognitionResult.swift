//
//  RecognitionResult.swift
//  Stashh
//

import Foundation

/// GET /recognitions/result?id=
struct RecognitionResult: Codable, Sendable {
    let resultId: String
    let sourceUrl: String?
    let caption: String?
    let sourceType: String?
    let places: [RecognitionPlace]?
}
