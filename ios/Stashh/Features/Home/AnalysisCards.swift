//
//  AnalysisCards.swift
//  Stashh
//

import SwiftUI

/// What is being read right now, step by step, and what ended without a place.
struct AnalysisCards: View {
    @Environment(AnalysisStore.self) private var analyses

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ForEach(analyses.running) { analysis in
                RunningCard(analysis: analysis).transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
            }
            ForEach(analyses.failures) { failure in
                FailureCard(failure: failure) { analyses.dismiss(failure) }
                    .transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
            }
        }
        .padding(.horizontal, Spacing.gutter)
    }
}
