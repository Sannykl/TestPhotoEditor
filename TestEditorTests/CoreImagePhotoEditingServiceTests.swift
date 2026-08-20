//
//  CoreImagePhotoEditingServiceTests.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import Testing
import UIKit
@testable import TestEditor

@MainActor
struct CoreImagePhotoEditingServiceTests {
    @Test
    func previewIsLimitedToRequestedMaximumDimension() async throws {
        let service = CoreImagePhotoEditingService()
        let source = ImportedPhoto(data: makePNGData(width: 400, height: 200))

        let preview = try await service.renderPreview(
            from: source,
            adjustments: PhotoAdjustments(),
            maximumPixelDimension: 100
        )

        #expect(preview.cgImage?.width == 100)
        #expect(preview.cgImage?.height == 50)
    }

    @Test
    func exportPreservesOriginalPixelResolution() async throws {
        let service = CoreImagePhotoEditingService()
        let source = ImportedPhoto(data: makePNGData(width: 320, height: 180))

        let export = try await service.export(
            from: source,
            adjustments: PhotoAdjustments(brightness: 0.2)
        )
        let exportedImage = try #require(UIImage(data: export.data)?.cgImage)

        #expect(exportedImage.width == 320)
        #expect(exportedImage.height == 180)
        #expect(!export.uniformTypeIdentifier.isEmpty)
    }

    @Test
    func invalidSourceDataThrowsInvalidImage() async {
        let service = CoreImagePhotoEditingService()
        let source = ImportedPhoto(data: Data([0, 1, 2]))

        do {
            _ = try await service.renderPreview(
                from: source,
                adjustments: PhotoAdjustments(),
                maximumPixelDimension: 100
            )
            Issue.record("Expected invalidImage to be thrown")
        } catch let error as PhotoEditorError {
            #expect(error == .invalidImage)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    private func makePNGData(width: Int, height: Int) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: width, height: height),
            format: format
        )
        return renderer.pngData { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }
}
