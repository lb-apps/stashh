//
//  NoAnalytics.swift
//  Stashh
//

import Foundation
import Mixpanel
import SwiftUI

/// Measures nothing: previews, tests and views outside the app.
final class NoAnalytics: Analytics {
    nonisolated init() {}
    func track(_ event: AnalyticsEvent) {}
    func identify(_ userId: String) {}
    func setProfile(_ profile: AnalyticsProfile) {}
    func reset() {}
}
