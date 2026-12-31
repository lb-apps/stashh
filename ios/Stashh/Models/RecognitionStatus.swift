//
//  RecognitionStatus.swift
//  Stashh
//

import Foundation

enum RecognitionStatus: String, Codable, Sendable {
    case queued, processing, completed, committed, cancelled, failed, expired

    var isSettled: Bool { self != .queued && self != .processing }
}
