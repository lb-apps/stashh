//
//  BrowseStack.swift
//  Stashh
//

import SwiftUI

/// A tab's stack and the pages it can push.
struct BrowseStack<Root: View>: View {
    @Binding var path: [Route]
    @ViewBuilder let root: Root

    var body: some View {
        NavigationStack(path: $path) {
            root.navigationDestination(for: Route.self) { route in
                switch route {
                case .recent: RecentScreen()
                case .nearby: NearbyMapScreen()
                case .areas: AreasScreen()
                case .list(let id): ListScreen(listId: id)
                case .category(let category): CategoryScreen(category: category)
                case .area(let name): AreaScreen(name: name).zooms(from: AreaTile.zoomId(name))
                }
            }
        }
    }
}
