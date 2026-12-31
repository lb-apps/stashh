//
//  ListFormView.swift
//  Stashh
//

import SwiftUI

/// A list's title and description: a new list, with a place in it or empty, or one being edited.
struct ListFormView: View {
    enum Mode: Hashable {
        case create(placeId: String?)
        case edit(listId: String)
    }

    let mode: Mode
    /// Called once saved; the form closes itself without it.
    var onDone: (() -> Void)?

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTitleFocused: Bool
    @State private var title = ""
    @State private var description = ""
    @State private var isSaving = false
    @State private var failure: APIError?

    private static let titleLimit = 500
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Form {
            Group {
                Section {
                    TextField(text: $title, prompt: Text(.listNamePlaceholder).foregroundStyle(AppColor.textSecondary)) { Text(.listName) }
                        .focused($isTitleFocused)
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityLabel(Text(.listName))
                } header: { Text(.listName) }
                Section {
                    TextField(text: $description, prompt: Text(.listOptional).foregroundStyle(AppColor.textSecondary), axis: .vertical) { Text(.listDescription) }
                        .lineLimit(3...6)
                        .accessibilityLabel(Text(.listDescription))
                } header: { Text(.listDescription) } footer: {
                    if let failure {
                        Text(failure.userMessage).foregroundStyle(AppColor.textDanger)
                    }
                }
            }
            .listRowBackground(AppColor.surfaceCard)
        }
        .formBackground()
        .navigationTitle(Text(isEditing ? .listEdit : .listNew))
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            if onDone == nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }.tint(AppColor.textPrimary)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm, action: save) {
                    if isSaving { ProgressView() } else { Text(confirmTitle) }
                }
                .disabled(trimmedTitle.isEmpty || isSaving)
            }
        }
        .interactiveDismissDisabled(isSaving)
        .onAppear(perform: fill)
        .presentationDetents([.medium, .large])
    }

    private var isEditing: Bool {
        if case .edit = mode { true } else { false }
    }

    private var confirmTitle: LocalizedStringResource {
        isEditing ? .commonSave : .listCreate
    }

    private func fill() {
        if case .edit(let id) = mode, let list = library.list(id), title.isEmpty {
            title = list.title
            description = list.description ?? ""
        }
        isTitleFocused = true
    }

    private func save() {
        guard !trimmedTitle.isEmpty, !isSaving else { return }
        isSaving = true
        failure = nil
        let title = String(trimmedTitle.prefix(Self.titleLimit))
        let text = description.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { isSaving = false }
            do {
                switch mode {
                case .create(let placeId):
                    _ = try await library.createList(title: title, description: text.isEmpty ? nil : text, placeId: placeId)
                case .edit(let id):
                    try await library.updateList(id, title: title, description: text.isEmpty ? nil : text)
                }
                if let onDone { onDone() } else { dismiss() }
            } catch {
                failure = error as? APIError ?? .networkError(underlying: error)
            }
        }
    }
}
