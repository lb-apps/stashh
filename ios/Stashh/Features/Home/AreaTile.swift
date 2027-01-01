//
//  AreaTile.swift
//  Stashh
//

import SwiftUI

/// A neighbourhood or a city: a square of its streets, with its name and how much is saved there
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
                .aspectRatio(1, contentMode: .fit)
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
        .accessibilityInputLabels([Text(area.name)])
    }
}
