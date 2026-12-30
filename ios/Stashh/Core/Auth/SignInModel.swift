//
//  SignInModel.swift
//  Stashh
//

import Foundation
import Observation

/// Signs a person in with their DM link, opened from outside or pasted into the welcome screen.
@MainActor
@Observable
final class SignInModel {
    enum Failure: Equatable {
        /// What was pasted holds no Stashh link.
        case notALink
        /// The link belongs to nobody any more.
        case invalidLink
        case offline
        case other
    }

    private(set) var isSigningIn = false
    private(set) var failure: Failure?

    private let repository: any SignInRepositoryProtocol
    /// Turns the token's hash into a session.
    private let startSession: @Sendable (String) async throws -> Void

    init(repository: any SignInRepositoryProtocol, startSession: @escaping @Sendable (String) async throws -> Void) {
        self.repository = repository
        self.startSession = startSession
    }

    /// Forgets the last failure: the next person to see the welcome screen did not cause it.
    func reset() {
        failure = nil
    }

    func paste(_ text: String) async {
        guard let link = SignInLink(in: text) else {
            failure = .notALink
            return
        }
        await signIn(with: link)
    }

    func signIn(with link: SignInLink) async {
        guard !isSigningIn else { return }
        isSigningIn = true
        failure = nil
        defer { isSigningIn = false }
        do {
            let token = try await repository.redeem(link)
            try await startSession(token.tokenHash)
        } catch APIError.signInLinkInvalid {
            failure = .invalidLink
        } catch let error as APIError where error.isOffline {
            failure = .offline
        } catch is URLError {
            failure = .offline
        } catch {
            failure = .other
        }
    }
}
