//
//  RecognitionCommitResult.swift
//  Stashh
//

import Foundation

/// POST /recognitions/{id}/commit
struct RecognitionCommitResult: Codable, Sendable {
    let recognitionId: String
    let status: String
    let updatedAt: Date
}
