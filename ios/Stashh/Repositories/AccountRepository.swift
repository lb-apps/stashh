//
//  AccountRepository.swift
//  Stashh
//

import Foundation

// MARK: - AccountRepositoryProtocol

protocol AccountRepositoryProtocol: Sendable {
    func me() async throws(APIError) -> Me
    func setPhoto(jpeg: Data) async throws(APIError) -> Me
    func removePhoto() async throws(APIError) -> Me
    func billing() async throws(APIError) -> BillingStatus
    func syncBilling() async throws(APIError) -> BillingStatus
}

// MARK: - AccountRepository

struct AccountRepository: AccountRepositoryProtocol, Sendable {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func me() async throws(APIError) -> Me {
        try await client.request(.me(), as: Me.self)
    }

    func setPhoto(jpeg: Data) async throws(APIError) -> Me {
        try await client.request(.setPhoto(jpeg: jpeg), as: Me.self)
    }

    func removePhoto() async throws(APIError) -> Me {
        try await client.request(.removePhoto(), as: Me.self)
    }

    func billing() async throws(APIError) -> BillingStatus {
        try await client.request(.billing(), as: BillingStatus.self)
    }

    /// After a purchase: the backend re-reads RevenueCat and writes the plan.
    func syncBilling() async throws(APIError) -> BillingStatus {
        try await client.request(.syncBilling(), as: BillingStatus.self)
    }
}
