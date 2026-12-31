//
//  SheetRoute.swift
//  Stashh
//

import SwiftUI

/// Tasks and things, presented over whatever is on screen.
enum SheetRoute: Identifiable, Hashable {
    case place(String)
    case newList
    case editList(String)
    case profile
    case premium(AnalyticsEvent.PaywallSource)

    /// One for all places: tapping another pin changes the place in the sheet that is up.
    var id: String {
        switch self {
        case .place: "place"
        case .newList: "newList"
        case .editList(let id): "editList.\(id)"
        case .profile: "profile"
        case .premium: "premium"
        }
    }
}
