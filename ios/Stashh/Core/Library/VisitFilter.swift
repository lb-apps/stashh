//
//  VisitFilter.swift
//  Stashh
//

import Foundation

enum VisitFilter: String, CaseIterable, Identifiable, Sendable {
    case all, toGo, been
    var id: Self { self }

    func includes(_ place: Place) -> Bool {
        switch self {
        case .all: true
        case .toGo: place.visitedAt == nil
        case .been: place.visitedAt != nil
        }
    }
}
