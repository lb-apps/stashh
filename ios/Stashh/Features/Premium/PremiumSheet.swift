//
//  PremiumSheet.swift
//  Stashh
//

import SwiftUI

/// The paywall: the headline inside a slowly turning arc of the person's own places, what Premium
/// gives, yearly and monthly, one button. After the purchase the same sheet says welcome.
struct PremiumSheet: View {
    let source: AnalyticsEvent.PaywallSource

    @Environment(LibraryStore.self) private var library
    @Environment(AccountStore.self) private var account
    @Environment(\.analytics) private var analytics
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: PaywallModel

    init(source: AnalyticsEvent.PaywallSource, model: PaywallModel) {
        self.source = source
        _model = State(initialValue: model)
    }

    private var isDone: Bool { model.activity == .done }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.section) {
                    PlacesWheel(photos: library.index.withPhoto) {
                        PaywallHeadline(isDone: isDone, dailyLimit: account.billing?.planLimits.premium)
                    }
                    if !isDone, let limits = account.billing?.planLimits {
                        PremiumChecklist(items: [.premiumMore(limits.free, limits.premium), .premiumFair, .premiumCancel])
                            .transition(.opacity)
                        PlanPicker(model: model)
                            .padding(.horizontal, Spacing.gutter)
                            .transition(.opacity)
                    }
                }
                .padding(.bottom, Spacing.section)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaBar(edge: .bottom) { PaywallFooter(model: model, close: { dismiss() }) }
            .navigationTitle(Text(.profilePlanPremium))
            .toolbarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
            .pageBackground()
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.soft), value: model.activity)
        .animation(Motion.fade, value: model.notice)
        .sensoryFeedback(.success, trigger: isDone) { _, isDone in isDone }
        .sensoryFeedback(.selection, trigger: model.period)
        // A purchase under way is not something to swipe off by accident.
        .interactiveDismissDisabled(model.activity == .buying)
        .task { await model.load() }
        .onAppear { analytics.track(.paywallViewed(source)) }
    }
}
