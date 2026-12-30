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

    private var subtitle: LocalizedStringResource {
        guard let first = places.first else { return .homeEmptyList }
        return places.count > 1 ? .homeListSub(first.name, places.count - 1) : "\(first.name)"
    }

    private var category: PlaceCategory { list.coverCategory ?? places.first?.categoryGroup ?? .other }

    var body: some View {
        StackRow(action: action) {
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
        } text: {
            Text(list.title)
                .textStyle(.label)
                .foregroundStyle(AppColor.textPrimary)
            Text(subtitle)
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}

// MARK: - MoreListsRow

/// The lists past the ones shown: a count on a small blank stack.
struct MoreListsRow: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        StackRow(action: action) {
            FannedCards(back: 38, fan: 13, radius: 11) {
                Text(verbatim: "+\(count)")
                    .textStyle(.numeralCaption.weight(.black))
                    .foregroundStyle(AppColor.textPrimary)
                    .frame(width: 42, height: 42)
                    .background(AppColor.bone300, in: .rounded(Radius.sm))
            }
        } text: {
            Text(.homeMoreLists(count))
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
            card(AppColor.bone200).rotationEffect(-Self.tilt).offset(x: -fan)
            card(AppColor.bone300).rotationEffect(Self.tilt).offset(x: fan)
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
