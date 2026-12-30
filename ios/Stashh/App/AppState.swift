//
//  AppState.swift
//  Stashh
//

import Foundation
import Observation

// MARK: - AppState

/// The app's dependencies, made once and put into the SwiftUI environment by `RootView`.
@Observable
@MainActor
final class AppState {

    // MARK: Session

    let authManager: AuthManager

    // MARK: Repositories

    let placesRepository: any PlacesRepositoryProtocol
    let listsRepository: any ListsRepositoryProtocol
    let recognitionsRepository: any RecognitionsRepositoryProtocol
    let accountRepository: any AccountRepositoryProtocol

    // MARK: Shared state

    let library: LibraryStore
    let account: AccountStore
    let location = LocationStore()
    let router = Router()

    // MARK: Init

    init() {
        let auth = AuthManager(
            supabaseURL: AppConfig.supabaseURL,
            supabaseAnonKey: AppConfig.supabaseAnonKey
        )
        let client = APIClient(baseURL: AppConfig.apiBaseURL, authManager: auth)
        let places = PlacesRepository(client: client)
        let lists = ListsRepository(client: client)
        let account = AccountRepository(client: client)

        authManager = auth
        placesRepository = places
        listsRepository = lists
        recognitionsRepository = RecognitionsRepository(client: client)
        accountRepository = account
        library = LibraryStore(placesRepository: places, listsRepository: lists)
        self.account = AccountStore(repository: account)
    }

    // MARK: - Session

    /// Follows the session for the life of the app: a person's library opens when they sign in and
    /// is wiped when they leave.
    func run() async {
        #if DEBUG
        await authManager.debugAutoSignInIfNeeded()
        #endif
        for await userId in authManager.sessionChanges() {
            if let userId {
                async let library: Void = library.open(userId: userId)
                async let account: Void = account.refresh()
                _ = await (library, account)
            } else {
                router.reset()
                account.clear()
                await library.close()
            }
        }
    }

    /// Back in front: what changed elsewhere (a Reel sent in the DM) shows without a pull.
    func becameActive() async {
        location.resume()
        guard case .signedIn = authManager.state else { return }
        async let library: Void = library.refresh()
        async let account: Void = account.refresh()
        _ = await (library, account)
    }
}
