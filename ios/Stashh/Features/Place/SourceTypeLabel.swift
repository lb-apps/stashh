//
//  SourceTypeLabel.swift
//  Stashh
//

import SwiftUI

extension SourceType {
    var label: LocalizedStringResource {
        switch self {
        case .reel: .placeSourceReel
        case .post: .placeSourcePost
        case .story: .placeSourceStory
        case .tiktok: .placeSourceTiktok
        }
    }
}
