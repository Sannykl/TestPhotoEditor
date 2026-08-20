//
//  TestDoubles.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Foundation
import UIKit
@testable import TestEditor

enum TestError: Error {
    case expected
}

@MainActor
final class MockPhotoLibraryRepository: PhotoLibraryRepository {
    var authorizationStatus: PhotoLibraryAccess = .authorized
    var requestedAuthorization: PhotoLibraryAccess = .authorized
    var requestReadWriteAuthorizationCallCount = 0
    var importedPhoto = ImportedPhoto(data: Data([1, 2, 3]))
    var loadError: Error?
    var saveError: Error?
    var savedPhoto: EncodedPhoto?

    func readWriteAuthorizationStatus() -> PhotoLibraryAccess {
        authorizationStatus
    }

    func requestReadWriteAuthorization() async -> PhotoLibraryAccess {
        requestReadWriteAuthorizationCallCount += 1
        return requestedAuthorization
    }

    func requestAddAuthorizationIfNeeded() async -> PhotoLibraryAccess {
        .authorized
    }

    func loadPhoto(from selection: PhotoPickerSelection) async throws -> ImportedPhoto {
        if let loadError { throw loadError }
        return importedPhoto
    }

    func saveEditedPhoto(_ photo: EncodedPhoto) async throws {
        if let saveError { throw saveError }
        savedPhoto = photo
    }
}

@MainActor
final class MockPhotoEditingService: PhotoEditingService {
    struct PreviewRequest {
        let adjustments: PhotoAdjustments
        let maximumPixelDimension: Int
    }

    var previewImage = UIImage()
    var previewError: Error?
    var previewRequests: [PreviewRequest] = []
    var exportedPhoto = EncodedPhoto(
        data: Data([4, 5, 6]),
        uniformTypeIdentifier: "public.jpeg"
    )
    var exportError: Error?
    var exportedAdjustments: PhotoAdjustments?

    func renderPreview(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments,
        maximumPixelDimension: Int
    ) async throws -> UIImage {
        if let previewError { throw previewError }
        previewRequests.append(
            PreviewRequest(
                adjustments: adjustments,
                maximumPixelDimension: maximumPixelDimension
            )
        )
        return previewImage
    }

    func export(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments
    ) async throws -> EncodedPhoto {
        if let exportError { throw exportError }
        exportedAdjustments = adjustments
        return exportedPhoto
    }
}

@MainActor
final class MockMainPhotoManager: MainPhotoManaging {
    var prepareCallCount = 0
    var beginEditingCallCount = 0
    var appliedCommands: [PhotoEditCommand] = []
    var saveCallCount = 0
    var cancelCallCount = 0
    var beginEditingError: Error?
    var applyError: Error?
    var saveError: Error?
    var editorState = MainEditorViewState(
        preview: UIImage(),
        adjustments: PhotoAdjustments(),
        isSaving: false
    )

    func prepareForPhotoPicker() async {
        prepareCallCount += 1
    }

    func beginEditing(
        _ selection: PhotoPickerSelection
    ) async throws -> MainEditorViewState {
        beginEditingCallCount += 1
        if let beginEditingError { throw beginEditingError }
        return editorState
    }

    func apply(_ command: PhotoEditCommand) async throws -> MainEditorViewState {
        appliedCommands.append(command)
        if let applyError { throw applyError }
        return editorState
    }

    func saveCurrentPhoto() async throws {
        saveCallCount += 1
        if let saveError { throw saveError }
    }

    func cancelEditing() {
        cancelCallCount += 1
    }
}

func makePhotoSelection(data: Data = Data([1])) -> PhotoPickerSelection {
    PhotoPickerSelection(assetIdentifier: nil) { data }
}
