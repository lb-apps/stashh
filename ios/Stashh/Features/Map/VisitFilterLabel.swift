//
//  VisitFilterLabel.swift
//  Stashh
//

import SwiftUI

extension VisitFilter {
    var label: LocalizedStringResource {
        switch self {
        case .all: .filterVisitAll
        case .toGo: .filterVisitToGo
        case .been: .filterVisitBeen
        }
    }

    /// No tick: in a menu that is the system's mark for what is chosen.
    var symbol: String {
        switch self {
        case .all: "mappin.and.ellipse"
        case .toGo: "flag"
        case .been: "flag.checkered"
        }
    }
}
