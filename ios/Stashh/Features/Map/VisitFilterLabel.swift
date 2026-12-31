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
}
