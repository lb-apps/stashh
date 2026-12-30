//
//  SignInRepository.swift
//  Stashh
//

import Foundation

// MARK: - SignInRepositoryProtocol

protocol SignInRepositoryProtocol: Sendable {
    /// Trades a DM link for a token that `AuthManager` turns into a session.
    func redeem(_ link: SignInLink) async throws(APIError) -> SignInToken
}

// MARK: - SignInRepository

struct SignInRepository: SignInRepositoryProtocol, Sendable {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func redeem(_ link: SignInLink) async throws(APIError) -> SignInToken {
        try await client.request(.redeemSignInLink(code: link.code), as: SignInToken.self)
    }
}
