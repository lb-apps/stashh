//
//  ProfilePhotoButton.swift
//  Stashh
//

import PhotosUI
import SwiftUI

/// The person's picture; a tap changes it.
struct ProfilePhotoButton: View {
    let me: Me
    let size: CGFloat

    @Environment(AccountStore.self) private var account
    @State private var isPicking = false
    @State private var picked: PhotosPickerItem?
    @State private var failure: APIError?

    var body: some View {
        Group {
            if me.photoUrl == nil {
                Button(action: pick) { ProfilePicture(me: me, size: size, isChanging: account.isChangingPhoto) }
                    .buttonStyle(.pressable)
            } else {
                Menu {
                    Button(.profileChoosePhoto, systemImage: "photo", action: pick).menuSymbols()
                    Button(.profileRemovePhoto, systemImage: "trash", role: .destructive, action: remove)
                } label: { ProfilePicture(me: me, size: size, isChanging: account.isChangingPhoto) }
                    .buttonStyle(.plain)
            }
        }
        .disabled(account.isChangingPhoto)
        .accessibilityLabel(Text(me.photoUrl == nil ? .profileChoosePhoto : .profilePhoto))
        .photosPicker(isPresented: $isPicking, selection: $picked, matching: .images)
        .onChange(of: picked) { _, item in
            guard let item else { return }
            // The same photo can be picked again after a failure.
            picked = nil
            save(item)
        }
        .sensoryFeedback(.success, trigger: me.photoUrl)
        .alert(for: $failure)
    }

    private func pick() {
        isPicking = true
    }

    /// Goes on if the profile is closed meanwhile: the store shows the new photo wherever it is.
    private func save(_ item: PhotosPickerItem) {
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else { throw URLError(.cannotDecodeContentData) }
                try await account.setPhoto(jpeg: AccountPhoto.jpeg(from: data))
            } catch {
                failure = error as? APIError ?? .decodingError(underlying: error)
            }
        }
    }

    private func remove() {
        Task {
            do throws(APIError) { try await account.removePhoto() } catch { failure = error }
        }
    }
}
