//
//  PrivateSession.swift
//  Stashh
//

import Foundation

extension URLSession {
    /// For answers that are the person's own: their places, their session's tokens. The default
    /// session writes answers to a cache file in plain sight; this one keeps none.
    static let uncached: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 30
        return URLSession(configuration: configuration)
    }()
}

extension URLCache {
    /// Empties the cache file SDKs fall back on, and keeps it empty. Earlier versions of the app
    /// left answers there too.
    static func keepNothingOnDisk() {
        shared.removeAllCachedResponses()
        shared.diskCapacity = 0
    }
}
