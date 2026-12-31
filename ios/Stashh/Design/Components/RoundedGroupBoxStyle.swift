//
//  RoundedGroupBoxStyle.swift
//  Stashh
//

import SwiftUI

/// The system's group box with Stashh's corners.
struct RoundedGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        GroupBox(configuration).clipShape(.rounded(Radius.card))
    }
}

extension GroupBoxStyle where Self == RoundedGroupBoxStyle {
    static var rounded: RoundedGroupBoxStyle { RoundedGroupBoxStyle() }
}
