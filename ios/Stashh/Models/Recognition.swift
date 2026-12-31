//
//  Recognition.swift
//  Stashh
//
//  Maps to the recognition DTOs (`backend/src/modules/recognitions/presenter.ts`).
//

import Foundation

// MARK: - RecognitionStatus

enum RecognitionStatus: String, Codable, Sendable {
    case queued, processing, completed, committed, cancelled, failed, expired

    var isSettled: Bool { self != .queued && self != .processing }
}

/// What a running analysis is doing, in order.
enum RecognitionStage: String, Codable, Sendable, CaseIterable {
    case fetching, analyzing, matching, saving
}

/// Why an analysis failed, in terms a person can act on.
enum RecognitionErrorCode: String, Codable, Sendable {
    case isPrivate = "private"
    case temporarilyUnavailable = "temporarily_unavailable"
    case unreadable
}

// MARK: - RecognitionEnqueued

/// POST /recognitions (202)
struct RecognitionEnqueued: Codable, Sendable {
    let recognitionId: String
    let status: RecognitionStatus
    let createdAt: Date
}

// MARK: - Recognition

/// GET /recognitions/{id}
struct Recognition: Codable, Sendable, Identifiable {
    let recognitionId: String
    let status: RecognitionStatus
    let stage: RecognitionStage?
    let resultId: String?
    let places: [RecognitionPlace]?
    let errorCode: RecognitionErrorCode?
    let createdAt: Date
    let finishedAt: Date?

    var id: String { recognitionId }
}

/// A place the analysis found.
struct RecognitionPlace: Codable, Sendable, Hashable {
    let name: String?
    let googlePlaceId: String?
}

// MARK: - RecognitionSummary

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

struct RecognitionListData: Decodable, Sendable {
    let items: [RecognitionSummary]
}

// MARK: - RecognitionResult

/// GET /recognitions/result?id=
struct RecognitionResult: Codable, Sendable {
    let resultId: String
    let sourceUrl: String?
    let caption: String?
    let sourceType: String?
    let places: [RecognitionPlace]?
}

/// POST /recognitions/{id}/commit
struct RecognitionCommitResult: Codable, Sendable {
    let recognitionId: String
    let status: String
    let updatedAt: Date
}
