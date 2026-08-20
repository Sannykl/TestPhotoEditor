//
//  TestEditorApp.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import SwiftUI

@main
struct TestEditorApp: App {
    private let container: DIContainer

    init() {
        container = DIContainer.live()
    }

    var body: some Scene {
        WindowGroup {
            MainView(viewModel: container.mainViewModel)
        }
    }
}
