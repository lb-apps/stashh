//
//  PaywallFooter.swift
//  Stashh
//

import SwiftUI

/// The one button, what it charges, and the ways out Apple asks for: terms, privacy, restore.
struct PaywallFooter: View {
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
                    // Over the label, so the button keeps its height.
                    .overlay { if isWorking { ProgressView().controlSize(.regular).tint(AppColor.textOnAccent) } }
            }
            .buttonStyle(.glassProminent)
            .buttonSizing(.flexible)
            .controlSize(.extraLarge)
            // Not disabled while it works: that would grey the spinner out. `act` ignores the tap.
            .accessibilityLabel(Text(isWorking ? .commonLoading : title))

            if model.activity != .done {
                VStack(spacing: 0) {
                    if let offers = model.offers { Text(terms(offers)) }
                    PaywallLinks(restore: restore)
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

    private func restore() {
        Task { await model.restore() }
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
