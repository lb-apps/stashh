//
//  RecognitionsRepository.swift
//  Stashh
//

import Foundation

struct RecognitionsRepository: RecognitionsRepositoryProtocol, Sendable {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func recent(limit: Int) async throws(APIError) -> [RecognitionSummary] {
        try await client.request(.recognitions(limit: limit), as: RecognitionListData.self).items
    }

    func enqueue(sourceURL: String) async throws(APIError) -> RecognitionEnqueued {
        try await client.request(.createRecognition(sourceURL: sourceURL), as: RecognitionEnqueued.self)
    }

    func status(id: String) async throws(APIError) -> Recognition {
        try await client.request(.recognitionStatus(id: id), as: Recognition.self)
    }

    /// Fetch the completed result by result_id (from status.resultId).
    func result(resultId: String) async throws(APIError) -> RecognitionResult {
        try await client.request(.recognitionResult(resultId: resultId), as: RecognitionResult.self)
    }

    func commit(id: String) async throws(APIError) -> RecognitionCommitResult {
        try await client.request(.commitRecognition(id: id), as: RecognitionCommitResult.self)
    }
}
