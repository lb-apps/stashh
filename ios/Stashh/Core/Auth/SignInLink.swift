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
