//
//  AuthManager.swift
//  Stashh
//

import Auth
import Foundation
import Supabase
import os

// MARK: - AuthTokenProviding

/// Minimal protocol for providing a Bearer JWT access token.
/// Conforming to this protocol allows both the production AuthManager and
/// test helpers to be passed to APIClient without coupling to Supabase.
protocol AuthTokenProviding: Sendable {
    /// Returns the current JWT access token, refreshing automatically if needed.
    func accessToken() async throws -> String
}

// MARK: - AuthManager

/// Wraps Supabase Auth and exposes only what the app needs: whether someone is signed in, their
/// token for the API, signing in and out. The session sits in the Keychain group the extensions share:
/// each process reads it from there on every request, so whoever refreshes it does so for all.
@Observable
@MainActor
final class AuthManager {

    // MARK: State

    enum State: Equatable {
        /// The Keychain has not been read yet.
        case unknown
        case signedOut
        case signedIn(userId: String)
    }

    private(set) var state: State = .unknown

    // MARK: Dependencies

    private let supabase: SupabaseClient

    // MARK: Init

    init(supabaseURL: URL, supabaseAnonKey: String) {
        self.supabase = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseAnonKey,
            options: SupabaseClientOptions(
                auth: SupabaseClientOptions.AuthOptions(
                    storage: KeychainLocalStorage(accessGroup: AppGroup.keychain),
                    emitLocalSessionAsInitialSession: true
                ),
                global: SupabaseClientOptions.GlobalOptions(session: .uncached)
            )
        )
    }

    // MARK: - Session

    /// The signed-in person's id, or `nil`, now and every time it changes. A refreshed token is not
    /// a change. Call it once.
    func sessionChanges() -> AsyncStream<String?> {
        let events = supabase.auth.authStateChanges
        return AsyncStream { continuation in
            let task = Task {
                for await (event, session) in events {
                    // An expired session is still a session: its token is refreshed on the first
                    // request, and a person offline keeps their library.
                    let userId = event == .signedOut ? nil : session?.user.id.uuidString.lowercased()
                    let next: State = userId.map(State.signedIn) ?? .signedOut
                    guard next != state else { continue }
                    state = next
                    continuation.yield(userId)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: - Sign In

    /// Starts the session a redeemed DM link stands for. Someone else signed in here is replaced.
    /// Returns the person's id.
    nonisolated func signIn(tokenHash: String) async throws -> String {
        try await supabase.auth.verifyOTP(tokenHash: tokenHash, type: .magiclink).user.id.uuidString.lowercased()
    }

    /// Signs in with email and password. Used only in DEBUG builds.
    nonisolated func signIn(email: String, password: String) async throws {
        try await supabase.auth.signIn(email: email, password: password)
    }

    #if DEBUG
    /// Signs the test account in when nobody is, so a debug build opens on a library.
    nonisolated func debugAutoSignInIfNeeded() async {
        guard
            let email = AppConfig.debugEmail,
            let password = AppConfig.debugPassword,
            supabase.auth.currentSession == nil
        else { return }
        do {
            try await supabase.auth.signIn(email: email, password: password)
        } catch {
            Log.auth.error("Debug sign-in failed: \(error.localizedDescription, privacy: .public)")
        }
    }
    #endif

    // MARK: - Sign Out

    /// Signs out on this device. The backend is told when it can be reached; offline the session
    /// is forgotten here all the same.
    nonisolated func signOut() async {
        do {
            try await supabase.auth.signOut(scope: .local)
        } catch {
            Log.auth.error("Sign-out not confirmed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Token Access

    /// Returns the current access token (JWT) for use as a Bearer token.
    /// Automatically refreshes if expired.
    nonisolated func accessToken() async throws -> String {
        let session = try await supabase.auth.session
        return session.accessToken
    }
}

// MARK: - AuthTokenProviding Conformance

extension AuthManager: AuthTokenProviding {}
