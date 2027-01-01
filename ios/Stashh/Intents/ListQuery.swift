//
//  ListQuery.swift
//  Stashh
//

import AppIntents

struct ListQuery: EntityStringQuery {
    @Dependency private var app: AppState

    func entities(for identifiers: [ListEntity.ID]) async throws -> [ListEntity] {
        let wanted = Set(identifiers)
        return await all().filter { wanted.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [ListEntity] {
        await all().filter { $0.name.isNamed(like: string) }.withThumbnails()
    }

    func suggestedEntities() async throws -> [ListEntity] { await all().withThumbnails() }

    @MainActor
    private func all() async -> [ListEntity] {
        let library = await app.openLibrary()
        return library.lists.map { ListEntity($0, places: library.index.places(inList: $0.id)) }
    }
}
