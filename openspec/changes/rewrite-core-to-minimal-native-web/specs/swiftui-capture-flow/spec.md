# swiftui-capture-flow

Share Sheet extension + in-app URL input for instant card creation with haptic feedback.

## ADDED Requirements

### Requirement: Share Sheet Extension Capture

The app MUST provide an iOS Share Sheet extension that accepts URLs from any app (Safari, Twitter, Instagram, etc.), creates a Card in the shared SwiftData container with `processing: true`, provides haptic confirmation (`UINotificationFeedbackGenerator.success`), and dismisses within 300ms.

#### Scenario: Save tweet from Twitter app

- **Given** the user is reading a tweet in the Twitter app
- **When** they tap Share → "Save to Brain"
- **Then** a Card is created in SwiftData with `type: .social`, `url`, `processing: true`
- **And** haptic success feedback fires
- **And** the Share Sheet dismisses within 300ms
- **And** the main app's background enrichment pipeline picks up the card

### Requirement: In-App URL Paste Input

The app MUST provide an in-app Add view (triggered by FAB or + button) that accepts URL paste, note text, or image from camera roll. URL detection MUST be automatic — pasting a URL switches to link mode, plain text switches to note mode.

#### Scenario: User pastes a URL in-app

- **Given** the user taps the FAB on the home screen
- **When** the Add sheet presents with spring animation
- **And** the user pastes `https://youtube.com/watch?v=xyz`
- **Then** the input auto-detects link mode
- **And** a Card is created with `type: .video`, `url`, `processing: true`
- **And** the sheet dismisses with spring physics
- **And** the card appears in the grid with the AnalyzingIndicator

### Requirement: Batch URL Capture

The app MUST support pasting multiple newline-separated URLs and creating one Card per URL independently. Progress MUST be shown per-URL with a completion counter.

#### Scenario: Batch save 5 URLs

- **Given** the user pastes 5 newline-separated URLs
- **When** they tap "Save All"
- **Then** 5 Cards are created concurrently via Swift structured concurrency (`TaskGroup`)
- **And** a progress indicator shows "3/5 saved" as each completes
- **And** each card appears in the grid as it's created

### Requirement: Image Capture from Camera Roll

The app MUST support selecting images from the camera roll via `PhotosPicker` with a 20MB size limit. Images MUST be stored locally in the app's container (not referenced by Photos library URL) and the card created with `type: .image`.

#### Scenario: Save image from camera roll

- **Given** the user taps the image icon in the Add sheet
- **When** they select a 3MB JPEG from the camera roll
- **Then** the image is copied to the app container
- **And** a Card is created with `type: .image`, `imageData` populated
- **And** on-device enrichment classifies the image via Core ML vision model

### Requirement: Optimistic Grid Insertion

The app MUST insert the new card into the masonry grid immediately after SwiftData write, before enrichment completes. The card MUST render with the processing indicator and any user-provided tags. SwiftData's `@Query` observation MUST drive the update — no manual state management.

#### Scenario: Card appears instantly

- **Given** the user saves a URL
- **When** the SwiftData write completes (< 1ms)
- **Then** the `@Query` observation triggers a grid update
- **And** the card appears in the Metal-rendered grid within one frame (8.3ms at 120fps)
- **And** the card shows the AnalyzingIndicator
