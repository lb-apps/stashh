//
//  Rails.swift
//  Stashh
//

import SwiftUI

// MARK: - CategoryRail

/// Category pills in two rows that scroll together; the first row takes the odd one.
struct CategoryRail: View {
    let categories: [CategoryCount]
    let onPick: (PlaceCategory) -> Void

    private var rows: [[CategoryCount]] {
        let half = (categories.count + 1) / 2
        return [Array(categories.prefix(half)), Array(categories.dropFirst(half))].filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                ForEach(rows, id: \.first?.category) { row in
                    HStack(spacing: Spacing.md) {
                        ForEach(row) { item in
                            CategoryPill(item: item) { onPick(item.category) }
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

private struct CategoryPill: View {
    let item: CategoryCount
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                CategoryOrb(category: item.category, size: 32)
                Text(item.category.label)
                    .textStyle(.label)
                    .foregroundStyle(AppColor.textPrimary)
                Text(item.count, format: .number)
                    .textStyle(.numeralCaption)
                    .foregroundStyle(AppColor.textSecondary)
                    .contentTransition(.numericText())
            }
            .padding(.leading, Spacing.sm)
            .padding(.trailing, Spacing.xl)
            .padding(.vertical, Spacing.sm)
            .background { Capsule().fill(AppColor.surfaceCard).elevation(.thumb) }
        }
        .buttonStyle(.pressableTight)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - AreaRail

/// Neighbourhoods as small maps, the one with the most saves first and wider.
struct AreaRail: View {
    let areas: [Area]
    let onPick: (Area) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: Spacing.rowGap) {
                ForEach(areas) { area in
                    AreaTile(area: area) { onPick(area) }
                        .frame(width: area == areas.first ? 212 : 150)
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

/// A neighbourhood or a city: its streets, its name and how many places are saved there.
struct AreaTile: View {
    let area: Area
    let action: () -> Void

    static let height: CGFloat = 136
    static func zoomId(_ name: String) -> String { "area.\(name)" }

    var body: some View {
        Button(action: action) {
            AreaSnapshotView(area: area)
                .overlay {
                    // Legible over any street pattern, without hiding it.
                    RadialGradient(
                        colors: [AppColor.bone50.opacity(0.95), AppColor.bone50.opacity(0.35)],
                        center: .center, startRadius: 0, endRadius: 110
                    )
                }
                .overlay {
                    VStack(spacing: Spacing.hairline) {
                        Text(area.name)
                            .textStyle(.title3)
                            .foregroundStyle(AppColor.textPrimary)
                            .minimumScaleFactor(0.7)
                        Text(.commonPlaces(area.count))
                            .textStyle(.caption.weight(.medium))
                            .foregroundStyle(AppColor.textSecondary)
                    }
                    .lineLimit(1)
                    .padding(.horizontal, Spacing.lg)
                }
                .frame(height: Self.height)
                .clipShape(.rounded(Radius.field))
                .background {
                    RoundedRectangle(cornerRadius: Radius.field).fill(AppColor.bone200).elevation(.thumb)
                }
                .zoomSource(Self.zoomId(area.name), radius: Radius.field)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - AreaSnapshotView

private struct AreaSnapshotView: View {
    let area: Area
    @State private var image: UIImage?

    init(area: Area) {
        self.area = area
        _image = State(initialValue: MapSnapshots.cached(area.points))
    }

    var body: some View {
        AppColor.bone200
            // Apple's mark sits in this corner and has to stay readable, so the crop is on the right.
            .overlay(alignment: .bottomLeading) {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill().transition(.opacity)
                }
            }
            .clipped()
            .accessibilityHidden(true)
            .task(id: area.points) {
                guard let loaded = await MapSnapshots.shared.snapshot(of: area.points) else { return }
                withAnimation(Motion.fade) { image = loaded }
            }
    }
}
