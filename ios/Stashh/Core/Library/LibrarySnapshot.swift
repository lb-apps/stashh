//
//  LibrarySnapshot.swift
//  Stashh
//

import Foundation
import os

/// The library as it was last loaded, so the app opens full and works offline, and the widgets have
/// something to show.
struct LibrarySnapshot: Codable, Sendable {
    let userId: String
    let places: [Place]
    let lists: [PlaceList]
    let savedAt: Date
}
