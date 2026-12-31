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
                    symbol: location.status == .denied ? "location.slash" : "location.fill",
                    tint: location.coordinate == nil ? AppColor.textPrimary : AppColor.accent,
                    isBusy: location.status == .locating,
                    action: showPerson
                )
            }
        }
    }
}
