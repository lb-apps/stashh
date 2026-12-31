//
//  ProfileSheet.swift
//  Stashh
//

import SwiftUI

/// The person over a map of their city, their plan and credits, the device's settings, and signing out.
struct ProfileSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountStore.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var isSigningOut = false
    @State private var scroll = PageScroll()

    var body: some View {
        NavigationStack {
            List {
                if let me = account.me {
                    Section { ProfileIdentity(me: me) }
                        .listRowBackground(Color.clear)
                        .listRowInsets(.init(top: Spacing.huge, leading: 0, bottom: 0, trailing: 0))
                }
                Section {
                    NavigationLink(value: ProfilePage.scans) { Text(.scansTitle) }
                }
                if let billing = account.billing { PlanSection(billing: billing) }
                ProfileSettings()
                Section {
                    Link(destination: Instagram.profile) {
                        HStack {
                            Text(.profileFollow)
                            Spacer()
                            Image(systemName: "arrow.up.forward").accessibilityHidden(true)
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
            .navigationDestination(for: ProfilePage.self) { page in
                switch page {
                case .scans: ScansScreen(repository: appState.recognitionsRepository)
                case .scan(let scan): ScanScreen(scan: scan)
                }
            }
        }
        .task { await account.refresh() }
    }

    private func signOut() {
        dismiss()
        Task { await appState.signOut() }
    }
}
