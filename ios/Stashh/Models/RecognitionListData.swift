//
//  RecognitionListData.swift
//  Stashh
//

import Foundation

struct RecognitionListData: Decodable, Sendable {
    let items: [RecognitionSummary]
}
