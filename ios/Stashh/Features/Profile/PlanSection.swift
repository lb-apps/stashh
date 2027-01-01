//
//  PlanSection.swift
//  Stashh
//

import SwiftUI

struct PlanSection: View {
    let billing: BillingStatus
    @Environment(AppState.self) private var appState

    var body: some View {
        Section {
            LabeledContent {
                if let expires = billing.planExpiresAt {
                    Text(.profilePlanUntil(expires.formatted(date: .long, time: .omitted)))
                        // The system's own grey for values is under 4.5:1.
                        .foregroundStyle(AppColor.textSecondary)
                }
            } label: {
                Text(billing.plan == .premium ? .profilePlanPremium : .profilePlanFree).fontWeight(.semibold)
            }
            LabeledContent {
                Text(verbatim: "\(billing.leftToday)/\(billing.dailyLimit)").figure()
            } label: { Text(.profileLeftToday) }
            LabeledContent {
                Text(billing.credits, format: .number).figure()
            } label: { Text(.profileCredits) }
            if billing.plan == .premium {
                if billing.isSubscription { ManageSubscriptionButton(billing: billing) }
            } else if appState.shop != nil {
                Button(.profileSeePremium) { appState.router.sheet = .premium(.profile) }
            }
        } header: { Text(.profilePlan) } footer: {
            if billing.leftToday == 0, let next = billing.nextFreeAt, next > .now {
                Text(.profileNextFree(next.formatted(.relative(presentation: .numeric))))
            }
        }

        let open = billing.tasks.filter { !$0.done && $0.task != nil }
        if !open.isEmpty {
            Section {
                ForEach(open, id: \.self) { status in
                    LabeledContent {
                        Text(.profileTaskCredits(status.credits)).figure()
                    } label: {
                        Text(status.task == .firstList ? .profileTaskFirstList : .profileTaskFirstWebVisit)
                    }
                }
            } header: { Text(.profileEarn) }
        }
    }
}

private extension Text {
    @MainActor func figure() -> some View {
        textStyle(.numeralCaption.weight(.bold)).foregroundStyle(AppColor.textPrimary).monospacedDigit()
    }
}
