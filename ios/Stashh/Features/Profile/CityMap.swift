//
//  CityMap.swift
//  Stashh
//

import SwiftUI

/// The city most of the person's places are in, behind the top of the page and melting into it.
/// It scrolls away with the page and grows when that is pulled down.
struct CityMap: View {
    let scroll: PageScroll
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location

    static let height: CGFloat = 260

    private var center: Coordinate? {
        library.index.cities.first.flatMap { AreaMaps.center(of: $0.points) } ?? location.coordinate
    }

    var body: some View {
        let pulled = max(0, -scroll.offset)
        ZStack {
            if let center { AreaStreets(center: center, sheet: .city).id(center) }
        }
        .frame(height: Self.height + pulled)
        .mask {
            // Gone where the name starts: the map's own words would run through it.
            LinearGradient(
                stops: [.init(color: .black, location: 0.3), .init(color: .clear, location: 0.8)],
                startPoint: .top, endPoint: .bottom
            )
        }
        .offset(y: -max(0, scroll.offset))
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
