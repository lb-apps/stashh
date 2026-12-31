//
//  RecognitionEnqueued.swift
//  Stashh
//

import Foundation

/// POST /recognitions (202)
struct RecognitionEnqueued: Codable, Sendable {
    let recognitionId: String
    let status: RecognitionStatus
    let createdAt: Date
}
