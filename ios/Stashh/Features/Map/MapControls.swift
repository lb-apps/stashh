//
//  MapControls.swift
//  Stashh
//

import SwiftUI

/// The filter and "where am I", one above the other.
struct MapControls: View {
    @Bindable var model: MapViewModel

    @State private var isFiltering = false

    private var isFiltered: Bool { model.filters.isActive }

    var body: some View {
        GlassEffectContainer(spacing: Spacing.lg) {
            VStack(spacing: Spacing.lg) {
                MapButton(
                    title: isFiltered ? .filterActive : .filterTitle,
                    symbol: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease",
                    tint: isFiltered ? AppColor.accent : AppColor.textPrimary
                ) { isFiltering = true }
                ShowPersonButton(model: model)
            }
        }
        .sheet(isPresented: $isFiltering) { MapFilterSheet(filters: $model.filters) }
    }
}
