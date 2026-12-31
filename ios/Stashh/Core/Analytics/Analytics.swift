//
//  Analytics.swift
//  Stashh
//

import Foundation
import Mixpanel
import SwiftUI

// MARK: - Analytics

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

struct AnalyticsProfile: Equatable, Sendable {
    var name: String?
    var instagramUsername: String?
    var createdAt: Date?
    var plan: Plan?
}

// MARK: - MixpanelAnalytics

/// The only code that touches Mixpanel's SDK. Without a token every call does nothing.
///
/// Automatic events and session replay stay off as code, not settings: what is measured is
/// `AnalyticsEvent`, nothing else.
@MainActor
final class MixpanelAnalytics: Analytics {
    /// EU data residency, the project's region.
    private static let server = "https://api-eu.mixpanel.com"

    private let mixpanel: MixpanelInstance?
    /// On every event: a wrong token shows up at once.
    private let environment: String

    init(token: String?, environment: String) {
        self.environment = environment
        mixpanel = token.map {
            Mixpanel.initialize(options: MixpanelOptions(token: $0, trackAutomaticEvents: false, serverURL: Self.server))
        }
    }

    func track(_ event: AnalyticsEvent) {
        // Added to each event, not registered: `reset` wipes registered properties.
        var properties: Properties = ["app_env": environment]
        for (key, value) in event.properties {
            properties[key] = switch value {
            case .text(let text): text
            case .count(let count): count
            case .flag(let flag): flag
            case .amount(let amount): NSDecimalNumber(decimal: amount).doubleValue
            }
        }
        mixpanel?.track(event: event.name, properties: properties)
    }

    func identify(_ userId: String) {
        guard let mixpanel, mixpanel.userId != userId else { return }
        if mixpanel.userId != nil { mixpanel.reset() }
        mixpanel.identify(distinctId: userId)
    }

    func setProfile(_ profile: AnalyticsProfile) {
        // Missing values are left out, so they never blank one that is there.
        var fields: Properties = [:]
        if let name = profile.name { fields["$name"] = name }
        if let username = profile.instagramUsername { fields["instagram_username"] = username }
        if let createdAt = profile.createdAt { fields["$created"] = createdAt }
        if let plan = profile.plan { fields["plan"] = plan.rawValue }
        if !fields.isEmpty { mixpanel?.people.set(properties: fields) }
    }

    func reset() {
        mixpanel?.reset()
    }
}

// MARK: - Environment

/// Measures nothing: previews, tests and views outside the app.
final class NoAnalytics: Analytics {
    nonisolated init() {}
    func track(_ event: AnalyticsEvent) {}
    func identify(_ userId: String) {}
    func setProfile(_ profile: AnalyticsProfile) {}
    func reset() {}
}

extension EnvironmentValues {
    @Entry var analytics: any Analytics = NoAnalytics()
}
