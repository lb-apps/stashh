//
//  AddPlacesRequest.swift
//  Stashh
//

import Foundation

/// POST /places
enum AddPlacesRequest: Encodable, Sendable {
    case google(placeIds: [String])
    case recognition(recognitionResultId: String, placeIds: [String])

    private enum CodingKeys: String, CodingKey {
        case source, placeIds, recognitionResultId
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .google(let placeIds):
            try container.encode("google", forKey: .source)
            try container.encode(placeIds, forKey: .placeIds)
        case .recognition(let recognitionResultId, let placeIds):
            try container.encode("recognition", forKey: .source)
            try container.encode(recognitionResultId, forKey: .recognitionResultId)
            try container.encode(placeIds, forKey: .placeIds)
        }
    }
}
