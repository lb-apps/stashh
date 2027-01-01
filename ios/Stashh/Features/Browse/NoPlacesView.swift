//
//  NoPlacesView.swift
//  Stashh
//

import SwiftUI

/// What a page of places shows when it has none, or when its filters leave none.
struct NoPlacesView: View {
    let isFiltered: Bool

    var body: some View {
        ContentUnavailableView {
            if isFiltered {
                Label(.filterNothingMatches, systemImage: "line.3.horizontal.decrease")
            } else {
                Label(.homeEmptyList, systemImage: "mappin.slash")
            }
        }
    }
}
