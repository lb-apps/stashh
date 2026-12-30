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
                    PlacesWheel(photos: library.places.filter { $0.thumbnailUrl != nil }) { headline }
                    if !isDone, let limits = account.billing?.planLimits {
                        Checklist(items: [.premiumMore(limits.free, limits.premium), .premiumFair, .premiumCancel])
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

    private var headline: some View {
        VStack(spacing: Spacing.sm) {
            Text(isDone ? .premiumWelcome : .premiumHeadline)
                .textStyle(.title2.weight(.bold))
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .overlay { if isDone { Confetti() } }
            if isDone, let limits = account.billing?.planLimits {
                Text(.premiumWelcomeBody(limits.premium))
                    .textStyle(.bodyLarge)
                    .foregroundStyle(AppColor.textSecondary)
                    .transition(.opacity)
            }
        }
        .contentTransition(.opacity)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Checklist

private struct Checklist: View {
    let items: [LocalizedStringResource]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(items, id: \.key) { item in
                Label { Text(item).textStyle(.body).foregroundStyle(AppColor.textPrimary) } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(AppColor.white, AppGradient.cobalt)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, Spacing.gutter)
    }
}

// MARK: - PlanPicker

/// Yearly and monthly as two cards. A native picker has no room for a price and what it saves.
private struct PlanPicker: View {
    let model: PaywallModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.section))
            : AnyLayout(HStackLayout(spacing: Spacing.lg))
        layout {
            ForEach(PremiumPeriod.allCases) { period in
                PlanCard(period: period, offers: model.offers, isChosen: model.period == period) { model.choose(period) }
            }
        }
        // Room for the saving on the yearly card's top edge.
        .padding(.top, Spacing.lg)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(.premiumPeriod))
    }
}

private struct PlanCard: View {
    let period: PremiumPeriod
    let offers: PremiumOffers?
    let isChosen: Bool
    let choose: () -> Void

    private var saving: Double? { period == .yearly ? offers?.yearlySaving : nil }

    var body: some View {
        Button(action: choose) {
            VStack(spacing: Spacing.sm) {
                Text(period == .yearly ? .premiumYearly : .premiumMonthly)
                    .textStyle(.label)
                VStack(spacing: Spacing.hairline) {
                    // While the prices load the card keeps its size.
                    Text(offers?[period].displayPrice ?? "₺000,00").textStyle(.headline)
                    Text(detail).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                }
                .monospacedDigit()
                .redacted(reason: offers == nil ? .placeholder : [])
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(AppColor.textPrimary)
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.section)
            .padding(.bottom, Spacing.xl)
            .frame(maxWidth: .infinity)
            .background { card }
            .overlay(alignment: .topTrailing) {
                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isChosen ? AppColor.accent : AppColor.fillStrong)
                    .contentTransition(.symbolEffect(.replace))
                    .padding(Spacing.md)
            }
            .overlay(alignment: .top) {
                if let saving {
                    Text(.premiumSave(saving.formatted(.percent.precision(.fractionLength(0)))))
                        .textStyle(.caption.weight(.bold))
                        .foregroundStyle(AppColor.textOnAccent)
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.hairline)
                        .background(AppGradient.cobalt, in: .capsule)
                        // Sits across the edge, half out of the card.
                        .visualEffect { badge, geometry in badge.offset(y: -geometry.size.height / 2) }
                }
            }
        }
        .buttonStyle(.pressable)
        .animation(Motion.pop, value: isChosen)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    /// Both are white: the chosen one stands up, the other is only outlined.
    private var card: some View {
        RoundedRectangle(cornerRadius: Radius.cardLarge)
            .fill(AppColor.surfaceCard)
            .elevation(.card, isOn: isChosen)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.cardLarge)
                    .strokeBorder(isChosen ? AppColor.accent : AppColor.fillStrong, lineWidth: Spacing.hairline)
            }
    }

    private var detail: LocalizedStringResource {
        guard let offers, period == .yearly else { return .premiumBilledMonthly }
        return .premiumPerMonth(offers.yearly.displayPricePerMonth)
    }
}

// MARK: - PaywallFooter

/// The one button, what it charges, and the ways out Apple asks for: terms, privacy, restore.
private struct PaywallFooter: View {
    let model: PaywallModel
    let close: () -> Void

    var body: some View {
        VStack(spacing: Spacing.lg) {
            if let notice = model.notice {
                Text(text(notice))
                    .textStyle(.caption.weight(.semibold))
                    .foregroundStyle(isProblem(notice) ? AppColor.textDanger : AppColor.textPrimary)
                    .transition(.opacity)
            }
            Button(action: act) {
                Text(title)
                    .textStyle(.label)
                    .opacity(isWorking ? 0 : 1)
                    .frame(maxWidth: .infinity)
                    // Over the label, so the button keeps its height.
                    .overlay { if isWorking { ProgressView().controlSize(.regular).tint(AppColor.textOnAccent) } }
            }
            .buttonStyle(.glassProminent)
            .controlSize(.extraLarge)
            // Not disabled while it works: that would grey the spinner out. `act` ignores the tap.
            .accessibilityLabel(Text(isWorking ? .commonLoading : title))

            if model.activity != .done {
                VStack(spacing: 0) {
                    if let offers = model.offers { Text(terms(offers)) }
                    links
                }
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
                .transition(.opacity)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Spacing.gutter)
        .padding(.top, Spacing.sm)
        .padding(.bottom, model.activity == .done ? Spacing.xl : 0)
    }

    private var links: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.xl) { linkItems }
            VStack(spacing: 0) { linkItems }
        }
        .underline()
        .buttonStyle(.plain)
    }

    @ViewBuilder private var linkItems: some View {
        Link(destination: LegalPage.terms) { linkLabel(.premiumTerms) }
        Link(destination: LegalPage.privacy) { linkLabel(.premiumPrivacy) }
        Button { Task { await model.restore() } } label: { linkLabel(.premiumRestore) }
    }

    private func linkLabel(_ title: LocalizedStringResource) -> some View {
        Text(title).lineLimit(1).frame(minHeight: Spacing.hitMin).contentShape(.rect)
    }

    // MARK: Words

    private var isWorking: Bool { [.loading, .buying, .restoring].contains(model.activity) }

    private var title: LocalizedStringResource {
        if model.activity == .done { return .premiumBackToMap }
        return model.notice == .offersUnavailable ? .commonRetry : .premiumGet
    }

    private func act() {
        switch model.activity {
        case .done: close()
        case .idle: Task { if model.offers == nil { await model.load() } else { await model.buy() } }
        case .loading, .buying, .restoring: break
        }
    }

    private func terms(_ offers: PremiumOffers) -> LocalizedStringResource {
        let price = offers[model.period].displayPrice
        return model.period == .yearly ? .premiumTermsYearly(price) : .premiumTermsMonthly(price)
    }

    private func isProblem(_ notice: PaywallModel.Notice) -> Bool {
        notice == .failed || notice == .offersUnavailable
    }

    private func text(_ notice: PaywallModel.Notice) -> LocalizedStringResource {
        switch notice {
        case .failed, .offersUnavailable: .errorGeneric
        case .awaitingApproval: .premiumAwaitingApproval
        case .nothingToRestore: .premiumNothingToRestore
        case .settling: .premiumSettling
        }
    }
}

/// The pages a subscription has to link to.
private enum LegalPage {
    static let terms = URL(string: "https://stashh.me/terms")!
    static let privacy = URL(string: "https://stashh.me/privacy")!
}
