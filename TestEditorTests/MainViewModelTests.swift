//
//  MainViewModelTests.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Testing
import Foundation
@testable import TestEditor

@MainActor
struct MainViewModelTests {
    @Test
    func uploadPresentsPickerAfterPreparation() async {
        let manager = MockMainPhotoManager()
        let viewModel = MainViewModel(manager: manager)

        await viewModel.uploadTapped()

        #expect(manager.prepareCallCount == 1)
        #expect(viewModel.isPhotoPickerPresented)
        #expect(!viewModel.isImportingPhoto)
    }

    @Test
    func nilSelectionClosesPickerWithoutOpeningEditor() async {
        let manager = MockMainPhotoManager()
        let viewModel = MainViewModel(manager: manager)
        viewModel.isPhotoPickerPresented = true

        await viewModel.photoPickerDidSelect(nil)

        #expect(!viewModel.isPhotoPickerPresented)
        #expect(manager.beginEditingCallCount == 0)
        guard case .library = viewModel.screen else {
            Issue.record("Expected the library screen")
            return
        }
    }

    @Test
    func selectionOpensEditor() async {
        let manager = MockMainPhotoManager()
        var adjustments = PhotoAdjustments()
        adjustments.brightness = 0.4
        manager.editorState = MainEditorViewState(
            preview: manager.editorState.preview,
            adjustments: adjustments,
            isSaving: false
        )
        let viewModel = MainViewModel(manager: manager)

        await viewModel.photoPickerDidSelect(makePhotoSelection())

        #expect(manager.beginEditingCallCount == 1)
        guard case .editor(let state) = viewModel.screen else {
            Issue.record("Expected the editor screen")
            return
        }
        #expect(state.adjustments.brightness == 0.4)
    }

    @Test
    func selectionFailurePresentsError() async {
        let manager = MockMainPhotoManager()
        manager.beginEditingError = PhotoEditorError.failedToLoad
        let viewModel = MainViewModel(manager: manager)

        await viewModel.photoPickerDidSelect(makePhotoSelection())

        #expect(viewModel.alert?.title == "Unable to Open Photo")
        #expect(viewModel.alert?.message == PhotoEditorError.failedToLoad.localizedDescription)
        guard case .library = viewModel.screen else {
            Issue.record("Expected the library screen")
            return
        }
    }

    @Test
    func applyingEditUpdatesEditorState() async {
        let manager = MockMainPhotoManager()
        var adjustments = PhotoAdjustments()
        adjustments.contrast = 1.5
        manager.editorState = MainEditorViewState(
            preview: manager.editorState.preview,
            adjustments: adjustments,
            isSaving: false
        )
        let viewModel = MainViewModel(manager: manager)

        await viewModel.apply(.setContrast(1.5))

        #expect(manager.appliedCommands == [.setContrast(1.5)])
        guard case .editor(let state) = viewModel.screen else {
            Issue.record("Expected the editor screen")
            return
        }
        #expect(state.adjustments.contrast == 1.5)
    }

    @Test
    func successfulSaveReturnsToLibraryAndPresentsConfirmation() async {
        let manager = MockMainPhotoManager()
        let viewModel = MainViewModel(manager: manager)
        await viewModel.photoPickerDidSelect(makePhotoSelection())

        await viewModel.saveTapped()

        #expect(manager.saveCallCount == 1)
        guard case .library = viewModel.screen else {
            Issue.record("Expected the library screen")
            return
        }
        #expect(viewModel.alert?.title == "Photo Saved")
    }

    @Test
    func failedSaveKeepsEditorOpenAndPresentsError() async {
        let manager = MockMainPhotoManager()
        manager.saveError = PhotoEditorError.failedToSave
        let viewModel = MainViewModel(manager: manager)
        await viewModel.photoPickerDidSelect(makePhotoSelection())

        await viewModel.saveTapped()

        guard case .editor(let state) = viewModel.screen else {
            Issue.record("Expected the editor screen")
            return
        }
        #expect(!state.isSaving)
        #expect(viewModel.alert?.title == "Unable to Save Photo")
    }

    @Test
    func cancelReturnsToLibraryAndCancelsManagerSession() async {
        let manager = MockMainPhotoManager()
        let viewModel = MainViewModel(manager: manager)
        await viewModel.photoPickerDidSelect(makePhotoSelection())

        viewModel.cancelEditingTapped()

        #expect(manager.cancelCallCount == 1)
        guard case .library = viewModel.screen else {
            Issue.record("Expected the library screen")
            return
        }
    }
}
