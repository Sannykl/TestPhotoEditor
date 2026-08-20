//
//  DIContainer.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Foundation

@MainActor
final class DIContainer {
    let mainViewModel: MainViewModel

    init(
        photoLibraryRepository: PhotoLibraryRepository,
        photoEditingService: PhotoEditingService
    ) {
        let mainPhotoManager = MainPhotoManager(
            repository: photoLibraryRepository,
            editingService: photoEditingService
        )
        self.mainViewModel = MainViewModel(manager: mainPhotoManager)
    }

    static func live() -> DIContainer {
        DIContainer(
            photoLibraryRepository: PhotoKitPhotoLibraryRepository(),
            photoEditingService: CoreImagePhotoEditingService()
        )
    }
}
