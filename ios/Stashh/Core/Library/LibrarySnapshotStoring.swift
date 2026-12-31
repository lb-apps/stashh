//
//  LibrarySnapshotStoring.swift
//  Stashh
//

import Foundation
import os

protocol LibrarySnapshotStoring: Sendable {
    func load(userId: String) async -> LibrarySnapshot?
    func save(_ snapshot: LibrarySnapshot) async
    func clear() async
}
