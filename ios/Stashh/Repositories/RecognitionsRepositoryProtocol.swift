//
//  RecognitionsRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol RecognitionsRepositoryProtocol: Sendable {
    func recent(limit: Int) async throws(APIError) -> [RecognitionSummary]
    func enqueue(sourceURL: String) async throws(APIError) -> RecognitionEnqueued
    func status(id: String) async throws(APIError) -> Recognition
    func result(resultId: String) async throws(APIError) -> RecognitionResult
    func commit(id: String) async throws(APIError) -> RecognitionCommitResult
}
