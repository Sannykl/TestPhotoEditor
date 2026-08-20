# TestEditor Design and Architecture

## Goals

TestEditor is designed as a small photo editor with clear boundaries between presentation, business workflow, image processing, and system persistence.

The primary design goals are:

- Keep business logic out of SwiftUI views and the ViewModel.
- Keep PhotoKit and Core Image behind protocols.
- Make business workflows testable without accessing the user's photo library.
- Keep the UI responsive while rendering live previews.
- Render saved images from the original imported data rather than from a reduced preview.
- Use explicit dependency injection without a global service locator.

## High-level architecture

The project follows an MVVM-oriented Clean Architecture flow:

```text
MainView
   |
   | user actions and observable state
   v
MainViewModel
   |
   | MainPhotoManaging
   v
MainPhotoManager
   |                         |
   | PhotoLibraryRepository  | PhotoEditingService
   v                         v
PhotoKitPhotoLibraryRepository   CoreImagePhotoEditingService
   |                         |
   v                         v
PhotoKit                    Core Image
```

Dependencies point inward through protocols. `MainViewModel` does not know about the concrete PhotoKit repository or Core Image service, and `MainPhotoManager` does not know which concrete implementations it receives.

## Project structure

```text
TestEditor/
├── App/
│   └── DIContainer.swift
├── Core/
│   ├── PhotoDomainModels.swift
│   └── PhotoInterfaces.swift
├── Data/
│   ├── PhotoKitPhotoLibraryRepository.swift
│   └── PhotosPickerSelection+Adapter.swift
├── Features/Main/
│   ├── MainView.swift
│   ├── LibraryView.swift
│   ├── EditorView.swift
│   ├── MainViewModel.swift
│   ├── MainPhotoManager.swift
│   └── MainPresentationModels.swift
├── Services/
│   └── CoreImagePhotoEditingService.swift
└── Styles/
    └── Colors.swift
```

## Layer responsibilities

### Views

`MainView` is the feature coordinator at the SwiftUI level. It:

- Switches between library and editor screens.
- Presents the system Photos picker.
- Converts `PhotosPickerItem` into the app's `PhotoPickerSelection` domain input.
- Forwards user actions to `MainViewModel`.
- Presents alerts produced by the ViewModel.

`LibraryView` and `EditorView` are presentation components. They render values and emit closures; they do not access repositories or services.

Slider values are held locally in `EditorView`, allowing the control to follow the user's finger independently from asynchronous image rendering.

### ViewModel

`MainViewModel` is `@MainActor` and `@Observable`. It owns presentation state only:

- Current screen
- Photos picker presentation
- Import progress
- Editor saving state
- Alerts
- Coalescing of rapid UI edit events

It translates manager results into UI state but does not apply image-processing rules, perform PhotoKit operations, or encode images.

The ViewModel depends only on `MainPhotoManaging`.

### Manager

`MainPhotoManager` owns business rules and workflow orchestration:

- Preparing photo-library authorization
- Loading an imported photo
- Starting and clearing an editing session
- Clamping adjustment values to supported ranges
- Requesting preview renders
- Exporting the full-resolution result
- Saving the encoded result through the repository
- Mapping infrastructure failures to domain errors

The active editing session stores the original imported data, current adjustments, and current preview. Original data never lives in the ViewModel.

### Repository

`PhotoKitPhotoLibraryRepository` is the PhotoKit boundary. It owns:

- Read/write authorization checks and requests
- Add-only authorization for saving
- Fetching a `PHAsset` when the picker provides a local identifier
- Loading the current full-size asset representation, including iCloud download
- Falling back to `Transferable` data when direct `PHAsset` access is unavailable
- Creating a new photo-library asset from encoded edited data

Limited Photos access is not treated as denial. The system picker remains usable even when the app cannot directly enumerate the entire library.

### Editing service

`CoreImagePhotoEditingService` is the image-processing boundary. It owns:

- Image decoding and orientation handling
- Preview downscaling
- Brightness, contrast, and saturation processing
- Full-resolution rendering
- HEIC encoding with JPEG fallback

The service exposes only the `PhotoEditingService` protocol to the manager.

## Dependency injection

`DIContainer` is the composition root for the live application:

```text
PhotoKitPhotoLibraryRepository ─┐
                               ├─> MainPhotoManager ─> MainViewModel
CoreImagePhotoEditingService ───┘
```

`TestEditorApp` owns the container and passes its `mainViewModel` to `MainView`.

The container creates dependencies; it is not passed through the view hierarchy as a service locator. Feature code receives only the dependency it needs.

Tests use the same initializers with mock implementations of `PhotoLibraryRepository`, `PhotoEditingService`, and `MainPhotoManaging`.

## Application state

The main screen has two states:

```text
library
   |
   | successful photo import
   v
editor(MainEditorViewState)
   |
   | successful save or cancel
   v
library
```

`MainEditorViewState` contains only data needed to render the editor:

- Preview image
- Current adjustment values
- Saving progress

Errors and successful-save confirmation are represented by `MainAlertState`.

## Import workflow

```text
User taps Choose Image
        |
        v
MainViewModel.uploadTapped()
        |
        v
MainPhotoManager prepares authorization
        |
        v
MainView presents PhotosPicker
        |
        v
MainView converts PhotosPickerItem to PhotoPickerSelection
        |
        v
MainViewModel sets isImportingPhoto = true
        |
        v
Repository loads full image data
        |
        v
Editing service renders reduced preview
        |
        v
Manager creates editing session
        |
        v
ViewModel enters editor state
```

`isImportingPhoto` tracks the actual import and initial preview operation. It does not track picker presentation, which can complete too quickly to produce a visible loading state.

## Live editing workflow

The editor currently supports:

- Brightness: `-1...1`
- Contrast: `0.25...4`
- Saturation: `0...2`

The slider updates its local value immediately. Each value is sent to the ViewModel for a live preview, but the ViewModel allows only one render at a time. If more values arrive during a render, intermediate values are replaced with the newest pending command.

```text
Slider values: 0.10 -> 0.12 -> 0.18 -> 0.25
                    render 0.10
                    pending value becomes 0.25
                    render 0.25
```

This prevents an unbounded task queue and stale previews while keeping the control responsive.

`MainPhotoManager` performs defensive range clamping before updating its editing session. The Core Image service receives validated adjustment values.

## Concurrency model

- SwiftUI and `MainViewModel` are main-actor isolated.
- The manager coordinates asynchronous work through async/await.
- Core Image rendering runs through a dedicated `CoreImageRenderer` actor.
- The renderer serializes access to its shared `CIContext`.
- The main actor suspends while rendering instead of doing pixel work itself.
- PhotoKit completion-handler APIs are bridged to async/await with checked continuations.

Preview processing uses a maximum dimension of 1280 pixels. Downscaling happens before color adjustments so interactive rendering processes fewer pixels.

## Save workflow and image quality

```text
User taps Save
        |
        v
ViewModel marks editor as saving
        |
        v
Manager requests export using original ImportedPhoto data
        |
        v
Core Image applies current adjustments at full resolution
        |
        v
Service encodes HEIC or falls back to JPEG
        |
        v
Repository requests add permission and creates PHAsset
        |
        v
Manager clears editing session
        |
        v
ViewModel returns to library and presents success alert
```

The preview is never used as the export source. Unless a future operation intentionally changes dimensions, the output retains the imported image's oriented pixel resolution.

Export uses maximum lossy-compression quality. Pixel dimensions are preserved, but re-encoding can still change file size, codec characteristics, color representation, and metadata.

## Error handling

Infrastructure errors are prevented from leaking directly into presentation logic where possible:

- Known `PhotoEditorError` values are preserved.
- Unknown import or preview failures are mapped to `failedToLoad`.
- Unknown export or repository failures are mapped to `failedToSave`.
- The ViewModel converts errors into titled `MainAlertState` values.

The editor remains open after a failed save so the user can retry or cancel.

## Testing strategy

### ViewModel tests

ViewModel tests inject `MockMainPhotoManager` and verify:

- Picker presentation
- Nil and successful selection handling
- Editor state updates
- Import, edit, and save errors
- Successful-save confirmation
- Cancellation behavior

The PhotosUI adapter remains in `MainView`, so ViewModel tests use `PhotoPickerSelection` without constructing system `PhotosPickerItem` values.

### Manager tests

Manager tests inject mock repository and editing service implementations and verify:

- Authorization decisions
- Session creation
- Adjustment clamping
- Export and save orchestration
- Error mapping
- Session clearing after cancellation

### Core Image tests

Core Image tests use generated in-memory images and verify:

- Preview dimension limits
- Full-resolution export dimensions
- Invalid-data errors

### PhotoKit testing

PhotoKit behavior is mocked in isolated unit tests. Permission dialogs, iCloud downloads, and photo-library mutations require simulator or physical-device integration tests because they depend on external system state.

## Current limitations

- Only still images are supported.
- Available adjustments are brightness, contrast, and saturation.
- Zoom, rotation, crop, filters, and undo/redo are not implemented.
- Edited-photo history is not persisted or displayed.
- Saved images are added directly to the system library rather than a custom album.
- Live Photos, RAW workflows, animation, depth, and auxiliary resources are not preserved.
- EXIF metadata, location metadata, and original adjustment history are not copied to exported images.
- iCloud-backed imports require network access.
- System Photos picker and permission behavior require integration testing.

## Extension points

Future editing tools should follow the existing dependency direction:

1. Add a domain adjustment or command.
2. Validate its business range in `MainPhotoManager`.
3. Implement rendering in `PhotoEditingService`.
4. Add presentation state and controls without introducing repository access into the ViewModel or views.

Potential additions include exposure, temperature, filters, crop, flip, undo/redo history, edited-photo history, and metadata-preserving export.
