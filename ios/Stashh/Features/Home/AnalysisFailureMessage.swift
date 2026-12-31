//
//  AnalysisFailureMessage.swift
//  Stashh
//

import SwiftUI

extension AnalysisStore.Failure.Reason {
    var message: LocalizedStringResource {
        switch self {
        case .nothingFound: .analysisNothingFound
        case .isPrivate: .analysisPrivate
        case .temporarilyUnavailable: .analysisUnavailable
        case .unreadable: .analysisUnreadable
        }
    }
}
