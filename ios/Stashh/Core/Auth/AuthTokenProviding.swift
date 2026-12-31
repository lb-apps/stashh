//
//  AuthTokenProviding.swift
//  Stashh
//

import Auth
import Foundation
import Supabase
import os

/// Minimal protocol for providing a Bearer JWT access token.
/// Conforming to this protocol allows both the production AuthManager and
/// test helpers to be passed to APIClient without coupling to Supabase.
protocol AuthTokenProviding: Sendable {
    /// Returns the current JWT access token, refreshing automatically if needed.
    func accessToken() async throws -> String
}
