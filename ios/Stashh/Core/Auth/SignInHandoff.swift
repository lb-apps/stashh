//
//  SignInHandoff.swift
//  Stashh
//

import Foundation

/// The same link once its web page has handed it over from Instagram's browser, which opens no
/// universal links: `<bundle id>://sign-in?token_hash=…`. The page has redeemed the code; the token
/// signs in once.
struct SignInHandoff: Equatable, Sendable {
    let tokenHash: String
    let opensPremium: Bool

    init?(url: URL, scheme: String? = Bundle.main.bundleIdentifier) {
        guard let scheme, url.scheme?.lowercased() == scheme.lowercased(), url.host() == "sign-in" else { return nil }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard let token = query.first(where: { $0.name == "token_hash" })?.value,
              token.wholeMatch(of: /[A-Za-z0-9_-]{16,128}/) != nil else { return nil }
        tokenHash = token
        opensPremium = query.contains { $0.name == "next" && $0.value == "premium" }
    }
}
