//
//  RecognitionSummary.swift
//  Stashh
//

import Foundation

/// One analysis in GET /recognitions.
struct RecognitionSummary: Codable, Sendable, Identifiable, Hashable {
    let recognitionId: String
    let status: RecognitionStatus
    let stage: RecognitionStage?
    let sourceUrl: String?
    let sourceType: SourceType?
    let sourceThumbnailUrl: String?
    let authorUsername: String?
    let resultId: String?
    let placeCount: Int
    /// `nil` from a backend older than the app.
    let places: [RecognitionPlace]?
    let errorCode: RecognitionErrorCode?
    let createdAt: Date
    let finishedAt: Date?

    var id: String { recognitionId }
}
