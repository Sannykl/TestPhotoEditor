//
//  MainPhotoManagerTests.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Testing
@testable import TestEditor

@MainActor
struct MainPhotoManagerTests {
    @Test
    func preparationRequestsUndeterminedAuthorization() async {
        let repository = MockPhotoLibraryRepository()
        repository.authorizationStatus = .notDetermined
        let manager = makeManager(repository: repository)

        await manager.prepareForPhotoPicker()

        #expect(repository.requestReadWriteAuthorizationCallCount == 1)
    }

    @Test
    func preparationDoesNotRequestResolvedAuthorizationAgain() async {
        let repository = MockPhotoLibraryRepository()
        repository.authorizationStatus = .limited
        let manager = makeManager(repository: repository)

        await manager.prepareForPhotoPicker()

        #expect(repository.requestReadWriteAuthorizationCallCount == 0)
    }

    @Test
    func beginningSessionLoadsPhotoAndCreatesRequestedPreview() async throws {
        let repository = MockPhotoLibraryRepository()
        let editingService = MockPhotoEditingService()
        let manager = makeManager(
            repository: repository,
            editingService: editingService,
            previewMaximumDimension: 640
        )

        let state = try await manager.beginEditing(makePhotoSelection())

        #expect(state.adjustments == PhotoAdjustments())
        #expect(editingService.previewRequests.count == 1)
        #expect(editingService.previewRequests.first?.maximumPixelDimension == 640)
    }

    @Test
    func adjustmentsAreClampedToSupportedRanges() async throws {
        let editingService = MockPhotoEditingService()
        let manager = makeManager(editingService: editingService)
        _ = try await manager.beginEditing(makePhotoSelection())

        let brightness = try await manager.apply(.setBrightness(10))
        let contrast = try await manager.apply(.setContrast(-10))
        let saturation = try await manager.apply(.setSaturation(10))

        #expect(brightness.adjustments.brightness == 1)
        #expect(contrast.adjustments.contrast == 0.25)
        #expect(saturation.adjustments.saturation == 2)
    }

    @Test
    func savingExportsCurrentAdjustmentsAndPersistsEncodedPhoto() async throws {
        let repository = MockPhotoLibraryRepository()
        let editingService = MockPhotoEditingService()
        let manager = makeManager(
            repository: repository,
            editingService: editingService
        )
        _ = try await manager.beginEditing(makePhotoSelection())
        _ = try await manager.apply(.setBrightness(0.6))

        try await manager.saveCurrentPhoto()

        #expect(editingService.exportedAdjustments?.brightness == 0.6)
        #expect(repository.savedPhoto?.data == editingService.exportedPhoto.data)
        #expect(
            repository.savedPhoto?.uniformTypeIdentifier
                == editingService.exportedPhoto.uniformTypeIdentifier
        )
    }

    @Test
    func savingWithoutSessionThrows() async {
        let manager = makeManager()

        do {
            try await manager.saveCurrentPhoto()
            Issue.record("Expected noEditingSession to be thrown")
        } catch let error as PhotoEditorError {
            #expect(error == .noEditingSession)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test
    func genericLoadingErrorsAreMappedToDomainError() async {
        let repository = MockPhotoLibraryRepository()
        repository.loadError = TestError.expected
        let manager = makeManager(repository: repository)

        do {
            _ = try await manager.beginEditing(makePhotoSelection())
            Issue.record("Expected failedToLoad to be thrown")
        } catch let error as PhotoEditorError {
            #expect(error == .failedToLoad)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test
    func cancelClearsEditingSession() async throws {
        let manager = makeManager()
        _ = try await manager.beginEditing(makePhotoSelection())

        manager.cancelEditing()

        do {
            _ = try await manager.apply(.setBrightness(0.5))
            Issue.record("Expected noEditingSession to be thrown")
        } catch let error as PhotoEditorError {
            #expect(error == .noEditingSession)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    private func makeManager(
        repository: MockPhotoLibraryRepository? = nil,
        editingService: MockPhotoEditingService? = nil,
        previewMaximumDimension: Int = 1_280
    ) -> MainPhotoManager {
        MainPhotoManager(
            repository: repository ?? MockPhotoLibraryRepository(),
            editingService: editingService ?? MockPhotoEditingService(),
            previewMaximumDimension: previewMaximumDimension
        )
    }
}
