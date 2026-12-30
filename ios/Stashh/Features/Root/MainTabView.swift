//
//  MainTabView.swift
//  Stashh
//

import SwiftUI

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(LibraryStore.self) private var library
    @Namespace private var zoom

    var body: some View {
        @Bindable var router = router
        @Bindable var library = library

        TabView(selection: $router.tab) {
            Tab(.tabDiscover, systemImage: "binoculars.fill", value: .discover) {
                BrowseStack(path: $router.discoverPath) { HomeView() }
            }
            Tab(.tabMap, systemImage: "map.fill", value: .map) {
                MapScreen()
            }
            Tab(.tabSearch, systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                BrowseStack(path: $router.searchPath) { SearchScreen() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $router.sheet) { sheet in
            sheetContent(sheet)
        }
        .environment(\.zoomNamespace, zoom)
        // An edit that was taken back says so once.
        .alert(
            Text(library.failure?.userMessage ?? .errorGeneric),
            isPresented: Binding(get: { library.failure != nil }, set: { if !$0 { library.failure = nil } })
        ) {
            Button(.commonDone) {}
        }
        .sensoryFeedback(.error, trigger: library.failure != nil) { _, failed in failed }
    }

    @ViewBuilder private func sheetContent(_ sheet: SheetRoute) -> some View {
        switch sheet {
        case .place(let id, let zoomId):
            PlaceSheet(placeId: id, isOverMap: router.tab == .map)
                .zooms(from: zoomId)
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

/// A tab's stack and the pages it can push.
struct BrowseStack<Root: View>: View {
    @Binding var path: [Route]
    @ViewBuilder let root: Root

    var body: some View {
        NavigationStack(path: $path) {
            root.navigationDestination(for: Route.self) { route in
                switch route {
                case .library: LibraryScreen()
                case .recent: RecentScreen()
                case .areas: AreasScreen()
                case .list(let id): ListScreen(listId: id)
                case .category(let category): CategoryScreen(category: category)
                case .area(let name): AreaScreen(name: name).zooms(from: AreaTile.zoomId(name))
                }
            }
        }
    }
}
