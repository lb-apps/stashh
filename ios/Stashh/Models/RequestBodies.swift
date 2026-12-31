//
//  RequestBodies.swift
//  Stashh
//
//  Request bodies used by APIEndpoint; the encoder turns names into snake_case.
//

import Foundation

// MARK: - Places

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

/// PATCH /places/:id. `nil` clears the note, so it is sent as `null` rather than left out.
struct UpdatePlaceRequest: Encodable, Sendable {
    let notes: String?

    private enum CodingKeys: String, CodingKey { case notes }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(notes, forKey: .notes)
    }
}

// MARK: - Lists

/// POST /lists
struct CreateListRequest: Encodable, Sendable {
    let title: String
    var description: String?
    var emoji: String?
    var placeIds: [String]?
}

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

/// POST /lists/:id/places
struct AddListPlaceRequest: Encodable, Sendable {
    let placeId: String
}

// MARK: - Recognitions

/// POST /recognitions
struct CreateRecognitionRequest: Encodable, Sendable {
    let sourceUrl: String
    /// Saves what is found without another call: the person may not open the app again today.
    let savePlaces: Bool
}
