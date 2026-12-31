//
//  LibraryUnavailableView.swift
//  Stashh
//

import SwiftUI

/// The first load failed and there is no snapshot to show.
struct LibraryUnavailableView: View {
    let isOffline: Bool
    @Environment(LibraryStore.self) private var library

    var body: some View {
        LoadFailedView(isOffline: isOffline) { await library.refresh() }
    }
}
