//
//  MapPlaceName.swift
//  Stashh
//

import SwiftUI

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
