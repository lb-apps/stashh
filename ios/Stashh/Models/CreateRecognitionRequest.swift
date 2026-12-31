//
//  CreateRecognitionRequest.swift
//  Stashh
//

import Foundation

/// POST /recognitions
struct CreateRecognitionRequest: Encodable, Sendable {
    let sourceUrl: String
    /// Saves what is found without another call: the person may not open the app again today.
    let savePlaces: Bool
}
