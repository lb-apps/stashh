//
//  MapPinView.swift
//  Stashh
//

import SwiftUI

/// A place on the map: its category's disc in a white ring, with its name and category beside it where
/// there is room. The selected one grows and says its name below.
struct MapPinView: View {
    let category: PlaceCategory
    var name: String?
    var isSelected = false
    /// The side its name is written on.
    var nameSide: HorizontalEdge?
    /// Pins shrink toward a whole city, so they do not pile into one blot.
    var scale: CGFloat = 1

    private static let disc: CGFloat = 44
    private static let ring: CGFloat = 3
    private static let selectedScale: CGFloat = 1.27
    /// At full scale.
    static let diameter = disc + 2 * ring

    /// About what the selected one covers, its name below included.
    static func chosenFrame(around center: CGPoint, nameWidth: CGFloat) -> CGRect {
        let radius = diameter * selectedScale / 2
        let halfWidth = max(radius, nameWidth / 2 + Spacing.sm)
        return CGRect(x: center.x - halfWidth, y: center.y - radius, width: 2 * halfWidth, height: 2 * radius + Spacing.section)
    }

    var body: some View {
        CategoryGlyph(category: category, size: 20)
            .frame(width: Self.disc, height: Self.disc)
            .background(AppColor.pin(category), in: .circle)
            .padding(Self.ring)
            .background { Circle().fill(AppColor.white).elevation(.pin) }
            .overlay {
                if isSelected { Circle().stroke(AppColor.accent, lineWidth: Self.ring) }
            }
            .scaleEffect(isSelected ? Self.selectedScale : scale)
            .overlay {
                if let nameSide, !isSelected, let name {
                    MapPlaceName(name: name, category: category, side: nameSide)
                        // As wide as a name on each side of the disc would be, so both sides mirror each other.
                        .frame(
                            width: Self.diameter * scale + 2 * (MapPlaceName.gap + MapPlaceName.maxWidth),
                            alignment: nameSide == .leading ? .leading : .trailing
                        )
                        .id(nameSide)
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottom) {
                if isSelected, let name {
                    PinLabel(name: name)
                        .offset(y: Spacing.sectionLarge)
                        .transition(.scale(scale: Motion.enterScale, anchor: .top).combined(with: .opacity))
                }
            }
    }
}
