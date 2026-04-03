# metal-rendered-grid

Metal-rendered masonry layout with 120fps spring physics, neuroscience-informed spatial organization, content-first card design, and ProMotion support. CPU computes layout (sequential column-packing), GPU renders (parallel instanced drawing + spring physics).

## ADDED Requirements

### Requirement: Masonry Layout with Cognitive Salience Ordering

The app MUST compute masonry column-packing layout on CPU (sequential algorithm) with cards pre-sorted by cognitive salience score. The salience score MUST combine: recency (0.45 weight, exponential decay tau=1 week), access frequency (0.25, log-scaled), tag relevance to recent searches (0.20), and embedding cluster centrality (0.10). Highest-salience cards MUST land in the top-left quadrant, creating a natural F-pattern scanning order.

#### Scenario: F-pattern emerges from salience sorting

- **Given** 100 cards with varying salience scores
- **When** the layout engine computes positions
- **Then** the highest-salience card is placed top-left (column 0, row 0)
- **And** the second-highest is placed in the next available top position
- **And** layout computation completes in < 0.1ms on CPU
- **And** cards are packed into 2-4 columns (responsive to screen width)

### Requirement: Bento Grid with Hero Card Sizing

The app MUST support variable card sizes: hero cards (2x column span) and standard cards (1x). A card MUST be promoted to hero when: (a) it is the most recently saved card, OR (b) it is in the top 2 by salience score AND has an image AND score > 0.6, OR (c) it has been accessed 5+ times AND has an image. Maximum 3 hero cards per viewport.

#### Scenario: Recent card appears as hero

- **Given** the user just saved a new card with an image
- **When** the grid re-layouts
- **Then** the new card spans 2 columns at the top of the grid
- **And** no more than 3 hero cards are visible in the initial viewport

### Requirement: Cluster-Aware Column Packing

The layout algorithm MUST prefer placing cards from the same semantic cluster in adjacent columns. When placing a card, the algorithm MUST first check columns whose most recent card shares the same cluster ID, then fall back to the globally shortest column. This creates gestalt proximity — semantically related cards cluster spatially.

#### Scenario: Related cards cluster together

- **Given** 10 cards about "SwiftUI" and 10 cards about "cooking" with distinct clusters
- **When** the layout engine places all 20 cards
- **Then** SwiftUI cards predominantly appear in adjacent columns
- **And** cooking cards predominantly appear in their own adjacent columns
- **And** the user perceives two visual groups without explicit folder boundaries

### Requirement: Content-First Card Compositing

Each card MUST be rendered as a Metal-composited tile with layers (bottom to top): card background (16pt corner radius) → 3px left platform accent border (13pt inner concentric radius) → full-bleed image (edge-to-edge, no padding) → gradient scrim (transparent to 65% black over bottom 45%) → title text overlaid on scrim (SF Pro Semibold 15pt, white, 2 lines max) → tag pills below image (translucent hash-colored, max 4) → 1px outline at 10% black opacity.

#### Scenario: Card renders with Apple TV+ aesthetic

- **Given** a card with a landscape image and title "SwiftUI Navigation Patterns"
- **When** the Metal render pass composites the tile
- **Then** the image fills edge-to-edge with no padding
- **And** a gradient scrim darkens the bottom 45%
- **And** the title is readable in white over the scrim
- **And** 3 tag pills appear below the image in translucent colored backgrounds
- **And** a 1px black outline at 10% opacity defines the card edge
- **And** a 3px left border shows the platform color

### Requirement: Spatial Memory Preservation

The app MUST persist card positions as normalized (0-1) coordinates (`spatialHintX`, `spatialHintY`) in SwiftData. On re-layout, the system MUST blend 70% new salience-based position with 30% previous position, allowing users to build spatial memory of where cards live.

#### Scenario: Card stays near its remembered position

- **Given** a card was previously displayed at the bottom-right of the grid
- **When** the grid re-layouts after a new card is saved
- **Then** the card's new position is blended: 70% salience-computed + 30% previous
- **And** the card moves slightly but remains in the bottom-right area
- **And** the user can rely on spatial memory to find it

### Requirement: Metal Card Tile Rendering

Each card MUST be rendered as a Metal texture composited in a single render pass: image texture + title text texture + tag pills + border + shadow. The render pass MUST avoid per-card draw calls — use instanced rendering for all visible cards.

#### Scenario: Render 24 visible cards in one draw call

- **Given** 24 cards are visible in the viewport
- **When** the Metal render pass executes
- **Then** all 24 cards are rendered via instanced drawing (1 draw call, 24 instances)
- **And** each instance samples its card texture, applies border color, and composites shadow
- **And** the frame completes in < 4ms (targeting 120fps = 8.3ms budget)

### Requirement: GPU Spring Physics Compute Shader

All card animations (entrance, exit, reorder) MUST be computed on GPU using a Metal compute shader that evaluates spring differential equations. The shader MUST update position, velocity, and scale for all animating cards in a single dispatch per frame.

#### Scenario: 24-card staggered entrance

- **Given** 24 cards need to animate from `opacity: 0, translateY: 12pt, scale: 0.97` to resting state
- **When** the spring compute shader runs each frame
- **Then** it evaluates the spring equation for all 24 cards in one dispatch
- **And** stagger delay is encoded as per-card start time offset (40ms between cards)
- **And** spring parameters map to SwiftUI: `response: 0.4, dampingFraction: 0.7`
- **And** frame rate stays at 120fps throughout the animation

### Requirement: ProMotion Adaptive Frame Rate

The app MUST use `CADisplayLink` with ProMotion support to render at the display's native refresh rate (120fps on ProMotion, 60fps on non-ProMotion). During idle (no scroll, no animation), the frame rate MUST drop to minimum to save battery.

#### Scenario: Scroll at 120fps on iPhone 15 Pro

- **Given** the user scrolls the masonry grid on a ProMotion display
- **When** `CADisplayLink` fires at 120Hz
- **Then** Metal renders each frame within 8.3ms budget
- **And** zero frames are dropped during smooth scroll

#### Scenario: Idle battery conservation

- **Given** the user stops scrolling and no animations are active
- **When** 200ms pass with no input
- **Then** the `CADisplayLink` preferred frame rate drops to minimum
- **And** GPU utilization drops to near zero

### Requirement: Gesture-Driven Card Interactions

Cards MUST respond to touch gestures with GPU-computed physics:
- **Tap**: Spring scale to 0.97 on touch down, spring back on release
- **Long press**: Scale to 0.95, show context menu with spring animation
- **Swipe** (serendipity): Momentum-based card exit with velocity-proportional duration

All gesture responses MUST be computed in the spring physics shader — no CPU-side animation.

#### Scenario: Tap feedback at 120fps

- **Given** the user taps a card
- **When** touch begins
- **Then** the spring shader updates the card's scale target to 0.97
- **And** the spring equation drives the scale transition over ~100ms
- **And** on touch end, the target resets to 1.0 and the spring settles
- **And** the entire interaction renders at 120fps with zero CPU layout

### Requirement: Card Image Texture Pipeline

Card images MUST be decoded off the main thread, converted to Metal textures via `MTKTextureLoader`, and cached in a texture atlas. Visible card textures MUST be loaded with priority; off-screen textures MUST be evicted under memory pressure.

#### Scenario: Smooth scroll with image loading

- **Given** the user scrolls through 100 cards with images
- **When** cards enter the viewport
- **Then** their images are decoded on a background queue
- **And** converted to Metal textures via `MTKTextureLoader`
- **And** added to the texture cache
- **And** scroll remains at 120fps during texture loading (placeholder color shown until ready)

#### Scenario: Memory pressure eviction

- **Given** 500 card textures are cached (~200MB)
- **When** the system sends a memory warning
- **Then** off-screen textures are evicted (LRU)
- **And** visible textures are preserved
- **And** evicted textures are re-decoded when scrolled back into view

### Requirement: Modal Spring Animations via Metal

Modals (Add sheet, Card Detail) MUST animate with spring physics rendered by Metal:
- **Open**: backdrop opacity fade + content spring from `scale: 0.92, translateY: 20pt` to resting
- **Close**: reverse with faster spring (`response: 0.25`)
- Backdrop blur MUST use `UIVisualEffectView` (system-composited, not custom shader)

#### Scenario: Card Detail modal opens

- **Given** the user taps a card in the grid
- **When** the detail modal presents
- **Then** the card image morphs from grid position to detail position (shared element)
- **And** spring physics drive the transition (`response: 0.35, dampingFraction: 0.75`)
- **And** the backdrop blur fades in over 150ms
- **And** the transition renders at 120fps

### Requirement: Tag Pill GPU Rendering

Tag pills on cards MUST be rendered as part of the Metal card tile — not as separate SwiftUI views. Each tag is a colored rectangle with text rendered via `MTLTextureDescriptor` from a pre-rasterized glyph atlas.

#### Scenario: Tags render as part of card texture

- **Given** a card has 5 tags
- **When** the card texture is composited
- **Then** tag pills are drawn directly in the Metal render pass
- **And** tag colors use the same 8-color deterministic palette (hash-based)
- **And** no SwiftUI view hierarchy is created for individual tags within the grid
