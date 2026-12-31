//
//  MapPinView.swift
//  Stashh
//

import SwiftUI

// MARK: - MapPinView

/// A place on the map: its category's disc in a white ring, with its name and category beside it where
/// there is room. The selected one grows and says its name below.
struct MapPinView: View {
    let category: PlaceCategory
    var name: String?
    var isSelected = false
    /// The side its name is written on.
    var nameSide: HorizontalEdge?
    /// Pins shrink toward a whole city, so they do not pile into one blot.
    var scale: CGFloat = 1

    private static let disc: CGFloat = 44
    private static let ring: CGFloat = 3
    private static let selectedScale: CGFloat = 1.27
    /// At full scale.
    static let diameter = disc + 2 * ring

    /// About what the selected one covers, its name below included.
    static func chosenFrame(around center: CGPoint, nameWidth: CGFloat) -> CGRect {
        let radius = diameter * selectedScale / 2
        let halfWidth = max(radius, nameWidth / 2 + Spacing.sm)
        return CGRect(x: center.x - halfWidth, y: center.y - radius, width: 2 * halfWidth, height: 2 * radius + Spacing.section)
    }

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
            .overlay {
                if let nameSide, !isSelected, let name {
                    MapPlaceName(name: name, category: category, side: nameSide)
                        // As wide as a name on each side of the disc would be, so both sides mirror each other.
                        .frame(
                            width: Self.diameter * scale + 2 * (MapPlaceName.gap + MapPlaceName.maxWidth),
                            alignment: nameSide == .leading ? .leading : .trailing
                        )
                        .id(nameSide)
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottom) {
                if isSelected, let name {
                    PinLabel(name: name)
                        .offset(y: Spacing.sectionLarge)
                        .transition(.scale(scale: Motion.enterScale, anchor: .top).combined(with: .opacity))
                }
            }
    }
}

// MARK: - MapPlaceName

/// A place's name with its category under it, edged in white as names on a map are.
struct MapPlaceName: View {
    let name: String
    let category: PlaceCategory
    let side: HorizontalEdge

    /// Between the disc and the name.
    static let gap: CGFloat = Spacing.xxs
    /// A longer name ends in an ellipsis.
    static let maxWidth: CGFloat = 120
    private static let edge: CGFloat = 2
    /// Larger text would leave room for no names at all.
    private static let largestType = (swiftUI: DynamicTypeSize.xxLarge, uiKit: UIContentSizeCategory.extraExtraLarge)

    var body: some View {
        VStack(alignment: side == .leading ? .trailing : .leading, spacing: 0) {
            Text(name)
                .textStyle(.mapName)
                .foregroundStyle(AppColor.textPrimary)
                .lineLimit(1)
                .dieCut(edge: Self.edge)
            Text(category.label)
                .textStyle(.nano.weight(.semibold))
                .foregroundStyle(AppColor.textSecondary)
                .lineLimit(1)
                .dieCut(edge: Self.edge)
        }
        .frame(width: Self.maxWidth, alignment: side == .leading ? .trailing : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .dynamicTypeSize(...Self.largestType.swiftUI)
        .accessibilityHidden(true)
    }

    /// The room it takes, known before it is drawn.
    static func size(name: String, category: PlaceCategory, type: UIContentSizeCategory) -> CGSize {
        let traits = UITraitCollection(preferredContentSizeCategory: min(type, largestType.uiKit))
        let title = measure(name, .mapName, .footnote, traits)
        let subtitle = measure(String(localized: category.label), .nano, .caption2, traits)
        return CGSize(width: min(max(title.width, subtitle.width), maxWidth), height: title.height + subtitle.height)
    }

    private static func measure(
        _ text: String, _ style: TextStyle, _ scalesWith: UIFont.TextStyle, _ traits: UITraitCollection
    ) -> CGSize {
        let font = UIFontMetrics(forTextStyle: scalesWith)
            .scaledFont(for: .systemFont(ofSize: style.size, weight: .semibold), compatibleWith: traits)
        let size = (text as NSString).size(withAttributes: [.font: font])
        return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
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
