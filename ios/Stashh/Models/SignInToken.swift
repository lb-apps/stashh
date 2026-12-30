//
//  SignInToken.swift
//  Stashh
//

import Foundation

struct SignInToken: Decodable, Sendable {
    let tokenHash: String
}

struct RedeemSignInLinkRequest: Encodable, Sendable {
    let code: String
}
