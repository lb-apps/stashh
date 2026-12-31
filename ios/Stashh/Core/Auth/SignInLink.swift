//
//  SignInLink.swift
//  Stashh
//

import Foundation

/// The personal link @stashh.me sends in a DM: `https://stashh.me/app/a/<code>`.
/// Its code signs its owner in, so it is never logged or shown.
struct SignInLink: Equatable, Sendable {
    let code: String
    /// `?next=premium`: the DM sent them here to see Premium.
    let opensPremium: Bool

    /// The link in a pasted text: on its own, in the middle of the message it came in, or inside
    /// Instagram's redirect (`l.instagram.com/?u=https%3A%2F%2F…`), which its website copies.
    init?(in text: String) {
        let plain = text.contains("%2F") ? text.removingPercentEncoding ?? text : text
        guard let match = plain.firstMatch(of: /stashh\.me\/app\/a\/([A-Za-z0-9_-]{32})(?![A-Za-z0-9_-])(\?next=premium\b)?/) else { return nil }
        code = String(match.1)
        opensPremium = match.2 != nil
    }

    init?(url: URL) {
        self.init(in: url.absoluteString)
    }
}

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
