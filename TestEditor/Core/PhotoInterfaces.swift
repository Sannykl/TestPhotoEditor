//
//  PhotoInterfaces.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import UIKit

protocol PhotoLibraryRepository {
    func readWriteAuthorizationStatus() -> PhotoLibraryAccess
    func requestReadWriteAuthorization() async -> PhotoLibraryAccess
    func requestAddAuthorizationIfNeeded() async -> PhotoLibraryAccess

    func loadPhoto(from selection: PhotoPickerSelection) async throws -> ImportedPhoto
    func saveEditedPhoto(_ photo: EncodedPhoto) async throws
}

protocol PhotoEditingService {
    func renderPreview(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments,
        maximumPixelDimension: Int
    ) async throws -> UIImage
    func export(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments
    ) async throws -> EncodedPhoto
}
