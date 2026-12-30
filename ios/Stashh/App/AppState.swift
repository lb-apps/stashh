//
//  AppState.swift
//  Stashh
//

import Foundation
import Observation
import WidgetKit

// MARK: - AppState

/// The app's dependencies, made once and put into the SwiftUI environment by `RootView`.
@Observable
@MainActor
final class AppState {

    let analytics: any Analytics

    // MARK: Session

    let authManager: AuthManager
    let signIn: SignInModel

    // MARK: Repositories

    let placesRepository: any PlacesRepositoryProtocol
    let listsRepository: any ListsRepositoryProtocol
    let recognitionsRepository: any RecognitionsRepositoryProtocol
    let accountRepository: any AccountRepositoryProtocol

    // MARK: Shared state

    let library: LibraryStore
    let analyses: AnalysisStore
    let account: AccountStore
    let location: LocationStore
    let router: Router

    // MARK: Init

    init() {
        let analytics = MixpanelAnalytics(token: AppConfig.mixpanelToken, environment: AppConfig.analyticsEnvironment)
        let auth = AuthManager(
            supabaseURL: AppConfig.supabaseURL,
            supabaseAnonKey: AppConfig.supabaseAnonKey
        )
        let client = APIClient(baseURL: AppConfig.apiBaseURL, authManager: auth)
        let places = PlacesRepository(client: client)
        let lists = ListsRepository(client: client)
        let recognitions = RecognitionsRepository(client: client)
        let account = AccountRepository(client: client)
        let library = LibraryStore(
            placesRepository: places,
            listsRepository: lists,
            snapshots: LibrarySnapshotFile(directory: AppGroup.folder) { WidgetCenter.shared.reloadAllTimelines() },
            analytics: analytics
        )

        self.analytics = analytics
        location = LocationStore(analytics: analytics)
        router = Router(analytics: analytics)
        authManager = auth
        signIn = SignInModel(repository: SignInRepository(client: client), analytics: analytics) {
            try await auth.signIn(tokenHash: $0)
        }
        placesRepository = places
        listsRepository = lists
        recognitionsRepository = recognitions
        accountRepository = account
        self.library = library
        analyses = AnalysisStore(repository: recognitions) { await library.refresh() }
        self.account = AccountStore(repository: account, analytics: analytics)
    }

    // MARK: - Session

    /// Follows the session for the life of the app: a person's library opens when they sign in and
    /// is wiped when they leave, or when someone else's link signs in over them.
    func run() async {
        #if DEBUG
        await authManager.debugAutoSignInIfNeeded()
        #endif
        var person: String?
        for await userId in authManager.sessionChanges() {
            if person != nil {
                router.reset()
                signIn.reset()
                account.clear()
                analyses.clear()
                await library.close()
            }
            person = userId
            guard let userId else { continue }
            analytics.identify(userId)
            // Not awaited: a slow load must not hold back the next change of person.
            Task { await library.open(userId: userId) }
            Task { await account.refresh() }
            analyses.follow()
        }
    }

    /// The person asked to leave. A session that ends by itself keeps their id: they come back.
    func signOut() async {
        analytics.track(.userSignedOut)
        await authManager.signOut()
        analytics.reset()
    }

    /// A link that opened the app: a widget's place, or the DM's sign-in link.
    func open(_ url: URL) async {
        if let link = PlaceLink(url: url) {
            await show(link)
        } else if let link = SignInLink(url: url) {
            await signIn.signIn(with: link)
        }
    }

    /// Shows a widget's place once the library is there: the tap may be what launched the app.
    private func show(_ link: PlaceLink) async {
        let settled = Observations { [library, authManager] in
            library.phase != .loading || authManager.state == .signedOut
        }
        for await isSettled in settled where isSettled { break }
        guard let place = library.place(link.placeId) else { return }
        router.open(place, entry: .widget, from: nil)
    }

    /// Back in front: what changed elsewhere (a Reel sent in the DM) shows without a pull.
    func becameActive() async {
        location.resume()
        guard case .signedIn = authManager.state else { return }
        analyses.follow()
        async let library: Void = library.refresh()
        async let account: Void = account.refresh()
        _ = await (library, account)
    }

    func enteredBackground() {
        location.pause()
        analyses.pause()
    }
}
