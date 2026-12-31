//
//  RecognitionStage.swift
//  Stashh
//

import Foundation

/// What a running analysis is doing, in order.
enum RecognitionStage: String, Codable, Sendable, CaseIterable {
    case fetching, analyzing, matching, saving
}
