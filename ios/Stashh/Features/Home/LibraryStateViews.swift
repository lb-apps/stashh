//
//  LibraryStateViews.swift
//  Stashh
//

import SwiftUI

// MARK: - EmptyLibraryView

/// Nothing saved yet: how the first place gets here.
struct EmptyLibraryView: View {
    var body: some View {
        ContentUnavailableView {
            VStack(spacing: Spacing.section) {
                StickerPile()
                Text(.libraryEmptyTitle).textStyle(.title2).foregroundStyle(AppColor.textPrimary)
            }
        } description: {
            Text(.libraryEmptyBody).textStyle(.body).foregroundStyle(AppColor.textSecondary)
        } actions: {
            Link(destination: Instagram.directMessage) {
                Text(.libraryMessageUs).textStyle(.label)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.extraLarge)
        }
    }
}

/// Category stickers dropping onto a pile: what a library is made of.
private struct StickerPile: View {
    private struct Sticker: Identifiable {
        let id: PlaceCategory
        let x: CGFloat
        let y: CGFloat
        let angle: Double
        let width: CGFloat
    }

    private static let stickers: [Sticker] = [
        Sticker(id: .coffee, x: -54, y: 10, angle: -12, width: 74),
        Sticker(id: .bakery, x: 52, y: 14, angle: 13, width: 70),
        Sticker(id: .bar, x: -4, y: -26, angle: 4, width: 78),
        Sticker(id: .food, x: 4, y: 34, angle: -5, width: 86),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasLanded = false

    var body: some View {
        ZStack {
            ForEach(Array(Self.stickers.enumerated()), id: \.element.id) { position, sticker in
                CategorySticker(category: sticker.id, width: sticker.width)
                    .rotationEffect(.degrees(hasLanded || reduceMotion ? sticker.angle : 0))
                    .offset(x: sticker.x, y: hasLanded || reduceMotion ? sticker.y : -260)
                    .opacity(hasLanded ? 1 : 0)
                    .animation(
                        Motion.respecting(reduceMotion: reduceMotion, .spring(duration: 0.6, bounce: 0.38)).delay(Double(position) * 0.09),
                        value: hasLanded
                    )
            }
        }
        .frame(height: 150)
        .onAppear { hasLanded = true }
        .accessibilityHidden(true)
    }
}

// MARK: - LibraryUnavailableView

/// The first load failed and there is no snapshot to show.
struct LibraryUnavailableView: View {
    let isOffline: Bool
    @Environment(LibraryStore.self) private var library

    var body: some View {
        LoadFailedView(isOffline: isOffline) { await library.refresh() }
    }
}

/// Something could not be loaded and there is nothing older to show.
struct LoadFailedView: View {
    let isOffline: Bool
    let retry: () async -> Void
    @State private var isRetrying = false

    var body: some View {
        ContentUnavailableView {
            Label { Text(.errorLoadTitle) } icon: { Image(systemName: isOffline ? "wifi.slash" : "exclamationmark.triangle") }
        } description: {
            Text(isOffline ? .errorLoadOffline : .errorGeneric)
        } actions: {
            Button {
                isRetrying = true
                Task {
                    await retry()
                    isRetrying = false
                }
            } label: {
                Text(.commonRetry).textStyle(.label)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(isRetrying)
        }
    }
}
