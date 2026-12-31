//
//  AnyEncodable.swift
//  Stashh
//

import Foundation

/// Type-erased Encodable wrapper for encoding `any Encodable` values.
struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init(_ value: any Encodable) {
        _encode = value.encode
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}
