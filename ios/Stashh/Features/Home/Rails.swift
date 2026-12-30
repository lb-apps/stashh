//
//  Rails.swift
//  Stashh
//

import SwiftUI

// MARK: - CategoryRail

/// Category pills in two rows that scroll together; the first row takes the odd one.
struct CategoryRail: View {
    let categories: [CategoryCount]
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
                                CategoryPill(item: item) { onPick(item) }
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
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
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
            VStack(alignment: .leading, spacing: Spacing.md) {
                AreaSnapshotView(area: area)
                    .frame(height: Self.height)
                    .clipShape(.rounded(Radius.cta))
                    .background {
                        RoundedRectangle(cornerRadius: Radius.cta).fill(AppColor.fill).elevation(.thumb)
                    }
                    .zoomSource(Self.zoomId(area.name), radius: Radius.cta)
                VStack(alignment: .leading, spacing: Spacing.hairline) {
                    Text(area.name).textStyle(.callout).foregroundStyle(AppColor.textPrimary)
                    Text(.commonPlaces(area.count)).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                }
                .lineLimit(1)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - AreaSnapshotView

private struct AreaSnapshotView: View {
    let area: Area

    var body: some View {
        AppColor.fill
            .overlay {
                GeometryReader { geometry in AreaSnapshot(spots: area.spots, size: geometry.size) }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct AreaSnapshot: View {
    let spots: [AreaSpot]
    let size: CGSize
    @State private var image: UIImage?

    init(spots: [AreaSpot], size: CGSize) {
        self.spots = spots
        self.size = size
        _image = State(initialValue: MapSnapshots.cached(spots, size: size))
    }

    var body: some View {
        ZStack {
            if let image { Image(uiImage: image).transition(.opacity) }
        }
        .task(id: spots) {
            guard let loaded = await MapSnapshots.shared.snapshot(of: spots, size: size) else { return }
            withAnimation(Motion.fade) { image = loaded }
        }
    }
}
