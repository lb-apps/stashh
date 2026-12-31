//
//  UpdatePlaceRequest.swift
//  Stashh
//

import Foundation

/// PATCH /places/:id. `nil` clears the note, so it is sent as `null` rather than left out.
struct UpdatePlaceRequest: Encodable, Sendable {
    let notes: String?

    private enum CodingKeys: String, CodingKey { case notes }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(notes, forKey: .notes)
    }
}
