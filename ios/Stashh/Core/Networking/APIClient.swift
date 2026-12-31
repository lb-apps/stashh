//
//  APIClient.swift
//  Stashh
//

import Foundation

// MARK: - APIClient

/// Generic async/await HTTP client for the Stashh backend.
///
/// Responsibilities:
/// - Builds URLRequests from APIEndpoint definitions
/// - Injects the Bearer JWT from AuthManager, except where an endpoint needs no session
/// - Decodes the standard { ok, data, meta, error } envelope
/// - Maps all failures to typed APIError
/// - Configures JSONDecoder with snake_case key strategy once
///
/// Requests are `@concurrent`: a library of hundreds of places is decoded off the main actor,
/// whoever asks for it.
final class APIClient: Sendable {

    // MARK: Dependencies

    private let baseURL: URL
    private let session: URLSession
    let authManager: any AuthTokenProviding

    // MARK: Init

    init(baseURL: URL, authManager: any AuthTokenProviding, session: URLSession = .uncached) {
        self.baseURL = baseURL
        self.session = session
        self.authManager = authManager
    }

    // MARK: Decoder

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            guard let date = BackendDate.parse(raw) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date: \(raw)")
            }
            return date
        }
        return d
    }()

    // MARK: - Request (non-paginated)

    /// Performs a request and decodes the `data` field of the response envelope.
    @concurrent
    func request<T: Decodable>(
        _ endpoint: APIEndpoint,
        as type: T.Type = T.self
    ) async throws(APIError) -> T {
        let urlRequest = try await buildRequest(for: endpoint)
        let responseData = try await perform(urlRequest)
        return try decode(APIResponse<T>.self, from: responseData, endpoint: endpoint).unwrapped()
    }

    // MARK: - Request (paginated)

    /// Performs a request and returns both data and pagination metadata.
    @concurrent
    func requestPaginated<T: Decodable>(
        _ endpoint: APIEndpoint,
        as type: T.Type = T.self
    ) async throws(APIError) -> PaginatedResponse<T> {
        let urlRequest = try await buildRequest(for: endpoint)
        let responseData = try await perform(urlRequest)
        let envelope = try decode(APIResponse<T>.self, from: responseData, endpoint: endpoint)
        let data = try envelope.unwrapped()
        return PaginatedResponse(data: data, pagination: envelope.meta.pagination)
    }

    // MARK: - Request (no body response)

    /// Performs a request that returns no meaningful data (e.g., DELETE).
    @concurrent
    func requestVoid(_ endpoint: APIEndpoint) async throws(APIError) {
        let urlRequest = try await buildRequest(for: endpoint)
        let responseData = try await perform(urlRequest)
        // 204 No Content: nothing to read, and nothing went wrong.
        guard !responseData.isEmpty else { return }
        let envelope = try decode(APIResponse<EmptyDecodable>.self, from: responseData, endpoint: endpoint)
        if !envelope.ok { _ = try envelope.unwrapped() }
    }

    // MARK: - Private Helpers

    private func buildRequest(for endpoint: APIEndpoint) async throws(APIError) -> URLRequest {
        var components = URLComponents(url: baseURL.appendingPathComponent(endpoint.path), resolvingAgainstBaseURL: false)
        if !endpoint.queryItems.isEmpty {
            components?.queryItems = endpoint.queryItems
        }
        guard let url = components?.url else {
            throw APIError.networkError(underlying: URLError(.badURL))
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if endpoint.needsSession {
            do {
                let token = try await authManager.accessToken()
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            } catch let error as URLError {
                // The session is fine; it only could not be refreshed without a connection.
                throw APIError.networkError(underlying: error)
            } catch {
                throw APIError.unauthorized
            }
        }

        if let jpeg = endpoint.jpeg {
            request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
            request.httpBody = jpeg
        } else if let body = endpoint.body {
            do {
                let encoder = JSONEncoder()
                encoder.keyEncodingStrategy = .convertToSnakeCase
                request.httpBody = try encoder.encode(AnyEncodable(body))
            } catch {
                throw APIError.networkError(underlying: error)
            }
        }

        return request
    }

    private func perform(_ request: URLRequest) async throws(APIError) -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.networkError(underlying: URLError(.badServerResponse))
            }
            // Errors carry their code in the envelope; an empty one has only its status.
            if data.isEmpty, !(200..<300).contains(http.statusCode) {
                throw APIError.serverError(statusCode: http.statusCode, message: "Empty response", code: "EMPTY")
            }
            return data
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.networkError(underlying: error)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data, endpoint: APIEndpoint) throws(APIError) -> T {
        do {
            return try Self.decoder.decode(type, from: data)
        } catch {
            throw APIError.decodingError(underlying: error)
        }
    }
}

// MARK: - APIResponse Unwrap Helper

private extension APIResponse {
    func unwrapped() throws(APIError) -> T {
        if ok, let data {
            return data
        }
        if let error {
            throw APIError.from(
                code: error.code,
                message: error.message,
                statusCode: 0,
                details: error.details?.value as? [String: Any]
            )
        }
        throw APIError.serverError(statusCode: 0, message: "Unknown server error", code: "UNKNOWN")
    }
}

// MARK: - BackendDate

/// Postgres and JavaScript timestamps: ISO 8601 with or without a fraction of any length.
enum BackendDate {
    static func parse(_ string: String) -> Date? {
        (try? Date(string, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true).timeZone(separator: .colon)))
            ?? (try? Date(string, strategy: .iso8601))
    }
}

// MARK: - Type Erasure Helpers

private struct EmptyDecodable: Decodable {}

/// Type-erased Encodable wrapper for encoding `any Encodable` values.
private struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init(_ value: any Encodable) {
        _encode = value.encode
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}
