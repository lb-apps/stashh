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
            Button(action: onMore) { headline(showsChevron: true).contentShape(.rect) }
                .buttonStyle(.plain)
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

/// The wide button that ends a section and leads on: "See all", "Show on map".
struct WideButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).textStyle(.label) }
            .buttonStyle(.glassProminent)
            .buttonSizing(.flexible)
            .controlSize(.large)
    }
}

// MARK: - StarterButton

/// Starts something the section is still waiting for: a new list, the person's position.
struct StarterButton: View {
    let title: LocalizedStringResource
    let symbol: String
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label { Text(title).textStyle(.label).foregroundStyle(AppColor.textPrimary) } icon: {
                if isBusy {
                    ProgressView()
                } else {
                    Image(systemName: symbol).font(.body.weight(.bold)).foregroundStyle(AppColor.accent)
                }
            }
        }
        .buttonStyle(.glass)
        .buttonSizing(.flexible)
        .controlSize(.large)
        .disabled(isBusy)
    }
}

// MARK: - RoundedGroupBoxStyle

/// The system's group box with Stashh's corners.
struct RoundedGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        GroupBox(configuration).clipShape(.rounded(Radius.card))
    }
}

extension GroupBoxStyle where Self == RoundedGroupBoxStyle {
    static var rounded: RoundedGroupBoxStyle { RoundedGroupBoxStyle() }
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
