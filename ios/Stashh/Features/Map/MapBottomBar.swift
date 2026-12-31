//
//  MapBottomBar.swift
//  Stashh
//

import SwiftUI

/// What lies along the bottom of the map: its buttons, and the cards of the nearest places.
struct MapBottomBar: View {
    @Bindable var model: MapViewModel
    let nearby: [Place]
    /// Where the cards start, for the map to keep clear of them.
    @Binding var railTop: CGFloat?

    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isFiltering = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom) {
                if !nearby.isEmpty {
                    MapButton(title: .commonClose, symbol: "xmark", action: closeNearby)
                        .transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
                }
                Spacer()
                MapControls(isFiltered: model.filters.isActive, openFilter: openFilter, showPerson: showPerson)
            }
            .padding(Spacing.gutter)
            if !nearby.isEmpty {
                NearbyRail(places: nearby, front: $model.front, open: open)
                    .padding(.bottom, Spacing.gutter)
                    // The place's sheet is glass: the cards would show through it.
                    .opacity(router.openPlaceId == nil ? 1 : 0)
                    .animation(Motion.fade, value: router.openPlaceId == nil)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { railTop = $0 }
                    .onDisappear { railTop = nil }
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $isFiltering) { MapFilterSheet(filters: $model.filters) }
    }

    private func closeNearby() {
        model.browse([])
    }

    private func openFilter() {
        // The filter is about the whole map again.
        model.browse([])
        isFiltering = true
    }

    private func open(_ place: Place) {
        model.front = place.id
        router.open(place, entry: .nearby)
    }

    private func showPerson() {
        Task {
            if location.coordinate == nil {
                guard await location.request(from: .map) else { return }
            }
            guard let coordinate = location.coordinate else {
                // The first fix is on its way; the map goes there when it comes.
                router.mapRequest = MapRequest(frame: .nearby, filters: model.filters)
                return
            }
            model.focus(on: coordinate)
        }
    }
}
