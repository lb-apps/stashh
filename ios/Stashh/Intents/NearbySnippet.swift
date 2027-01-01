//
//  NearbySnippet.swift
//  Stashh
//

import AppIntents
import SwiftUI

/// The nearest places over whatever the person was doing. It lies on the system's own glass, light or
/// dark, so its words are in the system's colours.
struct NearbySnippet: View {
    let rows: [NearbySnippetRow]

    private static let photoSide: CGFloat = 56

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ForEach(rows) { row in
                HStack(spacing: Spacing.lg) {
                    Button(intent: OpenPlaceIntent(PlaceEntity(row.place))) {
                        HStack(spacing: Spacing.lg) {
                            photo(row).frame(width: Self.photoSide, height: Self.photoSide).clipShape(.rounded(Radius.button))
                            VStack(alignment: .leading, spacing: Spacing.hairline) {
                                Text(row.place.name).font(.headline).foregroundStyle(.primary).lineLimit(2)
                                Text(detail(row)).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .contentShape(.rect)
                    }
                    .accessibilityInputLabels([Text(row.place.name)])
                    visited(row)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Spacing.xl)
    }

    @ViewBuilder private func photo(_ row: NearbySnippetRow) -> some View {
        if let photo = row.photo {
            Image(uiImage: photo).resizable().scaledToFill().accessibilityHidden(true)
        } else {
            CategoryArt(category: row.place.categoryGroup, glyphSize: Spacing.section).accessibilityHidden(true)
        }
    }

    private func visited(_ row: NearbySnippetRow) -> some View {
        let isVisited = row.place.visitedAt != nil
        return Button(intent: SetVisitedIntent(PlaceEntity(row.place), isVisited: !isVisited)) {
            Image(systemName: isVisited ? "checkmark.circle.fill" : "checkmark.circle")
                .font(.title2)
                .foregroundStyle(isVisited ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: Spacing.hitMin, height: Spacing.hitMin)
                .contentShape(.rect)
        }
        .accessibilityLabel(Text(.placeBeenThere))
        .accessibilityAddTraits(isVisited ? .isSelected : [])
    }

    private func detail(_ row: NearbySnippetRow) -> String {
        [
            row.distance,
            row.place.isOpen().map { String(localized: $0 ? .placeOpen : .placeClosed) } ?? String(localized: row.place.categoryGroup.label),
        ].compactMap(\.self).joined(separator: " · ")
    }
}
