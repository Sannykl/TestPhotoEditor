//
//  PhotoKitPhotoLibraryRepository.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Photos

final class PhotoKitPhotoLibraryRepository: PhotoLibraryRepository {
    private let library: PHPhotoLibrary
    private let imageManager: PHImageManager

    init(
        library: PHPhotoLibrary = .shared(),
        imageManager: PHImageManager = .default()
    ) {
        self.library = library
        self.imageManager = imageManager
    }

    func readWriteAuthorizationStatus() -> PhotoLibraryAccess {
        Self.map(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    func requestReadWriteAuthorization() async -> PhotoLibraryAccess {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .notDetermined else { return Self.map(status) }
        return Self.map(await PHPhotoLibrary.requestAuthorization(for: .readWrite))
    }

    func requestAddAuthorizationIfNeeded() async -> PhotoLibraryAccess {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        guard status == .notDetermined else { return Self.map(status) }
        return Self.map(await PHPhotoLibrary.requestAuthorization(for: .addOnly))
    }

    func loadPhoto(from selection: PhotoPickerSelection) async throws -> ImportedPhoto {
        if let identifier = selection.assetIdentifier,
           let asset = fetchAsset(identifier),
           let photo = try? await loadFullSizePhoto(from: asset) {
            return photo
        }

        return ImportedPhoto(data: try await selection.loadTransferableData())
    }

    func saveEditedPhoto(_ photo: EncodedPhoto) async throws {
        let addAccess = await requestAddAuthorizationIfNeeded()
        guard addAccess == .authorized || addAccess == .limited else {
            throw PhotoEditorError.permissionDenied
        }

        try await performChanges {
            let resourceOptions = PHAssetResourceCreationOptions()
            resourceOptions.uniformTypeIdentifier = photo.uniformTypeIdentifier

            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: photo.data, options: resourceOptions)
        }
    }

    private func fetchAsset(_ id: PhotoIdentifier) -> PHAsset? {
        PHAsset.fetchAssets(withLocalIdentifiers: [id.rawValue], options: nil).firstObject
    }

    private func loadFullSizePhoto(from asset: PHAsset) async throws -> ImportedPhoto {
        let options = PHImageRequestOptions()
        options.version = .current
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true

        return try await withCheckedThrowingContinuation { continuation in
            imageManager.requestImageDataAndOrientation(for: asset, options: options) {
                data, _, _, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                } else if let data {
                    continuation.resume(returning: ImportedPhoto(data: data))
                } else {
                    continuation.resume(throwing: PhotoEditorError.failedToLoad)
                }
            }
        }
    }

    private func performChanges(_ changes: @escaping () -> Void) async throws {
        try await withCheckedThrowingContinuation { continuation in
            library.performChanges(changes) { success, error in
                if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: error ?? PhotoEditorError.failedToSave)
                }
            }
        }
    }

    private static func map(_ status: PHAuthorizationStatus) -> PhotoLibraryAccess {
        switch status {
        case .notDetermined: .notDetermined
        case .restricted: .restricted
        case .denied: .denied
        case .authorized: .authorized
        case .limited: .limited
        @unknown default: .denied
        }
    }
}
