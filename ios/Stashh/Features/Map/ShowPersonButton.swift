//
//  ShowPersonButton.swift
//  Stashh
//

import SwiftUI

/// "Where am I": takes the map to the person, and asks for their position first if need be.
struct ShowPersonButton: View {
    let model: MapViewModel

    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    private var symbol: String {
        if location.status == .denied { return "location.slash" }
        return location.coordinate == nil ? "location" : "location.fill"
    }

    var body: some View {
        MapButton(
            title: .mapRecenter,
            symbol: symbol,
            tint: location.coordinate == nil ? AppColor.textPrimary : AppColor.accent,
            isBusy: location.status == .locating,
            action: showPerson
        )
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
