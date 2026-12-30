//
//  Sections.swift
//  Stashh
//
//  The parts a page is laid out with.
//

import SwiftUI

// MARK: - PageSection

/// A titled part of a page. With `onMore`, the whole header opens the rest.
struct PageSection<Content: View>: View {
    let title: LocalizedStringResource
    var meta: LocalizedStringResource?
    var onMore: (() -> Void)?
    /// Content that runs to the screen's edges sets its own margins.
    var isEdgeToEdge = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            header.padding(.horizontal, Spacing.gutter)
            content.padding(.horizontal, isEdgeToEdge ? 0 : Spacing.gutter)
        }
    }

    @ViewBuilder private var header: some View {
        if let onMore {
            Button(action: onMore) { headline(showsChevron: true) }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(.isHeader)
        } else {
            headline(showsChevron: false).accessibilityAddTraits(.isHeader)
        }
    }

    private func headline(showsChevron: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
            Text(title)
                .textStyle(.title2)
                .foregroundStyle(AppColor.textPrimary)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .foregroundStyle(AppColor.textTertiary)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: Spacing.sm)
            if let meta {
                Text(meta)
                    .textStyle(.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .contentTransition(.numericText())
            }
        }
        .frame(minHeight: showsChevron ? Spacing.hitMin : nil)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - WideButton

/// The wide button that ends a section: "See all", "Show on map".
struct WideButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).textStyle(.label).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }
}

// MARK: - DashedTile

/// Starts something the section is still waiting for: a first list, the person's position.
struct DashedTile: View {
    let title: LocalizedStringResource
    let symbol: String
    var isBusy = false
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var disc: CGFloat = 34

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Group {
                    if isBusy {
                        ProgressView()
                    } else {
                        Image(systemName: symbol).font(.body.weight(.bold))
                    }
                }
                .foregroundStyle(AppColor.accent)
                .frame(width: disc, height: disc)
                .background(AppColor.surfaceCard, in: .circle)
                Text(title)
                    .textStyle(.label)
                    .foregroundStyle(AppColor.textPrimary)
                Spacer(minLength: 0)
            }
            .padding(Spacing.lg)
            .frame(minHeight: Spacing.hitMin)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.field)
                    .strokeBorder(AppColor.fillStrong, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }
        }
        .buttonStyle(.pressable)
        .disabled(isBusy)
    }
}

// MARK: - Page

extension View {
    /// The page every scrolling screen sits on. It runs under the keyboard too, whose rounded
    /// corners would otherwise show the window.
    func pageBackground() -> some View {
        background { AppColor.surfacePage.ignoresSafeArea() }
    }

    /// Native forms and lists on the app's page, starting where its other screens do.
    func formBackground() -> some View {
        scrollContentBackground(.hidden)
            .contentMargins(.top, Spacing.lg, for: .scrollContent)
            .pageBackground()
    }
}
