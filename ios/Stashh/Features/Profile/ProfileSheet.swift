//
//  ProfileSheet.swift
//  Stashh
//

import StoreKit
import SwiftUI

/// The person over a map of their city, their plan and credits, the device's settings, and signing out.
struct ProfileSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var isSigningOut = false
    @State private var scroll = ProfileScroll()

    var body: some View {
        NavigationStack {
            List {
                if let me = account.me {
                    Section { Identity(me: me) }
                        .listRowBackground(Color.clear)
                        .listRowInsets(.init(top: Spacing.huge, leading: 0, bottom: 0, trailing: 0))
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
            .scrollContentBackground(.hidden)
            .contentMargins(.top, Spacing.lg, for: .scrollContent)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
                scroll.offset = min(offset, CityMap.height)
            }
            .background(alignment: .top) { CityMap(scroll: scroll) }
            .pageBackground()
            // VoiceOver says it; on screen the name is title enough.
            .navigationTitle(Text(.profileTitle))
            .toolbar(removing: .title)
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

// MARK: - CityMap

/// How far the profile is scrolled, on its own so that only the map follows it.
@Observable
private final class ProfileScroll {
    var offset: CGFloat = 0
}

/// The city most of the person's places are in, behind the top of the page and melting into it.
/// It scrolls away with the page and grows when that is pulled down.
private struct CityMap: View {
    let scroll: ProfileScroll
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location

    static let height: CGFloat = 260

    private var center: Coordinate? {
        library.index.cities.first.flatMap { AreaMaps.center(of: $0.points) } ?? location.coordinate
    }

    var body: some View {
        let pulled = max(0, -scroll.offset)
        ZStack {
            if let center { AreaStreets(center: center, sheet: .city).id(center) }
        }
        .frame(height: Self.height + pulled)
        .mask {
            // Gone where the name starts: the map's own words would run through it.
            LinearGradient(
                stops: [.init(color: .black, location: 0.3), .init(color: .clear, location: 0.8)],
                startPoint: .top, endPoint: .bottom
            )
        }
        .offset(y: -max(0, scroll.offset))
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Identity

/// Who you are on Stashh.
private struct Identity: View {
    let me: Me
    @Environment(LibraryStore.self) private var library
    @Environment(\.dynamicTypeSize) private var typeSize

    @ScaledMetric(relativeTo: .title) private var avatar = 96.0

    /// Saves in one neighbourhood before you are called a regular there.
    private static let regularMinimum = 3

    /// `nil` until Instagram has told Stashh who this is.
    private var name: String? { me.displayName ?? me.instagramUsername.map { "@\($0)" } }

    var body: some View {
        // Beside the largest text sizes the picture would leave no room for the name.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xl)) : AnyLayout(HStackLayout(spacing: Spacing.xl))
        layout {
            Group {
                if let initial = name?.trimmingPrefix("@").first {
                    Text(verbatim: String(initial).uppercased())
                } else {
                    Image(systemName: "person.fill")
                }
            }
            .textStyle(.display1)
            .foregroundStyle(AppColor.textOnAccent)
            .frame(width: min(avatar, 128), height: min(avatar, 128))
            .background(AppGradient.cobalt.glossy(), in: .circle)
            .padding(Spacing.xxs)
            .background { Circle().fill(AppColor.white).elevation(.thumb) }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.hairline) {
                sticker.padding(.bottom, Spacing.xs)
                if let name {
                    Text(name).textStyle(.title1.weight(.heavy)).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                if me.displayName != nil, let handle = me.instagramUsername {
                    Text(verbatim: "@\(handle)").textStyle(.body).foregroundStyle(AppColor.textSecondary)
                }
                Text(whereAndSince(city: library.index.newest.counted(by: \.city).first?.key))
                    .textStyle(.caption)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // The sticker lands from outside its frame, and the row clips.
        .padding(Spacing.sm)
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
}

/// "Kadıköy regular", slapped on.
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
                Group {
                    switch location.status {
                    case .granted, .locating: EmptyView()
                    case .unknown: Button(.profileTurnOn) { Task { _ = await location.request(from: .profile) } }
                    case .denied: Button(.commonSettings, action: openSettings)
                    }
                }
                .buttonStyle(.glass)
                .foregroundStyle(AppColor.accent)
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
