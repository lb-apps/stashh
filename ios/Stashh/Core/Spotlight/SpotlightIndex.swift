//
//  SpotlightIndex.swift
//  Stashh
//

import AppIntents
import CoreSpotlight
import os

/// The person's places and lists in the iPhone's own search. Only what changed is sent, a few at a
/// time, so an interrupted round goes on where it stopped.
actor SpotlightIndex {
    private struct Record: Codable {
        var places: [String: String] = [:]
        var lists: [String: String] = [:]
    }

    private static let batch = 12

    private let url = URL.applicationSupportDirectory.appending(path: "spotlight.json")
    private lazy var record = load()

    /// Made for each use, as it may not be shared; the name makes it the same index.
    private nonisolated static func index() -> sending CSSearchableIndex {
        CSSearchableIndex(name: "library", protectionClass: .completeUntilFirstUserAuthentication)
    }

    func update(places: [Place], lists: [PlaceList]) async {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        // Its words are in the app's language, which may have changed.
        let language = Bundle.main.preferredLocalizations.first ?? ""
        let byList = LibraryIndex(places: places)
        do {
            try await sync(
                places.map(PlaceEntity.init), in: \.places,
                fingerprint: { [language, $0.name, $0.subtitle, $0.photo?.absoluteString ?? ""].joined(separator: "|") }
            )
            try await sync(
                lists.map { ListEntity($0, places: byList.places(inList: $0.id)) }, in: \.lists,
                fingerprint: { [language, $0.name, $0.photo?.absoluteString ?? ""].joined(separator: "|") }
            )
        } catch is CancellationError {
            // They left; `clear` follows.
        } catch {
            Log.library.error("Spotlight not updated: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// For the next person on this device, and when the system asks for everything again.
    func clear() async {
        record = Record()
        try? FileManager.default.removeItem(at: url)
        try? await Self.index().deleteAppEntities(ofType: PlaceEntity.self)
        try? await Self.index().deleteAppEntities(ofType: ListEntity.self)
    }

    private func sync<Entity: PhotographedEntity>(
        _ entities: [Entity],
        in kind: WritableKeyPath<Record, [String: String]>,
        fingerprint: (Entity) -> String
    ) async throws {
        let current = Dictionary(entities.map { ($0.id, fingerprint($0)) }, uniquingKeysWith: { first, _ in first })
        let changes = SpotlightChanges(indexed: record[keyPath: kind], current: current)
        if !changes.gone.isEmpty {
            try await Self.index().deleteAppEntities(identifiedBy: Array(changes.gone), ofType: Entity.self)
            for id in changes.gone { record[keyPath: kind][id] = nil }
            save()
        }
        let changed = entities.filter { changes.changed.contains($0.id) }
        for start in stride(from: 0, to: changed.count, by: Self.batch) {
            try Task.checkCancellation()
            let batch = await changed[start..<min(start + Self.batch, changed.count)].withThumbnails()
            try Task.checkCancellation()
            try await Self.index().indexAppEntities(batch)
            for entity in batch { record[keyPath: kind][entity.id] = current[entity.id] }
            save()
        }
    }

    // MARK: What was sent

    private func load() -> Record {
        guard let data = try? Data(contentsOf: url) else { return Record() }
        return (try? JSONDecoder().decode(Record.self, from: data)) ?? Record()
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(record).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            Log.library.error("Spotlight's record not kept: \(error.localizedDescription, privacy: .public)")
        }
    }
}
