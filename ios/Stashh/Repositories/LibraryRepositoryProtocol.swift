//
//  LibraryRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol LibraryRepositoryProtocol: Sendable {
    func summary() async throws(APIError) -> Library
}
