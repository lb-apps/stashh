//
//  APIError.swift
//  Stashh
//

import Foundation

// MARK: - APIError

/// Typed Swift representation of all backend error codes.
/// Maps the Express backend error codes to specific Swift cases.
enum APIError: Error, Sendable {
    // Auth
    case unauthorized
    case forbidden
    /// The DM link signs nobody in: unknown, or its owner was erased.
    case signInLinkInvalid

    // Resource errors
    case placeNotFound
    case listNotFound
    case listPlaceNotFound
    case recognitionNotFound
    case recognitionResultNotFound

    // Conflict errors
    case placeAlreadySaved
    case placeAlreadyInList
    case listLimitReached
    case recognitionAlreadyCommitted
    case recognitionNotReady

    // Validation
    case validationError(message: String)

    // Limits
    case rateLimited
    /// Today's free analyses are used up and there are no credits left.
    case recognitionQuota(nextFreeAt: Date?)

    // Generic server error
    case serverError(statusCode: Int, message: String, code: String)

    // Network/transport
    case networkError(underlying: any Error)
    case decodingError(underlying: any Error)
}

// MARK: - LocalizedError

extension APIError: LocalizedError {
    /// The device could not reach the backend, so saved places are all there is to show.
    var isOffline: Bool {
        if case .networkError = self { true } else { false }
    }

    /// What the person reads. Backend messages are for developers and never shown.
    var userMessage: LocalizedStringResource {
        switch self {
        case .networkError: .errorNetwork
        case .placeNotFound, .listNotFound, .listPlaceNotFound: .errorNotFound
        default: .errorGeneric
        }
    }

    var errorDescription: String? { String(localized: userMessage) }
}

// MARK: - Factory

extension APIError {
    /// Maps a backend error code string + HTTP status to a typed APIError.
    static func from(code: String, message: String, statusCode: Int, details: [String: Any]? = nil) -> APIError {
        switch code {
        case "UNAUTHORIZED":
            return .unauthorized
        case "FORBIDDEN":
            return .forbidden
        case "SIGN_IN_LINK_INVALID":
            return .signInLinkInvalid
        case "PLACE_NOT_FOUND":
            return .placeNotFound
        case "USER_LIST_NOT_FOUND":
            return .listNotFound
        case "USER_LIST_PLACE_NOT_FOUND":
            return .listPlaceNotFound
        case "RECOGNITION_NOT_FOUND":
            return .recognitionNotFound
        case "RECOGNITION_RESULT_NOT_FOUND":
            return .recognitionResultNotFound
        case "PLACE_ALREADY_SAVED":
            return .placeAlreadySaved
        case "USER_LIST_PLACE_DUPLICATE":
            return .placeAlreadyInList
        case "LIST_LIMIT_REACHED":
            return .listLimitReached
        case "RECOGNITION_ALREADY_COMMITTED":
            return .recognitionAlreadyCommitted
        case "RECOGNITION_NOT_READY":
            return .recognitionNotReady
        case "VALIDATION_ERROR":
            return .validationError(message: message)
        case "RATE_LIMIT":
            return .rateLimited
        case "RECOGNITION_QUOTA":
            return .recognitionQuota(nextFreeAt: (details?["next_free_at"] as? String).flatMap(BackendDate.parse))
        default:
            return .serverError(statusCode: statusCode, message: message, code: code)
        }
    }
}
