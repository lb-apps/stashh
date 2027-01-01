//
//  MainTabView.swift
//  Stashh
//

import SwiftUI

struct MainTabView: View {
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
            Tab(.tabLists, systemImage: "square.stack.fill", value: .lists) {
                BrowseStack(path: $router.listsPath) { ListsScreen() }
            }
            Tab(.tabSearch, systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                BrowseStack(path: $router.searchPath) { SearchScreen() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $router.sheet) { sheet in
            SheetContent(route: sheet)
        }
        .environment(\.zoomNamespace, zoom)
        // An edit that was taken back says so once.
        .alert(for: $library.failure, isCovered: router.sheet != nil)
    }
}
