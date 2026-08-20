//
//  CoreImagePhotoEditingService.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import CoreImage
import ImageIO
import UniformTypeIdentifiers
import UIKit

final class CoreImagePhotoEditingService: PhotoEditingService {
    private let renderer: CoreImageRenderer

    init(context: CIContext = CIContext()) {
        renderer = CoreImageRenderer(context: context)
    }

    func renderPreview(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments,
        maximumPixelDimension: Int
    ) async throws -> UIImage {
        try await renderer.renderPreview(
            from: source,
            adjustments: adjustments,
            maximumPixelDimension: maximumPixelDimension
        )
    }

    func export(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments
    ) async throws -> EncodedPhoto {
        try await renderer.export(from: source, adjustments: adjustments)
    }
}

private actor CoreImageRenderer {
    private let context: CIContext
    private let outputColorSpace: CGColorSpace

    init(context: CIContext) {
        self.context = context
        self.outputColorSpace = CGColorSpace(name: CGColorSpace.displayP3)
            ?? CGColorSpace(name: CGColorSpace.sRGB)!
    }

    func renderPreview(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments,
        maximumPixelDimension: Int
    ) throws -> UIImage {
        var image = try orientedImage(from: source.data)
        let maximumSide = max(image.extent.width, image.extent.height)
        if maximumSide > CGFloat(maximumPixelDimension), maximumPixelDimension > 0 {
            let scale = CGFloat(maximumPixelDimension) / maximumSide
            image = image.applyingFilter(
                "CILanczosScaleTransform",
                parameters: [
                    kCIInputScaleKey: scale,
                    kCIInputAspectRatioKey: 1.0
                ]
            )
        }

        image = adjustedImage(
            normalizeExtent(image),
            adjustments: adjustments
        )
        guard let cgImage = context.createCGImage(
            image,
            from: image.extent,
            format: .RGBA8,
            colorSpace: outputColorSpace
        ) else {
            throw PhotoEditorError.invalidImage
        }
        return UIImage(cgImage: cgImage, scale: 1, orientation: .up)
    }

    func export(
        from source: ImportedPhoto,
        adjustments: PhotoAdjustments
    ) throws -> EncodedPhoto {
        let image = adjustedImage(
            try orientedImage(from: source.data),
            adjustments: adjustments
        )
        guard let cgImage = context.createCGImage(
            image,
            from: image.extent,
            format: .RGBA8,
            colorSpace: outputColorSpace
        ) else {
            throw PhotoEditorError.invalidImage
        }

        if let heic = encodedData(for: cgImage, type: .heic) {
            return EncodedPhoto(
                data: heic,
                uniformTypeIdentifier: UTType.heic.identifier
            )
        }
        guard let jpeg = encodedData(for: cgImage, type: .jpeg) else {
            throw PhotoEditorError.failedToSave
        }
        return EncodedPhoto(
            data: jpeg,
            uniformTypeIdentifier: UTType.jpeg.identifier
        )
    }

    private func adjustedImage(
        _ image: CIImage,
        adjustments: PhotoAdjustments
    ) -> CIImage {
        image.applyingFilter(
            "CIColorControls",
            parameters: [
                kCIInputBrightnessKey: adjustments.brightness,
                kCIInputContrastKey: adjustments.contrast,
                kCIInputSaturationKey: adjustments.saturation
            ]
        )
    }

    private func orientedImage(from data: Data) throws -> CIImage {
        guard let image = CIImage(
            data: data,
            options: [.applyOrientationProperty: true]
        ), image.extent.hasFiniteComponents, !image.extent.isEmpty else {
            throw PhotoEditorError.invalidImage
        }
        return normalizeExtent(image)
    }

    private func normalizeExtent(_ image: CIImage) -> CIImage {
        image.transformed(
            by: CGAffineTransform(
                translationX: -image.extent.minX,
                y: -image.extent.minY
            )
        )
    }

    private func encodedData(for image: CGImage, type: UTType) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            type.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 1.0,
            kCGImageDestinationEmbedThumbnail: true
        ]
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}

private extension CGRect {
    nonisolated var hasFiniteComponents: Bool {
        origin.x.isFinite
            && origin.y.isFinite
            && size.width.isFinite
            && size.height.isFinite
    }
}
