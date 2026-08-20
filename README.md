# TestEditor

TestEditor is a lightweight SwiftUI photo editor for iOS. It imports an image through the system Photos picker, provides live brightness, contrast, and saturation adjustments, and saves a new edited image to the user's photo library.

The app uses MVVM with clean dependency boundaries, async/await, Observation, PhotoKit, and Core Image. It has no third-party dependencies.

## Requirements

- macOS with Xcode 26 or newer
- iOS 26 or newer
- An iOS Simulator or physical iPhone/iPad
- At least one image available to the selected device

## Setup

1. Clone or download the repository.
2. Open `TestEditor.xcodeproj` in Xcode.
3. Select the `TestEditor` scheme.
4. Choose an iOS 26 simulator or connected device.
5. For a physical device, open **Signing & Capabilities** and select your development team.
6. If necessary, replace `com.editor.test.TestEditor` with a bundle identifier your team can sign.

No package installation, API key, backend, or other configuration is required.

The generated Info.plist already includes photo-library read and add usage descriptions. The app requests read/write authorization while preparing the picker and requests add-only authorization when saving.

## Running the app

Press **Command-R** in Xcode or select **Product > Run**.

After the app launches:

1. Tap **Choose Image**.
2. Respond to the photo-library permission prompt if one appears.
3. Select an image from the system Photos picker.
4. The library screen displays **Importing...** while PhotoKit loads the image and Core Image creates the editor preview.
5. Adjust brightness, contrast, or saturation. Changes are rendered live.
6. Tap **Save** to create a new image in the photo library.
7. After a successful save, the app returns to the library screen and displays a confirmation alert.

To add images to a simulator, drag image files from Finder onto the running Simulator or import them through the simulator's Photos app.

## Running tests

### Xcode

Press **Command-U** or select **Product > Test**.

### Command line

First list the available simulator devices:

```sh
xcrun simctl list devices available
```

Then run the tests using one of the listed simulator names:

```sh
xcodebuild test \
  -project TestEditor.xcodeproj \
  -scheme TestEditor \
  -destination 'platform=iOS Simulator,name=<Simulator Name>,OS=latest'
```

For example, if it is installed:

```sh
xcodebuild test \
  -project TestEditor.xcodeproj \
  -scheme TestEditor \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=latest'
```

To compile the app and tests without launching a simulator:

```sh
xcodebuild build-for-testing \
  -project TestEditor.xcodeproj \
  -scheme TestEditor \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

### Test coverage

The unit tests currently cover:

- ViewModel picker, import, editing, save, cancellation, success, and error states
- Manager authorization decisions and editing-session lifecycle
- Brightness, contrast, and saturation range clamping
- Preview, export, and repository orchestration
- Core Image preview-size limiting
- Full-resolution Core Image export
- Invalid image-data handling

PhotoKit authorization and library mutation are isolated behind `PhotoLibraryRepository` and mocked in unit tests. They should be validated separately with simulator or device integration tests because they depend on system permission state and the user's photo library.

## Architecture

```text
MainView
   |
   v
MainViewModel                 Presentation state
   |
   v
MainPhotoManager             Business rules and orchestration
   |                    |
   v                    v
PhotoLibraryRepository  PhotoEditingService
   |                    |
   v                    v
PhotoKit               Core Image
```

`DIContainer` creates the live repository and editing service, injects them into `MainPhotoManager`, and injects the manager into `MainViewModel`. Unit tests replace these protocol implementations with test doubles.

Responsibilities are separated as follows:

- Views render state and forward user actions.
- `MainViewModel` prepares state for the UI and contains no editing or PhotoKit business logic.
- `MainPhotoManager` owns the import, adjustment, and save workflows.
- `PhotoKitPhotoLibraryRepository` owns authorization and photo-library input/output.
- `CoreImagePhotoEditingService` owns preview rendering and full-resolution export.

## Image processing

Editor previews have a maximum dimension of 1280 pixels. Slider events are coalesced so only one preview render runs at a time, and Core Image work runs on a dedicated actor rather than blocking the main actor.

Saving does not upscale the preview. The service renders again from the original imported image data, preserving the original oriented pixel resolution. Export prefers HEIC at maximum quality and falls back to JPEG when HEIC encoding is unavailable.

## Assumptions and limitations

- Only still images are supported.
- The editor currently provides brightness, contrast, and saturation.
- Zoom, rotation, cropping, filters, and undo/redo are not supported.
- Edited-photo history is not persisted or displayed in the app.
- Saved images are added directly to the system photo library rather than a custom album.
- Live Photos, video, animated images, RAW-specific processing, depth data, and auxiliary image resources are not preserved.
- Export re-encodes the image. The pixel resolution is preserved, but file size, codec, color representation, and compression characteristics may change.
- EXIF metadata, location metadata, and the original asset's adjustment history are not copied to the exported image.
- iCloud-backed photos require network access and can take longer to import.
- The system Photos picker remains usable when direct library access is limited or denied, but saving requires add permission.
- System photo-picker and permission flows are not deterministic enough for isolated unit tests and require simulator/device integration coverage.
