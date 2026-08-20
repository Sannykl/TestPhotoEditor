//
//  MainPresentationModels.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import UIKit

struct MainEditorViewState {
    let preview: UIImage
    let adjustments: PhotoAdjustments
    var isSaving: Bool
}

enum MainScreenState {
    case library
    case editor(MainEditorViewState)
}

struct MainAlertState: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
}
