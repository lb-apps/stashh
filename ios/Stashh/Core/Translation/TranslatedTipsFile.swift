//
//  TranslatedTipsFile.swift
//  Stashh
//

import Foundation
import os

/// The tips already translated, so each is translated once.
actor TranslatedTipsFile {
    struct Content: Codable, Sendable {
        let language: String
        var texts: [String: String]
    }

    private let url: URL

    init(directory: URL) {
        url = directory.appending(path: "tips.json")
    }

    /// Empty when what was kept is in another language.
    func load(language: String) -> [String: String] {
        guard
            let data = try? Data(contentsOf: url),
            let content = try? JSONDecoder().decode(Content.self, from: data), content.language == language
        else { return [:] }
        return content.texts
    }

    func save(_ content: Content) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(content).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            Log.library.error("Tips not kept: \(error.localizedDescription, privacy: .public)")
        }
    }

    func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}
