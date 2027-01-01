//
//  SheetContent.swift
//  Stashh
//

import SwiftUI

/// What each of the app's sheets shows.
struct SheetContent: View {
    let route: SheetRoute

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    var body: some View {
        switch route {
        case .place(let id):
            PlaceSheet(placeId: id, isOverMap: router.mapInFront != nil)
        case .newList:
            NavigationStack { ListFormView(mode: .create(placeId: nil)) }
        case .editList(let id):
            NavigationStack { ListFormView(mode: .edit(listId: id)) }
        case .profile:
            ProfileSheet()
        case .premium(let source):
            if let shop = appState.shop {
                PremiumSheet(source: source, model: PaywallModel(shop: shop, account: appState.account, analytics: appState.analytics))
            }
        }
    }
}
