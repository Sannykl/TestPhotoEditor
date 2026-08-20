//
//  PhotosPickerSelection+Adapter.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import PhotosUI
import SwiftUI

extension PhotoPickerSelection {
    init(item: PhotosPickerItem) {
        let identifier = item.itemIdentifier.map(PhotoIdentifier.init(rawValue:))

        self.init(assetIdentifier: identifier) {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw PhotoEditorError.noSelectionData
            }
            return data
        }
    }
}
