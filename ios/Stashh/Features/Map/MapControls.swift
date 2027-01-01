//
//  MapControls.swift
//  Stashh
//

import SwiftUI

/// The filter and "where am I", one above the other.
struct MapControls: View {
    let isFiltered: Bool
    let openFilter: () -> Void
    let showPerson: () -> Void

    @Environment(LocationStore.self) private var location

    private var locationSymbol: String {
        if location.status == .denied { return "location.slash" }
        return location.coordinate == nil ? "location" : "location.fill"
    }

    var body: some View {
        GlassEffectContainer(spacing: Spacing.lg) {
            VStack(spacing: Spacing.lg) {
                MapButton(
                    title: isFiltered ? .filterActive : .filterTitle,
                    symbol: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease",
                    tint: isFiltered ? AppColor.accent : AppColor.textPrimary,
                    action: openFilter
                )
                MapButton(
                    title: .mapRecenter,
                    symbol: locationSymbol,
                    tint: location.coordinate == nil ? AppColor.textPrimary : AppColor.accent,
                    isBusy: location.status == .locating,
                    action: showPerson
                )
            }
        }
    }
}
