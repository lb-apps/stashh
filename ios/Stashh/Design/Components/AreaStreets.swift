//
//  AreaStreets.swift
//  Stashh
//

import SwiftUI

/// A still map, fading in once it is drawn. Fills the frame it is given.
struct AreaStreets: View {
    let center: Coordinate
    let sheet: AreaMaps.Sheet
    @State private var image: UIImage?

    init(center: Coordinate, sheet: AreaMaps.Sheet = .neighbourhood) {
        self.center = center
        self.sheet = sheet
        _image = State(initialValue: AreaMaps.cached(sheet, at: center))
    }

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .accessibilityIgnoresInvertColors()
                        .transition(.opacity)
                }
            }
            .clipped()
            .accessibilityHidden(true)
            .task {
                guard image == nil else { return }
                let drawn = await AreaMaps.shared.map(sheet, at: center)
                withAnimation(Motion.fade) { image = drawn }
            }
    }
}
