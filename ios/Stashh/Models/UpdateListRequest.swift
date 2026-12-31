//
//  UpdateListRequest.swift
//  Stashh
//

import Foundation

/// PATCH /lists/:id. The whole form is sent: `nil` clears the description.
struct UpdateListRequest: Encodable, Sendable {
    let title: String
    let description: String?

    private enum CodingKeys: String, CodingKey { case title, description }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
    }
}
