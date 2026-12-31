//
//  ManageSubscriptionButton.swift
//  Stashh
//

import StoreKit
import SwiftUI

/// Where the subscription is changed or cancelled: the App Store's own sheet, or the page of the
/// store it was bought from.
struct ManageSubscriptionButton: View {
    let billing: BillingStatus
    @Environment(AppState.self) private var appState
    @Environment(\.openURL) private var openURL
    @State private var isShowingAppStore = false
    @State private var webPage: URL?

    var body: some View {
        Group {
            if billing.isFromAppStore {
                Button(.profileManageSubscription, action: showAppStore)
                .manageSubscriptionsSheet(isPresented: $isShowingAppStore)
                .onChange(of: isShowingAppStore) { _, isShowing in
                    if !isShowing { Task { await appState.account.sync() } }
                }
            } else if let webPage {
                Button(.profileManageSubscription) { open(webPage) }
            }
        }
        .task {
            if !billing.isFromAppStore { webPage = await appState.shop?.managementURL() }
        }
    }

    private func showAppStore() {
        appState.analytics.track(.subscriptionManageOpened)
        isShowingAppStore = true
    }

    private func open(_ page: URL) {
        appState.analytics.track(.subscriptionManageOpened)
        openURL(page)
    }
}
