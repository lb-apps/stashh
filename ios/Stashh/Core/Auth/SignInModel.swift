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
    /// Called once someone is signed in, with their id and whether the link leads to Premium.
    @ObservationIgnored var didSignIn: (_ userId: String, _ opensPremium: Bool) -> Void = { _, _ in }

    private let repository: any SignInRepositoryProtocol
    private let analytics: any Analytics
    /// Turns the token's hash into a session, and says whose it is.
    private let startSession: @Sendable (String) async throws -> String

    init(
        repository: any SignInRepositoryProtocol,
        analytics: any Analytics,
        startSession: @escaping @Sendable (String) async throws -> String
    ) {
        self.repository = repository
        self.analytics = analytics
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
        await signIn(opensPremium: link.opensPremium) { try await self.repository.redeem(link).tokenHash }
    }

    func signIn(with handoff: SignInHandoff) async {
        await signIn(opensPremium: handoff.opensPremium) { handoff.tokenHash }
    }

    private func signIn(opensPremium: Bool, tokenHash: () async throws -> String) async {
        guard !isSigningIn else { return }
        isSigningIn = true
        failure = nil
        defer {
            isSigningIn = false
            if failure != nil { analytics.track(.mapLinkFailed) }
        }
        do {
            // Named before the event: this device may still carry the last person's id.
            let userId = try await startSession(try await tokenHash())
            analytics.identify(userId)
            analytics.track(.mapLinkOpened)
            didSignIn(userId, opensPremium)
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
