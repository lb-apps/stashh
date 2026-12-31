//
//  RunningCard.swift
//  Stashh
//

import SwiftUI

struct RunningCard: View {
    let analysis: RecognitionSummary

    var body: some View {
        AnalysisCard {
            Image(systemName: symbol)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse)
        } content: {
            Text(analysis.stageTitle).textStyle(.label).foregroundStyle(AppColor.textPrimary).contentTransition(.opacity)
            ProgressView(value: progress).tint(AppColor.accent).accessibilityHidden(true)
        }
        .animation(Motion.soft, value: analysis.stage)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var symbol: String {
        switch analysis.stage {
        case nil: "tray.and.arrow.down.fill"
        case .fetching: "play.rectangle.fill"
        case .analyzing: "sparkle.magnifyingglass"
        case .matching: "mappin.and.ellipse"
        case .saving: "bookmark.fill"
        }
    }

    /// Reading takes the longest, so it gets the longest stretch.
    private var progress: Double {
        switch analysis.stage {
        case nil: 0.06
        case .fetching: 0.2
        case .analyzing: 0.45
        case .matching: 0.8
        case .saving: 0.95
        }
    }
}

// MARK: - Words

extension RecognitionSummary {
    /// What a running analysis is doing.
    var stageTitle: LocalizedStringResource {
        switch stage {
        case nil: .analysisQueued
        case .fetching: .analysisFetching
        case .analyzing: .analysisAnalyzing
        case .matching: .analysisMatching
        case .saving: .analysisSaving
        }
    }
}
