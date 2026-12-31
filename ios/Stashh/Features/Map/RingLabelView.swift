//
//  RingLabelView.swift
//  Stashh
//

import MapKit
import Observation
import SwiftUI

final class RingLabelView: HostingAnnotationView {
    /// About what the capsule takes; the view itself is as wide as any label gets.
    static let drawnSize = CGSize(width: 72, height: 24)

    private let label = Label()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        host(RingLabel(label: label))
        isUserInteractionEnabled = false
        // Under every pin.
        zPriority = .min
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Made in code only") }

    func show(minutes: Int) { label.minutes = minutes }

    @MainActor
    @Observable
    fileprivate final class Label {
        var minutes = 1
    }

    /// How long the walk to a circle around the person is.
    private struct RingLabel: View {
        let label: Label

        var body: some View {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: "figure.walk").imageScale(.small)
                Text(.mapWalkMinutes(label.minutes))
            }
            .textStyle(.numeralCaption)
            .foregroundStyle(AppColor.accent)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background(AppColor.surfaceCard, in: .capsule)
            .elevation(.thumb)
            // The circles do not grow with the text, so larger labels would touch.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            // As wide as any label gets, so the view's size never changes.
            .fixedSize()
            .frame(width: Spacing.hitMin * 3)
            .accessibilityHidden(true)
        }
    }
}
