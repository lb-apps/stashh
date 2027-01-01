//
//  SearchScreen.swift
//  Stashh
//

import SwiftUI

/// Search across everything saved, grouped by what matched. Before anything is typed, the
/// categories are a way in.
struct SearchScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var query = ""

    /// How a group arrives and leaves while the person types.
    private var arrival: AnyTransition { reduceMotion ? .opacity : AnyTransition(.blurReplace) }

    var body: some View {
        // Nothing is searched for until something is typed.
        let results = query.allSatisfy(\.isWhitespace) ? nil : SearchResults(query: query, library: library, origin: location.coordinate)
        ScrollView {
            if let results {
                SearchGroups(results: results, query: $query)
            } else {
                PageSection(title: .homeTypes) {
                    CategoryGrid(categories: library.index.categories) { router.open($0, entry: .search) }
                }
                .padding(.vertical, Spacing.xl)
                .transition(arrival)
            }
        }
        // Over the page, not in it: centred in what the keyboard and the bars leave.
        .overlay {
            if results?.isEmpty == true {
                ContentUnavailableView.search(text: query).transition(arrival)
            }
        }
        // Groups come and go, and what stays slides to its new place.
        .animation(Motion.soft, value: results?.shown)
        .announces(results?.spoken, on: results?.shown)
        .navigationTitle(Text(.tabSearch))
        // Said outright: left to itself, the field of a search tab moves between iOS 26 and 27.
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(.searchPrompt))
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .scrollDismissesKeyboard(.immediately)
        .pageBackground()
    }
}
