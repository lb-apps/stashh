//
//  VisitFilter+MenuIcon.swift
//  Stashh
//

import SwiftUI

extension VisitFilter {
    var menuIcon: MenuIcon {
        switch self {
        case .all: MenuIcon(name: "mappin.and.ellipse", color: AppColor.textPrimary)
        case .toGo: MenuIcon(name: "flag.fill", color: Color(.systemOrange))
        case .been: MenuIcon(name: "checkmark.circle.fill", color: AppColor.accent)
        }
    }
}
