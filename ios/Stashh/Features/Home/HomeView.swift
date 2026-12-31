//
//  HomeView.swift
//  Stashh
//

import SwiftUI

/// The Places tab: newest saves, near you, your lists, categories and neighbourhoods.
struct HomeView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(AccountStore.self) private var account
    @Environment(AnalysisStore.self) private var analyses
    @Environment(Router.self) private var router

    var body: some View {
        content
            .animation(Motion.soft, value: analyses.running.map(\.id))
            .animation(Motion.soft, value: analyses.failures)
            .sensoryFeedback(.success, trigger: analyses.landings)
            .navigationTitle(Text(.tabDiscover))
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { router.sheet = .profile } label: { ProfileButtonLabel() }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(.profileTitle))
                }
                // A photo is the button; glass around it would be a frame.
                .sharedBackgroundVisibility(account.me?.photoUrl == nil ? .automatic : .hidden)
            }
            .pageBackground()
    }

    @ViewBuilder private var content: some View {
        switch library.phase {
        case .loading:
            HomeSkeleton()
        case .failed(let isOffline):
            LibraryUnavailableView(isOffline: isOffline)
        case .ready where library.isEmpty:
            EmptyLibraryView()
                .safeAreaInset(edge: .top) {
                    if !analyses.isEmpty { AnalysisCards().padding(.top, Spacing.xl) }
                }
        case .ready:
            HomeSections()
        }
    }
}

// MARK: - Sections

private struct HomeSections: View {
    /// Newest saves on home; the section's title opens the rest.
    private static let savedLimit = 6
    private static let areaLimit = 5

    @Environment(LibraryStore.self) private var library
    @Environment(AnalysisStore.self) private var analyses
    @Environment(Router.self) private var router

    var body: some View {
        let index = library.index
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                if !analyses.isEmpty { AnalysisCards() }

                PageSection(title: .homeSavedSpots, onMore: { router.push(.recent) }) {
                    PlaceGrid(places: Array(index.newest.prefix(Self.savedLimit)), entry: .home)
                }

                NearYouSection()

                ListsSection()

                PageSection(title: .homeTypes, isEdgeToEdge: true) {
                    CategoryRail(categories: index.categories) { router.open($0, entry: .home) }
                }

                if !index.neighbourhoods.isEmpty {
                    PageSection(title: .homeNeighbourhoods, onMore: { router.push(.areas) }, isEdgeToEdge: true) {
                        AreaRail(areas: Array(index.neighbourhoods.prefix(Self.areaLimit))) { router.open($0, entry: .home) }
                    }
                }
            }
            .padding(.vertical, Spacing.xl)
        }
        .refreshable { await library.refresh(isAsked: true) }
        .animation(Motion.soft, value: index.newest.map(\.id))
    }
}

/// The nearest places as cards, or the button that asks where the person is: nearest first would
/// otherwise only repeat the newest saves.
private struct NearYouSection: View {
    private static let limit = 8

    @Environment(\.analytics) private var analytics
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    var body: some View {
        if let origin = location.coordinate {
            let nearest = Array(library.places.nearestFirst(to: origin).prefix(Self.limit))
            PageSection(title: .homeNearYou, onMore: { showOnMap(nearest) }, isEdgeToEdge: true) {
                PlaceRail(places: nearest, entry: .home)
            }
        } else {
            PageSection(title: .homeNearYou) { LocationPrompt() }
        }
    }

    private func showOnMap(_ nearest: [Place]) {
        analytics.track(.nearbyMapOpened(placeCount: library.places.count { $0.location != nil }, hasLocation: location.coordinate != nil))
        router.showOnMap(MapRequest(frame: .nearby, cards: nearest.map(\.id)))
    }
}

/// Up to three lists as stacks, the way to the rest, and the button that starts a new one.
private struct ListsSection: View {
    private static let limit = 3

    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let lists = library.lists
        PageSection(title: .homeYourLists, onMore: lists.isEmpty ? nil : { router.push(.library) }) {
            VStack(spacing: Spacing.xl) {
                ForEach(lists.prefix(Self.limit)) { list in
                    ListStackRow(list: list, places: library.index.places(inList: list.id)) {
                        router.open(list, entry: .home)
                    }
                }
                if lists.count > Self.limit {
                    MoreListsRow { router.push(.library) }
                }
                StarterButton(title: .homeCreateList, symbol: "plus") { router.sheet = .newList }
            }
            .animation(Motion.pop, value: lists.map(\.id))
        }
    }
}

// MARK: - LocationPrompt

/// Asks for the person's position, or points to Settings once they have said no.
struct LocationPrompt: View {
    @Environment(LocationStore.self) private var location
    @Environment(\.openURL) private var openURL

    var body: some View {
        if location.status == .denied {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text(.homeLocationOff)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                StarterButton(title: .commonSettings, symbol: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        } else {
            StarterButton(
                title: location.status == .locating ? .homeLocating : .homeUseLocation,
                symbol: "location.fill",
                isBusy: location.status == .locating
            ) {
                Task { _ = await location.request(from: .homePrompt) }
            }
        }
    }
}

// MARK: - ProfileButtonLabel

/// The person's initial; the system's figure until their name is known.
private struct ProfileButtonLabel: View {
    @Environment(AccountStore.self) private var account

    /// As large as the bar's glass buttons.
    private let size: CGFloat = 44

    var body: some View {
        if account.me?.photoUrl != nil {
            AccountAvatar(me: account.me).frame(width: size, height: size).clipShape(.circle)
        } else {
            AccountInitial(me: account.me).font(.headline.weight(.heavy))
        }
    }
}

// MARK: - HomeSkeleton

/// The shape of home while the first library ever loads.
private struct HomeSkeleton: View {
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(spacing: Spacing.xl), GridItem()], spacing: Spacing.section) {
                ForEach(0..<6, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        RoundedRectangle(cornerRadius: Radius.cta)
                            .fill(AppColor.fill)
                            .aspectRatio(1, contentMode: .fit)
                        Capsule().fill(AppColor.fill).frame(width: 110, height: 14)
                        Capsule().fill(AppColor.fill).frame(width: 80, height: 12)
                    }
                }
            }
            .padding(Spacing.gutter)
            .phaseAnimator([1, 0.55]) { view, opacity in
                view.opacity(opacity)
            } animation: { _ in .easeInOut(duration: 0.9) }
        }
        .scrollDisabled(true)
        .accessibilityElement()
        .accessibilityLabel(Text(.commonLoading))
    }
}
