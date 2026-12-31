//
//  LibrarySnapshotFile.swift
//  Stashh
//

import Foundation
import os

/// One file, written off the main actor and protected until the first unlock.
actor LibrarySnapshotFile: LibrarySnapshotStoring {
    private let url: URL
    private let onChange: @Sendable () -> Void

    /// `onChange` is called when what is on disk is no longer what it was.
    init(directory: URL, onChange: @escaping @Sendable () -> Void = {}) {
        url = directory.appending(path: "library.json")
        self.onChange = onChange
    }

    /// `nil` when there is none, it belongs to someone else, or an older version wrote it differently.
    func load(userId: String) -> LibrarySnapshot? {
        guard let snapshot = latest(), snapshot.userId == userId else { return nil }
        return snapshot
    }

    /// Whoever's it is: signing out removes the file, so it is always the person signed in.
    func latest() -> LibrarySnapshot? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LibrarySnapshot.self, from: data)
    }

    func save(_ snapshot: LibrarySnapshot) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            onChange()
        } catch {
            Log.library.error("Snapshot not saved: \(error.localizedDescription, privacy: .public)")
        }
    }

    func clear() {
        try? FileManager.default.removeItem(at: url)
        onChange()
    }
}
