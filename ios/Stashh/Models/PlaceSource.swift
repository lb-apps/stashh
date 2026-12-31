//
//  PlaceSource.swift
//  Stashh
//

import Foundation

/// The post a place was found in.
struct PlaceSource: Codable, Sendable, Hashable {
    let url: String?
    let type: SourceType?
    let thumbnailUrl: String?
    let authorUsername: String?
}
