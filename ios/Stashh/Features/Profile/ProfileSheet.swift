//
//  ProfileSheet.swift
//  Stashh
//

import StoreKit
import SwiftUI

/// The person's card, their plan and credits, the device's settings, and signing out.
struct ProfileSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var isSigningOut = false

    var body: some View {
        NavigationStack {
            List {
                if let me = account.me {
                    Section { IdCard(me: me) }
                        .listRowBackground(Color.clear)
                        .listRowInsets(.init(top: Spacing.lg, leading: 0, bottom: 0, trailing: 0))
                }
                if let billing = account.billing { PlanSection(billing: billing) }
                SettingsSection()
                Section {
                    Link(destination: Instagram.profile) {
                        HStack {
                            Text(.profileFollow)
                            Spacer()
                            Image(systemName: "arrow.up.right").accessibilityHidden(true)
                        }
                    }
                    Button(role: .destructive) { isSigningOut = true } label: {
                        Text(.profileSignOut).foregroundStyle(AppColor.textDanger)
                    }
                        .confirmationDialog(Text(.profileSignOutTitle), isPresented: $isSigningOut, titleVisibility: .visible) {
                            Button(.profileSignOut, role: .destructive, action: signOut)
                        } message: {
                            Text(.profileSignOutBody)
                        }
                }
            }
            .formBackground()
            .navigationTitle(Text(.profileTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton { dismiss() }
            }
        }
        .task { await account.refresh() }
    }

    private func signOut() {
        dismiss()
        Task { await appState.signOut() }
    }
}

// MARK: - IdCard

/// Who you are on Stashh: a slightly crooked dashed card with your numbers on it.
private struct IdCard: View {
    let me: Me
    @Environment(LibraryStore.self) private var library
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Saves in one neighbourhood before the card calls you a regular there.
    private static let regularMinimum = 3

    /// `nil` until Instagram has told Stashh who this is.
    private var name: String? { me.displayName ?? me.instagramUsername.map { "@\($0)" } }

    var body: some View {
        let index = library.index
        VStack(alignment: .leading, spacing: Spacing.section) {
            // On the card's edge the largest text sizes would cover what is under it.
            if typeSize.isAccessibilitySize { sticker }
            HStack(spacing: Spacing.xl) {
                Group {
                    if let initial = name?.trimmingPrefix("@").first {
                        Text(verbatim: String(initial).uppercased())
                    } else {
                        Image(systemName: "person.fill")
                    }
                }
                .textStyle(.title1.weight(.black))
                .foregroundStyle(AppColor.textOnAccent)
                .frame(width: 64, height: 64)
                .background(AppGradient.cobalt.glossy(), in: .circle)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.hairline) {
                    if let name {
                        Text(name).textStyle(.title2.weight(.heavy)).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                    }
                    if me.displayName != nil, let handle = me.instagramUsername {
                        Text(verbatim: "@\(handle)").textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    Text(whereAndSince(city: index.newest.counted(by: \.city).first?.key))
                        .textStyle(.micro)
                        .foregroundStyle(AppColor.textSecondary)
                }
            }
            HStack(spacing: Spacing.md) {
                stat(me.savedCount, .profilePlaces)
                stat(library.lists.count, .profileLists)
                stat(index.cities.count, .profileCities)
            }
        }
        .padding(Spacing.xxl)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.cardLarge)
                .strokeBorder(AppColor.fillStrong, style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
        }
        .overlay(alignment: .topTrailing) {
            if !typeSize.isAccessibilitySize { sticker.offset(x: -Spacing.md, y: -Spacing.xl) }
        }
        .rotationEffect(.degrees(-1.2))
        .padding(.horizontal, Spacing.sm)
        // The tilted corners stay inside the row, which clips.
        .padding(.vertical, Spacing.lg)
    }

    @ViewBuilder private var sticker: some View {
        if let home = library.index.neighbourhoods.first, home.count >= Self.regularMinimum {
            RegularSticker(district: home.name)
        }
    }

    private func whereAndSince(city: String?) -> String {
        let joined = String(localized: .profileJoined(me.createdAt.formatted(.dateTime.month(.wide).year())))
        return [city, joined].compactMap(\.self).joined(separator: " · ")
    }

    private func stat(_ value: Int, _ label: LocalizedStringResource) -> some View {
        VStack(spacing: Spacing.hairline) {
            Text(value, format: .number)
                .textStyle(.numeral)
                .foregroundStyle(AppColor.textPrimary)
                .contentTransition(.numericText())
            Text(label).textStyle(.micro).foregroundStyle(AppColor.textSecondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .background(AppColor.surfaceCard, in: .rounded(Radius.button))
        .accessibilityElement(children: .combine)
    }
}

/// "Kadıköy regular", slapped onto the card.
private struct RegularSticker: View {
    let district: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOn = false

    var body: some View {
        Text(.profileRegular(district))
            .textStyle(.caption.weight(.heavy))
            .foregroundStyle(AppColor.textPrimary)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.xs)
            .background { Capsule().fill(AppColor.acid).elevation(.float) }
            .rotationEffect(.degrees(4))
            .scaleEffect(isOn || reduceMotion ? 1 : 1.6)
            .opacity(isOn ? 1 : 0)
            .onAppear {
                withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.pop).delay(0.35)) { isOn = true }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: isOn)
    }
}

// MARK: - PlanSection

private struct PlanSection: View {
    let billing: BillingStatus
    @Environment(AppState.self) private var appState

    var body: some View {
        Section {
            LabeledContent {
                if let expires = billing.planExpiresAt {
                    Text(.profilePlanUntil(expires.formatted(date: .long, time: .omitted)))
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

/// Where the subscription is changed or cancelled: the App Store's own sheet, or the page of the
/// store it was bought from.
private struct ManageSubscriptionButton: View {
    let billing: BillingStatus
    @Environment(AppState.self) private var appState
    @Environment(\.openURL) private var openURL
    @State private var isShowingAppStore = false
    @State private var webPage: URL?

    var body: some View {
        Group {
            if billing.isFromAppStore {
                Button(.profileManageSubscription) {
                    appState.analytics.track(.subscriptionManageOpened)
                    isShowingAppStore = true
                }
                .manageSubscriptionsSheet(isPresented: $isShowingAppStore)
                .onChange(of: isShowingAppStore) { _, isShowing in
                    if !isShowing { Task { await appState.account.sync() } }
                }
            } else if let webPage {
                Button(.profileManageSubscription) {
                    appState.analytics.track(.subscriptionManageOpened)
                    openURL(webPage)
                }
            }
        }
        .task {
            if !billing.isFromAppStore { webPage = await appState.shop?.managementURL() }
        }
    }
}

private extension Text {
    @MainActor func figure() -> some View {
        textStyle(.numeralCaption.weight(.bold)).foregroundStyle(AppColor.textPrimary).monospacedDigit()
    }
}

// MARK: - SettingsSection

private struct SettingsSection: View {
    @Environment(LocationStore.self) private var location
    @Environment(\.openURL) private var openURL
    @Environment(\.locale) private var locale

    /// The language the app is in, named in itself.
    private var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale(identifier: code).localizedString(forLanguageCode: code)?.capitalized(with: locale) ?? code
    }

    var body: some View {
        Section {
            Button(action: openSettings) {
                LabeledContent {
                    Text(language)
                } label: { Text(.profileLanguage).foregroundStyle(AppColor.textPrimary) }
            }
            LabeledContent {
                switch location.status {
                case .granted, .locating: EmptyView()
                case .unknown: Button(.profileTurnOn) { Task { _ = await location.request(from: .profile) } }
                case .denied: Button(.commonSettings, action: openSettings)
                }
            } label: {
                Text(.profileLocation)
                Text(locationHint)
            }
        } header: { Text(.profileSettings) }
    }

    private var locationHint: LocalizedStringResource {
        switch location.status {
        case .unknown: .profileLocationUnknown
        case .locating: .homeLocating
        case .granted: .profileLocationOn
        case .denied: .profileLocationOff
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }
}
