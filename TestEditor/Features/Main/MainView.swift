//
//  MainView.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import SwiftUI
import PhotosUI

struct MainView: View {
    @State private var viewModel: MainViewModel
    @State private var selectedPhoto: PhotosPickerItem?

    init(viewModel: MainViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var model = viewModel
        
        Group {
            switch viewModel.screen {
            case .library:
                LibraryView(isImporting: viewModel.isImportingPhoto) {
                    Task { await viewModel.uploadTapped() }
                }

            case .editor(let mainEditorViewState):
                EditorView(state: mainEditorViewState) { command in
                    Task { await viewModel.apply(command) }
                } onCancel: {
                    viewModel.cancelEditingTapped()
                } onSave: {
                    Task { await viewModel.saveTapped() }
                }

            }
        }
        .photosPicker(isPresented: $model.isPhotoPickerPresented,
                      selection: $selectedPhoto,
                      matching: .images,
                      preferredItemEncoding: .current)
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            
            Task {
                await viewModel.photoPickerDidSelect(PhotoPickerSelection(item: item))
                selectedPhoto = nil
            }
        }
        .alert(item: $model.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}
