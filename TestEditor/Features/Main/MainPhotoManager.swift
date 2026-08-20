//
//  MainPhotoManager.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import UIKit

protocol MainPhotoManaging {
    func prepareForPhotoPicker() async
    func beginEditing(_ selection: PhotoPickerSelection) async throws -> MainEditorViewState
    func apply(_ command: PhotoEditCommand) async throws -> MainEditorViewState
    func saveCurrentPhoto() async throws
    func cancelEditing()
}

final class MainPhotoManager: MainPhotoManaging {
    private struct EditingSession {
        let source: ImportedPhoto
        var adjustments = PhotoAdjustments()
        var preview: UIImage
    }

    private let repository: PhotoLibraryRepository
    private let editingService: PhotoEditingService
    private let previewMaximumDimension: Int
    private var session: EditingSession?

    init(
        repository: PhotoLibraryRepository,
        editingService: PhotoEditingService,
        previewMaximumDimension: Int = 1_280
    ) {
        self.repository = repository
        self.editingService = editingService
        self.previewMaximumDimension = previewMaximumDimension
    }

    func prepareForPhotoPicker() async {
        guard repository.readWriteAuthorizationStatus() == .notDetermined else { return }
        _ = await repository.requestReadWriteAuthorization()
    }

    func beginEditing(_ selection: PhotoPickerSelection) async throws -> MainEditorViewState {
        do {
            let source = try await repository.loadPhoto(from: selection)
            let preview = try await editingService.renderPreview(
                from: source,
                adjustments: PhotoAdjustments(),
                maximumPixelDimension: previewMaximumDimension
            )
            let newSession = EditingSession(source: source, preview: preview)
            session = newSession
            return makeEditorState(from: newSession)
        } catch {
            throw mapLoadError(error)
        }
    }

    func apply(_ command: PhotoEditCommand) async throws -> MainEditorViewState {
        guard var current = session else { throw PhotoEditorError.noEditingSession }
        let updatedAdjustments = apply(command, to: current.adjustments)
        guard updatedAdjustments != current.adjustments else {
            return makeEditorState(from: current)
        }

        do {
            let preview = try await editingService.renderPreview(
                from: current.source,
                adjustments: updatedAdjustments,
                maximumPixelDimension: previewMaximumDimension
            )
            current.adjustments = updatedAdjustments
            current.preview = preview
            session = current
            return makeEditorState(from: current)
        } catch {
            throw mapLoadError(error)
        }
    }

    func saveCurrentPhoto() async throws {
        guard let current = session else { throw PhotoEditorError.noEditingSession }
        do {
            let export = try await editingService.export(
                from: current.source,
                adjustments: current.adjustments
            )
            try await repository.saveEditedPhoto(export)
            session = nil
        } catch let error as PhotoEditorError {
            throw error
        } catch {
            throw PhotoEditorError.failedToSave
        }
    }

    func cancelEditing() {
        session = nil
    }

    private func apply(
        _ command: PhotoEditCommand,
        to current: PhotoAdjustments
    ) -> PhotoAdjustments {
        var result = current
        switch command {
        case .setBrightness(let value):
            result.brightness = value.clamped(to: -1...1)
        case .setContrast(let value):
            result.contrast = value.clamped(to: 0.25...4)
        case .setSaturation(let value):
            result.saturation = value.clamped(to: 0...2)
        }
        return result
    }

    private func makeEditorState(from session: EditingSession) -> MainEditorViewState {
        MainEditorViewState(
            preview: session.preview,
            adjustments: session.adjustments,
            isSaving: false
        )
    }

    private func mapLoadError(_ error: Error) -> PhotoEditorError {
        if let error = error as? PhotoEditorError { return error }
        return .failedToLoad
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
