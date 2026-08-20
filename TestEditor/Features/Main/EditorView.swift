//
//  EditorView.swift
//  TestEditor
//
//  Created by Sasha Klovak on 20.08.2026.
//

import SwiftUI

struct EditorView: View {

    let state: MainEditorViewState
    let onEdit: (PhotoEditCommand) -> Void
    let onCancel: () -> Void
    let onSave: () -> Void

    @State private var draftAdjustments: PhotoAdjustments

    init(state: MainEditorViewState,
         onEdit: @escaping (PhotoEditCommand) -> Void,
         onCancel: @escaping () -> Void,
         onSave: @escaping () -> Void
    ) {
        self.state = state
        self.onEdit = onEdit
        self.onCancel = onCancel
        self.onSave = onSave
        _draftAdjustments = State(initialValue: state.adjustments)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            topBar
            preview
            settingsView
        }
    }
    
    private var topBar: some View {
        HStack {
            Button(action: onCancel) {
                Text("Cancel")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.lightGrayColor)
                    .padding(.horizontal, 20)
            }
            
            Spacer()
            
            Button(action: onSave) {
                if state.isSaving {
                    ProgressView()
                        .tint(Color.lightGrayColor)
                        .padding(.horizontal, 20)
                } else {
                    Text("Save")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.lightGrayColor)
                        .padding(.horizontal, 20)
                }
            }
            .disabled(state.isSaving)
        }
    }
    
    private var preview: some View {
        Image(uiImage: state.preview)
            .resizable()
            .scaledToFit()
            .contentShape(Rectangle())
            .frame(maxHeight: .infinity)
            .clipped()
            .padding(.top, 30)
    }
    
    private var settingsView: some View {
        VStack(spacing: 15) {
            adjustmentSlider("Brightness",
                             value: $draftAdjustments.brightness,
                             range: -1...1,
                             command: PhotoEditCommand.setBrightness)
            
            adjustmentSlider("Contrast",
                             value: $draftAdjustments.contrast,
                             range: 0.25...4,
                             command: PhotoEditCommand.setContrast)

            adjustmentSlider("Saturation",
                             value: $draftAdjustments.saturation,
                             range: 0...2,
                             command: PhotoEditCommand.setSaturation)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Color.darkGrayColor)
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .padding(EdgeInsets(top: 20, leading: 20, bottom: 0, trailing: 20))
    }
    
    private func adjustmentSlider(
        _ title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        command: @escaping(Double) -> PhotoEditCommand
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.lightGrayColor)
            
            Slider(
                value: value,
                in: range,
                onEditingChanged: { isEditing in
                    guard !isEditing else { return }
                    onEdit(command(value.wrappedValue))
                }
            )
            .onChange(of: value.wrappedValue) { _, changedValue in
                onEdit(command(changedValue))
            }
            .disabled(state.isSaving)
        }
    }
}
