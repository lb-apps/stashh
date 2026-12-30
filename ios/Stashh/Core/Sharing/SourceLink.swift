//
//  SourceLink.swift
//  Stashh
//

import Foundation

/// A post Stashh can read: an Instagram post, Reel or IGTV permalink, or a TikTok link. The backend
/// has the last word (`isSupportedSourceUrl`); this only spares it what is clearly something else.
struct SourceLink: Equatable, Sendable {
    let url: String

    /// The first such link in what was shared: a link, or a text with one in it.
    init?(in text: String) {
        if let match = text.firstMatch(of: /(?i)instagram\.com\/((?:[a-z0-9._]+\/)?(?:p|reels?|tv)\/[a-z0-9_-]+)/) {
            url = "https://www.instagram.com/\(match.1)"
        } else if let match = text.firstMatch(of: /(?i)https?:\/\/(?:[a-z0-9-]+\.)*tiktok\.com\/[^\s"'<>]+/) {
            url = String(match.0)
        } else {
            return nil
        }
    }
}
