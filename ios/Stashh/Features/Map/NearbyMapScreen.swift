//
//  NearbyMapScreen.swift
//  Stashh
//

import SwiftUI

/// What is within a walk: the places around the person, and a card for each along the bottom. The card in
/// the middle and the map go to a place together.
struct NearbyMapScreen: View {
    /// Between a card reaching the middle and the map leaving for it: a fling is one move.
    private static let turning = Duration.milliseconds(150)

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(Router.self) private var router

    @State private var model = MapViewModel()
    /// In the order they had when the page opened: walking on does not shuffle the cards.
    @State private var ids: [String] = []
    /// The place whose card is in the middle.
    @State private var front: String?
    /// Set once another card than the first has come to the middle.
    @State private var destination: String?
    @State private var hasFramed = false
    @State private var mapBottom: CGFloat = 0
    @State private var railTop: CGFloat?

    private var places: [Place] { ids.compactMap(library.place) }

    /// By the cards, which make way for an open place.
    private var covered: CGFloat {
        guard router.openPlaceId == nil, let railTop else { return 0 }
        return max(0, mapBottom - railTop)
    }

    var body: some View {
        let places = places
        PlacesMap(
            page: .nearby, places: places, model: model, front: front,
            coveredBottom: covered,
            open: { open($0, entry: .mapPin) }
        )
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY + $0.safeAreaInsets.bottom } action: { mapBottom = $0 }
        .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: 0) {
                ShowPersonButton(model: model).padding(Spacing.gutter)
                NearbyRail(places: places, front: $front) { open($0, entry: .nearby) }
                    .padding(.bottom, Spacing.gutter)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { railTop = $0 }
            }
            // The place's sheet is glass: the cards would show through it.
            .opacity(router.openPlaceId == nil ? 1 : 0)
            .animation(Motion.fade, value: router.openPlaceId == nil)
        }
        .navigationTitle(Text(.homeNearYou))
        .navigationBarTitleDisplayMode(.inline)
        // The page says it by itself; the title is for VoiceOver and the back button's menu.
        .toolbar(removing: .title)
        .toolbar {
            if let current = weather.current {
                ToolbarItem(placement: .topBarTrailing) { WeatherButton(weather: current, areaName: weather.areaName) }
            }
        }
        .toolbarVisibility(.hidden, for: .tabBar)
        .onAppear(perform: gather)
        .onChange(of: railTop) { frameOnce() }
        .onChange(of: front) { old, _ in if old != nil { destination = front } }
        .task(id: destination) { await follow() }
    }

    private func gather() {
        guard ids.isEmpty, let here = location.coordinate else { return }
        ids = library.places.nearby(here).map(\.id)
        front = ids.first
    }

    private func open(_ place: Place, entry: AnalyticsEvent.PlaceEntry) {
        front = place.id
        router.open(place, entry: entry)
    }

    /// All of them and the person, once the cards have their place and the map knows what they cover.
    private func frameOnce() {
        guard !hasFramed, railTop != nil else { return }
        hasFramed = true
        model.frame(places.compactMap(\.location) + [location.coordinate].compactMap(\.self), animated: false)
    }

    /// To the place of the card in the middle.
    private func follow() async {
        guard let place = destination.flatMap(library.place)?.location else { return }
        try? await Task.sleep(for: Self.turning)
        // An open place has the map to itself.
        if !Task.isCancelled, router.openPlaceId == nil { model.approach(place) }
    }
}
