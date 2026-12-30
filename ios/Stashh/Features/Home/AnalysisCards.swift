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

// MARK: - RunningCard

private struct RunningCard: View {
    let analysis: RecognitionSummary

    var body: some View {
        AnalysisCard {
            Image(systemName: symbol)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse)
        } content: {
            Text(title).textStyle(.label).foregroundStyle(AppColor.textPrimary).contentTransition(.opacity)
            ProgressView(value: progress).tint(AppColor.accent).accessibilityHidden(true)
        }
        .animation(Motion.soft, value: analysis.stage)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var title: LocalizedStringResource {
        switch analysis.stage {
        case nil: .analysisQueued
        case .fetching: .analysisFetching
        case .analyzing: .analysisAnalyzing
        case .matching: .analysisMatching
        case .saving: .analysisSaving
        }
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

// MARK: - FailureCard

private struct FailureCard: View {
    let failure: AnalysisStore.Failure
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Text(message)
                .textStyle(.body)
                .foregroundStyle(AppColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(AppColor.textSecondary)
                    .frame(width: Spacing.hitMin, height: Spacing.hitMin)
                    .contentShape(.rect)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text(.commonClose))
        }
        .padding(.leading, Spacing.xl)
        .padding(.vertical, Spacing.lg)
        .padding(.trailing, Spacing.xs)
        .background { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(AppColor.surfaceCard).elevation(.card) }
    }

    private var message: LocalizedStringResource {
        switch failure.reason {
        case .nothingFound: .analysisNothingFound
        case .isPrivate: .analysisPrivate
        case .temporarilyUnavailable: .analysisUnavailable
        case .unreadable: .analysisUnreadable
        }
    }
}

// MARK: - AnalysisCard

private struct AnalysisCard<Mark: View, Content: View>: View {
    @ViewBuilder let mark: Mark
    @ViewBuilder let content: Content
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 44

    var body: some View {
        HStack(spacing: Spacing.xl) {
            mark
                .font(.headline)
                .foregroundStyle(AppColor.textOnAccent)
                .frame(width: size, height: size)
                .background(AppColor.accent.glossy(), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.md) { content }
        }
        .padding(Spacing.xl)
        .background { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(AppColor.surfaceCard).elevation(.card) }
    }
}
