//
//  PlaceSheet.swift
//  Stashh
//

import SwiftUI

/// A saved place. It closes by itself when the place leaves the library.
struct PlaceSheet: View {
    let placeId: String
    /// Over the map the sheet opens halfway, so the pin stays in sight.
    let startsHalfway: Bool

    @Environment(AppState.self) private var appState
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var router = router
        Group {
            if let place = library.place(placeId) {
                PlaceDetail(place: place, repository: appState.placesRepository)
                    // The next place starts afresh, or it would show this one's photos and take its note.
                    .id(placeId)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .presentationDetents(startsHalfway ? [.medium, .large] : [.large], selection: $router.placeDetent)
        .presentationDragIndicator(startsHalfway ? .visible : .hidden)
        .presentationBackgroundInteraction(startsHalfway ? .enabled(upThrough: .medium) : .disabled)
        .presentationContentInteraction(.scrolls)
    }
}

// MARK: - PlaceDetail

private struct PlaceDetail: View {
    let place: Place

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var model: PlaceViewModel
    @State private var isPickingList = false
    @State private var isTitleHidden = true

    init(place: Place, repository: any PlacesRepositoryProtocol) {
        self.place = place
        _model = State(initialValue: PlaceViewModel(place: place, repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.section) {
                    PlaceHeader(place: place)
                    PlaceStatus(place: place)
                    PlaceActions(place: place, onSave: { isPickingList = true })
                    PhotoStrip(place: place, model: model)
                    HoursSection(place: place)
                    TipsSection(tips: place.recommendations)
                    if let source = place.source { SourceCard(source: source, category: place.categoryGroup) }
                    NoteField(place: place)
                    VisitToggle(place: place)
                    RemoveButton(place: place)
                }
                .padding(.bottom, Spacing.sectionLarge)
                .groupBoxStyle(.rounded)
            }
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top < 90 } action: { _, hidden in
                withAnimation(Motion.fade) { isTitleHidden = hidden }
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(place.name)
                        .textStyle(.label)
                        .lineLimit(1)
                        .opacity(isTitleHidden ? 0 : 1)
                        // The page's own title says it already.
                        .accessibilityHidden(isTitleHidden)
                }
                CloseButton { dismiss() }
            }
            .toolbarTitleDisplayMode(.inline)
        }
        .task { await model.loadMorePhotos() }
        .sheet(isPresented: $isPickingList) { ListPickerSheet(placeId: place.id) }
    }
}
