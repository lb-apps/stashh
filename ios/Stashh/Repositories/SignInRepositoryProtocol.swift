//
//  SignInRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol SignInRepositoryProtocol: Sendable {
    /// Trades a DM link for a token that `AuthManager` turns into a session.
    func redeem(_ link: SignInLink) async throws(APIError) -> SignInToken
}
