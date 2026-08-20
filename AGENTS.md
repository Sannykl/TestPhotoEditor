# PROJECT
iOS Photo Editor
SwiftUI
iOS 26+

Data:
- PhotoKit
- PhotosPicker where full library access isn't required

# ARCHITECTURE

View → ViewModel → Manager → Repository

Rules:
- ViewModel: UI state only
- Manager: business logic / orchestration
- Repository: PhotoKit IO
- ViewModel → Manager only
- Manager → Repository
- UI: @MainActor
- Async: async/await
- State: @Observable

# HARD RULES

- No business logic in ViewModel
- No Repository access from ViewModel
- No Combine
- No ObservableObject
- No @StateObject
- Single responsibility per type
- Do not treat limited Photos access as denied

# PHOTOKIT

Repository responsibilities:
- Authorization
- Fetch PHAsset
- Load image / image data
- Save edited images
- Delete/update assets when required
- Observe Photos library changes

Manager responsibilities:
- Photo loading workflow
- Editing workflow
- Export/save workflow
- Error mapping
- Business decisions

ViewModel responsibilities:
- Loading state
- Selection state
- Editor UI state
- Error presentation state