//
//  AccountRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol AccountRepositoryProtocol: Sendable {
    func me() async throws(APIError) -> Me
    func setPhoto(jpeg: Data) async throws(APIError) -> Me
    func removePhoto() async throws(APIError) -> Me
    func billing() async throws(APIError) -> BillingStatus
    func syncBilling() async throws(APIError) -> BillingStatus
}
