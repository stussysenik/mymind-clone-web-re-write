# local-first-storage

SwiftData persistence with on-device vector search (vDSP), full-text filtering, and optional Elixir multi-device sync. Privacy-first: all data stays on device by default.

## ADDED Requirements

### Requirement: SwiftData Card and Space Models

The app MUST define SwiftData `@Model` classes for Card and Space that preserve the semantics of the source Prisma schema. Cards MUST store embeddings as `[Float]` arrays. Metadata MUST be a `Codable` struct (not raw JSON).

#### Scenario: Card model matches source schema

- **Given** the SwiftData Card model
- **When** a card is created with all fields populated
- **Then** it persists to the local SQLite store
- **And** all fields match the source Prisma schema semantics: id (UUID), type, title, content, url, imageData, embedding, metadata, tags, createdAt, updatedAt, deletedAt, archivedAt

### Requirement: SwiftData Query-Driven UI Updates

All list views (home grid, archive, trash, spaces) MUST use SwiftData `@Query` property wrappers for automatic observation. When a card is created, updated, or deleted, the view MUST update automatically without manual state management.

#### Scenario: New card triggers grid update

- **Given** the home grid is displaying 24 cards via `@Query`
- **When** a new card is written to SwiftData
- **Then** the `@Query` observation fires
- **And** the Metal grid re-renders with the new card included
- **And** no manual `objectWillChange` or notification is needed

### Requirement: Soft Delete and Archive Semantics

The app MUST implement soft delete (`deletedAt`) and archive (`archivedAt`) with the same semantics as the source:
- Default view: `deletedAt == nil && archivedAt == nil`
- Archive view: `archivedAt != nil && deletedAt == nil`
- Trash view: `deletedAt != nil`
- Restore: clear `deletedAt`
- Permanent delete: remove from SwiftData

#### Scenario: Archive and restore flow

- **Given** a card in the default view
- **When** the user archives it
- **Then** `archivedAt` is set to `Date.now`
- **And** the card disappears from the home grid and appears in archive
- **When** the user restores it
- **Then** `archivedAt` is set to `nil`
- **And** the card reappears in the home grid

### Requirement: App Group Shared Container

The SwiftData store MUST be in an App Group container shared between the main app and the Share Sheet extension. Both targets MUST use the same `ModelContainer` configuration.

#### Scenario: Share extension writes, main app reads

- **Given** the Share extension saves a card to the shared SwiftData container
- **When** the user opens the main app
- **Then** the card is immediately visible in the grid via `@Query`
- **And** enrichment begins in the main app's background pipeline

### Requirement: Optional Elixir Sync

The app MUST support optional multi-device sync via the Elixir backend. Sync MUST be opt-in (Settings → Enable Sync). When enabled:
- Device sends cards modified since last sync timestamp
- Elixir merges using last-writer-wins per field
- Tag conflicts: union merge
- Sync runs on app foreground and every 5 minutes while active

#### Scenario: Sync two devices

- **Given** device A saves a card and device B has sync enabled
- **When** device B syncs with the Elixir backend
- **Then** the new card from device A appears on device B
- **And** tags from both devices are union-merged
- **And** the most recent `updatedAt` wins for other fields

#### Scenario: Sync disabled by default

- **Given** a fresh app install
- **Then** sync is disabled
- **And** no network requests are made to any backend
- **And** all data stays exclusively on-device

### Requirement: Local Image Storage

Card images MUST be stored in the app container's file system (not in SwiftData blob). SwiftData stores a file path reference. Images MUST be HEIC-compressed for storage efficiency.

#### Scenario: Image stored locally

- **Given** a card with a scraped image
- **When** the image is downloaded during enrichment
- **Then** the image is HEIC-compressed and written to `AppContainer/Images/{cardId}.heic`
- **And** the Card model stores the file path
- **And** no image data is sent to any server
