//
//  HomeContent.swift
//  Stashh
//

import SwiftUI

/// Home's sections, or what is there instead of them.
struct HomeContent: View {
    @Environment(LibraryStore.self) private var library
    @Environment(AnalysisStore.self) private var analyses

    var body: some View {
        switch library.phase {
        case .loading:
            HomeSkeleton()
        case .failed(let isOffline):
            LibraryUnavailableView(isOffline: isOffline)
        case .ready where library.isEmpty:
            EmptyLibraryView()
                .safeAreaInset(edge: .top) {
                    if !analyses.isEmpty { AnalysisCards().padding(.top, Spacing.xl) }
                }
        case .ready:
            HomeSections()
        }
    }
}
