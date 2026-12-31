//
//  Route.swift
//  Stashh
//

import SwiftUI

/// Pages that push onto a tab's stack: drill-downs into the library.
enum Route: Hashable {
    case library
    case recent
    case areas
    case list(String)
    case category(PlaceCategory)
    case area(String)
}
