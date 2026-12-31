//
//  CreateListRequest.swift
//  Stashh
//

import Foundation

/// POST /lists
struct CreateListRequest: Encodable, Sendable {
    let title: String
    var description: String?
    var emoji: String?
    var placeIds: [String]?
}
