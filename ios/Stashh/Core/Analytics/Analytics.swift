//
//  Analytics.swift
//  Stashh
//

import Foundation
import Mixpanel
import SwiftUI

/// Product analytics. The Supabase user id is the person's id here too, so the app, the web and
/// the DM meet in one profile.
@MainActor
protocol Analytics: AnyObject {
    func track(_ event: AnalyticsEvent)
    /// Names the signed-in person. Another person's id on this device is never merged with theirs.
    func identify(_ userId: String)
    /// Profile fields: the only place personal data goes.
    func setProfile(_ profile: AnalyticsProfile)
    /// After an explicit sign-out: the next person starts with an id of their own.
    func reset()
}

extension EnvironmentValues {
    @Entry var analytics: any Analytics = NoAnalytics()
}
