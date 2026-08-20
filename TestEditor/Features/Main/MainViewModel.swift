//
//  MainViewModel.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class MainViewModel {
    private(set) var screen: MainScreenState = .library
    private(set) var isLoadingLibrary = false
    var isPhotoPickerPresented = false
    var alert: MainAlertState?

    @ObservationIgnored private let manager: MainPhotoManaging
    @ObservationIgnored private var pendingEditCommand: PhotoEditCommand?
    @ObservationIgnored private var isRenderingEdit = false

    init(manager: MainPhotoManaging) {
        self.manager = manager
    }

    func uploadTapped() async {
        guard !isLoadingLibrary else { return }
        isLoadingLibrary = true
        defer { isLoadingLibrary = false }
        await manager.prepareForPhotoPicker()
        isPhotoPickerPresented = true
    }

    func photoPickerDidSelect(_ item: PhotosPickerItem?) async {
        isPhotoPickerPresented = false
        guard let item else { return }
        do {
            screen = .editor(
                try await manager.beginEditing(PhotoPickerSelection(item: item))
            )
        } catch {
            present(error, title: "Unable to Open Photo")
        }
    }

    func apply(_ command: PhotoEditCommand) async {
        pendingEditCommand = command
        guard !isRenderingEdit else { return }

        isRenderingEdit = true
        defer { isRenderingEdit = false }

        while let nextCommand = pendingEditCommand {
            pendingEditCommand = nil
            do {
                screen = .editor(try await manager.apply(nextCommand))
            } catch {
                pendingEditCommand = nil
                present(error, title: "Unable to Apply Edit")
                return
            }
        }
    }

    func saveTapped() async {
        setSaving(true)
        do {
            try await manager.saveCurrentPhoto()
            screen = .library
            alert = MainAlertState(
                title: "Photo Saved",
                message: "Your edited image was successfully saved to your photo library."
            )
        } catch {
            setSaving(false)
            present(error, title: "Unable to Save Photo")
        }
    }

    func cancelEditingTapped() {
        pendingEditCommand = nil
        manager.cancelEditing()
        screen = .library
    }

    private func setSaving(_ isSaving: Bool) {
        guard case .editor(var state) = screen else { return }
        state.isSaving = isSaving
        screen = .editor(state)
    }

    private func present(_ error: Error, title: String) {
        alert = MainAlertState(title: title, message: error.localizedDescription)
    }
}
