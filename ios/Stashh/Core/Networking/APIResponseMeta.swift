//
//  APIResponseMeta.swift
//  Stashh
//

import Foundation

struct APIResponseMeta: Decodable {
    let requestId: String
    let pagination: PaginationMeta?
}
