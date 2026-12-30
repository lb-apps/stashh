//
//  MapPinView.swift
//  Stashh
//

import SwiftUI

// MARK: - MapPinView

/// A place on the map: its category's disc in a white ring. The selected one grows and says its name.
struct MapPinView: View {
    let category: PlaceCategory
    var name: String?
    var isSelected = false
    /// Pins shrink toward a whole city, so they do not pile into one blot.
    var scale: CGFloat = 1

    private static let disc: CGFloat = 44
    private static let ring: CGFloat = 3
    private static let selectedScale: CGFloat = 1.27
    /// At full scale.
    static let diameter = disc + 2 * ring

    var body: some View {
        CategoryGlyph(category: category, size: 20)
            .frame(width: Self.disc, height: Self.disc)
            .background(AppColor.pin(category), in: .circle)
            .padding(Self.ring)
            .background { Circle().fill(AppColor.white).elevation(.pin) }
            .overlay {
                if isSelected { Circle().stroke(AppColor.accent, lineWidth: Self.ring) }
            }
            .scaleEffect(isSelected ? Self.selectedScale : scale)
            .overlay(alignment: .bottom) {
                if isSelected, let name {
                    PinLabel(name: name)
                        .offset(y: Spacing.sectionLarge)
                        .transition(.scale(scale: Motion.enterScale, anchor: .top).combined(with: .opacity))
                }
            }
    }
}

private struct PinLabel: View {
    let name: String

    var body: some View {
        Text(name)
            .textStyle(.nano)
            .foregroundStyle(AppColor.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background { Capsule().fill(AppColor.white).elevation(.float) }
            .fixedSize()
    }
}

// MARK: - ClusterPinView

/// Several places too close to tell apart at this zoom.
struct ClusterPinView: View {
    let count: Int

    private static let disc: CGFloat = 40
    private static let ring: CGFloat = 3
    static let diameter = disc + 2 * ring

    var body: some View {
        Text(count, format: .number)
            .textStyle(.numeralCaption.weight(.black))
            .foregroundStyle(AppColor.textOnAccent)
            .contentTransition(.numericText())
            .frame(minWidth: Self.disc, minHeight: Self.disc)
            .background(AppGradient.cobalt, in: .circle)
            .padding(Self.ring)
            .background { Circle().fill(AppColor.white).elevation(.pin) }
    }
}
