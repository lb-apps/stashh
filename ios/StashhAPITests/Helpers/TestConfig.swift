//
//  TestConfig.swift
//  StashhAPITests
//

import Foundation
@testable import Stashh

/// The tests run inside the app, so they read its own configuration: `Config/Testing.plist`.
enum TestConfig {
    static let apiBaseURL = AppConfig.apiBaseURL
    static let supabaseURL = AppConfig.supabaseURL
    static let supabaseAnonKey = AppConfig.supabaseAnonKey

    static let testEmail = required(AppConfig.debugEmail, "DevTestEmail")
    static let testPassword = required(AppConfig.debugPassword, "DevTestPassword")

    private static func required(_ value: String?, _ key: String) -> String {
        guard let value else { fatalError("Config/Testing.plist has no \(key); the API tests sign in with it.") }
        return value
    }
}
