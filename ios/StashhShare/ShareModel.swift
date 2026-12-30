//
//  ShareModel.swift
//  StashhShare
//

import Foundation
import Observation

/// One shared link on its way to being analysed.
@MainActor
@Observable
final class ShareModel {
    enum Phase: Equatable {
        case sending
        case sent
        case failed(Failure)
    }

    enum Failure: Equatable {
        case notAPost
        case signedOut
        case quota(nextFreeAt: Date?)
        case offline
        case other
    }

    private(set) var phase: Phase = .sending

    private let recognitions: any RecognitionsRepositoryProtocol
    private let shared: SharedAnalyses

    init() {
        let auth = AuthManager(supabaseURL: AppConfig.supabaseURL, supabaseAnonKey: AppConfig.supabaseAnonKey)
        recognitions = RecognitionsRepository(client: APIClient(baseURL: AppConfig.apiBaseURL, authManager: auth))
        shared = SharedAnalyses()
    }

    func send(_ text: String) async {
        guard let link = SourceLink(in: text) else {
            phase = .failed(.notAPost)
            return
        }
        do {
            let analysis = try await recognitions.enqueue(sourceURL: link.url)
            shared.add(analysis.recognitionId)
            phase = .sent
        } catch .unauthorized {
            phase = .failed(.signedOut)
        } catch .recognitionQuota(let nextFreeAt) {
            phase = .failed(.quota(nextFreeAt: nextFreeAt))
        } catch .validationError {
            phase = .failed(.notAPost)
        } catch {
            phase = .failed(error.isOffline ? .offline : .other)
        }
    }
}
