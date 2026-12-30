//
//  Rails.swift
//  Stashh
//

import SwiftUI

// MARK: - CategoryRail

/// Category chips in two rows that scroll together; the first row takes the odd one.
struct CategoryRail: View {
    let categories: [CategoryCount]
    /// The one switched on, where the rail picks instead of opening.
    var selected: PlaceCategory?
    let onPick: (CategoryCount) -> Void

    private var rows: [[CategoryCount]] {
        let half = (categories.count + 1) / 2
        return [Array(categories.prefix(half)), Array(categories.dropFirst(half))].filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 0) {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    ForEach(rows, id: \.first?.category) { row in
                        HStack(spacing: Spacing.md) {
                            ForEach(row) { item in
                                CategoryChip(category: item.category, isSelected: item.category == selected) { onPick(item) }
                            }
                        }
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }
}

// MARK: - CategoryChip

/// A category's orb and name in a glass capsule. The orb sits the same distance from the left as
/// from the top and the bottom, which the system's glass button style does not allow.
private struct CategoryChip: View {
    let category: PlaceCategory
    let isSelected: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var orbSize = 28.0

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                CategoryOrb(category: category, size: orbSize)
                Text(category.label)
                    .textStyle(.label)
                    .foregroundStyle(isSelected ? AppColor.textOnAccent : AppColor.textPrimary)
            }
            .padding(.vertical, Spacing.sm)
            .padding(.leading, Spacing.sm)
            .padding(.trailing, Spacing.xl)
            .contentShape(.capsule)
            .glassEffect(isSelected ? .regular.tint(AppColor.accent).interactive() : .regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - AreaRail

/// Neighbourhoods as small maps, the one with the most saves first.
struct AreaRail: View {
    private static let tileWidth: CGFloat = 216

    let areas: [Area]
    let onPick: (Area) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: Spacing.rowGap) {
                ForEach(areas) { area in
                    AreaTile(area: area) { onPick(area) }.frame(width: Self.tileWidth)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, Spacing.lg)
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }
}

// MARK: - AreaTile

/// A neighbourhood or a city: its streets, wider than tall, with its name and how much is saved there
/// written across them.
struct AreaTile: View {
    let area: Area
    let action: () -> Void

    private static let nameEdge: CGFloat = 3
    private static let countEdge: CGFloat = 2
    static func zoomId(_ name: String) -> String { "area.\(name)" }

    var body: some View {
        Button(action: action) {
            AppColor.fill
                .aspectRatio(AreaMaps.shape, contentMode: .fit)
                .overlay {
                    if let center = AreaMaps.center(of: area.points) { AreaStreets(center: center).id(center) }
                }
                .overlay {
                    VStack(spacing: 0) {
                        Text(area.name)
                            .textStyle(.title2)
                            .dieCut(edge: Self.nameEdge)
                            .minimumScaleFactor(0.6)
                        Text(.commonPlaces(area.count))
                            .textStyle(.caption.weight(.semibold))
                            .dieCut(edge: Self.countEdge)
                    }
                    .foregroundStyle(AppColor.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, Spacing.lg)
                }
                .clipShape(.rounded(Radius.cta))
                .background {
                    RoundedRectangle(cornerRadius: Radius.cta).fill(AppColor.fill).elevation(.thumb)
                }
                .zoomSource(Self.zoomId(area.name), radius: Radius.cta)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - AreaStreets

/// The neighbourhood's streets, fading in once they are drawn.
private struct AreaStreets: View {
    let center: Coordinate
    @State private var image: UIImage?

    init(center: Coordinate) {
        self.center = center
        _image = State(initialValue: AreaMaps.cached(at: center))
    }

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFill().transition(.opacity)
            }
        }
        .accessibilityHidden(true)
        .task {
            guard image == nil else { return }
            let drawn = await AreaMaps.shared.map(at: center)
            withAnimation(Motion.fade) { image = drawn }
        }
    }
}
