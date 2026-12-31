//
//  Recognition.swift
//  Stashh
//
//  Maps to the recognition DTOs (`backend/src/modules/recognitions/presenter.ts`).
//

import Foundation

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
