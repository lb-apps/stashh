//
//  ListStack.swift
//  Stashh
//

import SwiftUI

// MARK: - ListStackRow

/// A list as a pile of its places: the newest one's photo on top, two cards fanned out behind it.
struct ListStackRow: View {
    let list: PlaceList
    /// Newest first.
    let places: [Place]
    let action: () -> Void

    /// As many as the line holds, which is why there are no more than it could.
    private var names: String { places.prefix(4).map(\.name).joined(separator: ", ") }

    var body: some View {
        StackRow(action: action) {
            ListCover(list: list, places: places)
        } text: {
            Text(list.title)
                .textStyle(.label)
                .foregroundStyle(AppColor.textPrimary)
            (places.isEmpty ? Text(.homeEmptyList) : Text(names))
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}

// MARK: - ListCoverButton

/// A list's pile with its name under it, to switch on and off.
struct ListCoverButton: View {
    let list: PlaceList
    /// Newest first.
    let places: [Place]
    let isSelected: Bool
    let action: () -> Void

    private static let width: CGFloat = 104

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                ListCover(list: list, places: places)
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(AppColor.textOnAccent, AppColor.accent)
                                .transition(.symbolEffect(.drawOn))
                        }
                    }
                Text(list.title)
                    .textStyle(.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? AppColor.accent : AppColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(width: Self.width)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - ListCover

/// The newest place's photo on top, two cards fanned out behind it.
private struct ListCover: View {
    let list: PlaceList
    let places: [Place]

    private var category: PlaceCategory { list.coverCategory ?? places.first?.categoryGroup ?? .other }

    var body: some View {
        FannedCards(back: 58, fan: 14, radius: 16) {
            PlacePhoto(
                url: places.first { $0.thumbnailUrl != nil }?.thumbnailUrl,
                category: category,
                drawnSize: 62,
                glyphSize: 24
            )
            .frame(width: 62, height: 62)
            .clipShape(.rounded(17))
        }
    }
}

// MARK: - MoreListsRow

/// The way to the lists past the ones shown: a small blank stack.
struct MoreListsRow: View {
    let action: () -> Void

    var body: some View {
        StackRow(action: action) {
            FannedCards(back: 38, fan: 13, radius: 11) {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.bold))
                    .foregroundStyle(AppColor.textPrimary)
                    .frame(width: 42, height: 42)
                    .background(AppColor.fill, in: .rounded(Radius.sm))
            }
        } text: {
            Text(.homeSeeAll)
                .textStyle(.label)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}

// MARK: - Parts

private struct StackRow<Stack: View, Label: View>: View {
    let action: () -> Void
    @ViewBuilder let stack: Stack
    @ViewBuilder let text: Label

    private static var stackWidth: CGFloat { 92 }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.lg) {
                stack.frame(width: Self.stackWidth)
                VStack(alignment: .leading, spacing: Spacing.hairline) { text }
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Two blank cards turned out behind the front one.
private struct FannedCards<Front: View>: View {
    let back: CGFloat
    let fan: CGFloat
    let radius: CGFloat
    @ViewBuilder let front: Front

    private static var tilt: Angle { .degrees(9) }
    private static var edge: CGFloat { 2 }

    var body: some View {
        ZStack {
            card(AppColor.fill).rotationEffect(-Self.tilt).offset(x: -fan)
            card(AppColor.fillStrong).rotationEffect(Self.tilt).offset(x: fan)
            front
                .padding(Self.edge)
                .background {
                    RoundedRectangle(cornerRadius: radius + Self.edge).fill(AppColor.white).elevation(.thumb)
                }
        }
        .accessibilityHidden(true)
    }

    private func card(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(color)
            .strokeBorder(AppColor.white, lineWidth: Self.edge)
            .frame(width: back, height: back)
    }
}
