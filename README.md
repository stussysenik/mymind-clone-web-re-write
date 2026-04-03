# Diamond

Local-first visual bookmarking for iPhone and iPad, rebuilt as a native SwiftUI app with on-device intelligence, cognitive layout, and a path toward Core ML / Gemma-backed enrichment.

## Table of Contents

1. [Overview](#overview)
2. [Current Status](#current-status)
3. [Current UI](#current-ui)
4. [Repository Layout](#repository-layout)
5. [Getting Started](#getting-started)
6. [Testing](#testing)
7. [Documentation](#documentation)
8. [Review Gates](#review-gates)

## Overview

Diamond is the native rewrite of the earlier web-based MyMind-style knowledge tool. The direction is explicit:

- local-first capture
- on-device enrichment
- privacy by default
- SwiftUI-first product surface
- Metal-aware rendering path
- human-memory-informed layout and retrieval

The current codebase already includes:

- SwiftData models for cards and spaces
- cognitive salience scoring
- masonry layout computation
- semantic clustering
- local capture flow for URL and note input
- card detail with access tracking, inline title/tag editing, and related-card ranking
- automatic queued-card enrichment
- model backend preference plumbing for Apple fallback, Core ML, and Gemma-ready assets

## Current Status

This repository is in active construction, not final polish.

What is real today:

- `swift build` passes
- `swift test` passes
- OpenSpec validation passes
- the app package can be compiled as a native target
- a generated Xcode project and native smoke-test harness are included
- deterministic seeded UI automation covers home, settings, and card-detail navigation
- the home feed renders media-aware cards with bundled seed artwork, scraped preview URL support, and denser visual ranking than the earlier gradient-only placeholder feed

What is still incomplete:

- no production Metal renderer yet
- no real Core ML classifier asset checked in yet
- no converted Gemma 4 model asset or tokenizer/runtime loop yet
- Spaces, Discover, and Graph are still placeholder surfaces
- Share Extension target is scaffold-only

## Current UI

Current simulator snapshots from the dedicated automation device after the latest native review pass:

![Diamond home feed](docs/screenshots/home-iphone-16-pro.png)

Card detail:

![Diamond card detail](docs/screenshots/detail-iphone-16-pro.png)

Settings:

![Diamond settings](docs/screenshots/settings-iphone-16-pro.png)

## Repository Layout

- [Diamond](./Diamond): native app code, XcodeGen project spec, tests, and automation harnesses
- [openspec](./openspec): product change proposal, design, tasks, and spec deltas
- [VISION.md](./VISION.md): product and interaction intent
- [TECHSTACK.md](./TECHSTACK.md): stack decisions and constraints
- [ROADMAP.md](./ROADMAP.md): staged delivery plan

## Getting Started

### Swift Package Validation

```bash
cd Diamond
swift build
swift test
```

### Generate the Xcode Project

```bash
cd Diamond
xcodegen
```

That generates `Diamond.xcodeproj`, which enables Flowdeck and Maestro-native workflows.

### Initialize Flowdeck

```bash
cd Diamond
flowdeck init --workspace Diamond.xcodeproj --scheme Diamond --simulator "iPhone 16 Pro"
```

## Testing

### Fast Local Validation

```bash
cd Diamond
swift test
```

### Flowdeck Native Build

```bash
cd Diamond
flowdeck build --workspace Diamond.xcodeproj --scheme Diamond --simulator "iPhone 16 Pro"
```

### Flowdeck Native Test Run

```bash
cd Diamond
flowdeck test --workspace Diamond.xcodeproj --scheme Diamond --simulator "iPhone 16 Pro"
```

### Maestro Smoke Flow

```bash
cd Diamond
maestro test maestro/smoke.yaml --platform ios
```

### Playwright / Cypress

This repository does not currently expose a real web UI, so Playwright and Cypress are not the truthful primary harnesses yet. Native verification is currently centered on:

- Swift Testing
- XCTest / XCUITest
- Flowdeck
- Maestro

If a web preview, docs surface, or embedded web console is added later, Playwright and Cypress should become part of the review gate.

## Documentation

- [VISION.md](./VISION.md)
- [TECHSTACK.md](./TECHSTACK.md)
- [ROADMAP.md](./ROADMAP.md)
- [Worklog: 2026-04-03](./docs/WORKLOG-2026-04-03.md)

## Review Gates

Before I hand this to you for human review, I’m treating these as mandatory:

1. `swift build`
2. `swift test`
3. `openspec validate rewrite-core-to-minimal-native-web --strict --no-interactive`
4. Xcode project generation via `xcodegen`
5. Flowdeck detection of the generated project
6. Native smoke automation through XCTest and Maestro
