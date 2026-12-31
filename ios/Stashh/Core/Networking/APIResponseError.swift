//
//  APIResponseError.swift
//  Stashh
//

import Foundation

struct APIResponseError: Decodable {
    let code: String
    let message: String
    let details: AnyCodable?
}
