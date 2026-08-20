//
//  PhotoDomainModels.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Foundation

struct PhotoIdentifier: Hashable, Sendable {
    let rawValue: String
}

enum PhotoLibraryAccess: Equatable, Sendable {
    case notDetermined
    case restricted
    case denied
    case limited
    case authorized
}

struct PhotoPickerSelection {
    let assetIdentifier: PhotoIdentifier?
    private let dataProvider: () async throws -> Data

    init(
        assetIdentifier: PhotoIdentifier?,
        dataProvider: @escaping () async throws -> Data
    ) {
        self.assetIdentifier = assetIdentifier
        self.dataProvider = dataProvider
    }

    func loadTransferableData() async throws -> Data {
        try await dataProvider()
    }
}

struct ImportedPhoto {
    let data: Data
}

struct EncodedPhoto {
    let data: Data
    let uniformTypeIdentifier: String
}

struct PhotoAdjustments: Equatable, Sendable {
    var brightness = 0.0
    var contrast = 1.0
    var saturation = 1.0
}

enum PhotoEditCommand: Equatable, Sendable {
    case setBrightness(Double)
    case setContrast(Double)
    case setSaturation(Double)
}

enum PhotoEditorError: LocalizedError, Equatable {
    case noSelectionData
    case invalidImage
    case noEditingSession
    case permissionDenied
    case failedToSave
    case failedToLoad

    var errorDescription: String? {
        switch self {
        case .noSelectionData:
            "The selected photo could not be loaded."
        case .invalidImage:
            "This image format could not be opened."
        case .noEditingSession:
            "There is no photo open in the editor."
        case .permissionDenied:
            "Allow this app to add photos in Settings, then try again."
        case .failedToSave:
            "The edited photo could not be saved."
        case .failedToLoad:
            "Photos could not be loaded."
        }
    }
}
