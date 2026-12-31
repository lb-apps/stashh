//
//  APIResponse.swift
//  Stashh
//

import Foundation

/// Generic envelope wrapping all backend responses.
/// Backend always returns: { ok, data?, meta, error? }
struct APIResponse<T: Decodable>: Decodable {
    let ok: Bool
    let data: T?
    let meta: APIResponseMeta
    let error: APIResponseError?
}
