# gtex62-tri-hud

Design & Implementation Notes (Working Reference)

---

## 1. Project Overview

**gtex62-tri-hud** is a Conky suite designed as a cohesive sci-fi / technical desktop interface with an **asymmetrically docked subsystems**.

It is a redesign (not a fork) of **gtex62-clean-suite** and a sibling to **gtex62-tech-hud**, reusing their proven backend (scripts + data acquisition + shared Lua utilities), while introducing:

- A new visual chassis with **modular docking**
- A **linear time system** (year line + 31-day strip) anchored on "now"
- A two-tier weather model:
  - **Everyday weather** in the central core
  - **Advanced aviation weather** via station model + METAR/TAF

Primary goals:

- Instrument-like behavior without visual noise
- “Eye-candy” that remains data-driven and readable
- Strong hierarchy: core state first, supporting data second
- Theming that can radically change mood without changing geometry

---

## 2. Core Design Principles

### Visual language

- Industrial / sci-fi instrumentation
- Thin strokes, brackets, stepped rails, angled corners
- Modular chassis: **core + docked modules**
- Negative space is intentional
- No heavy glow; prefer subtle alpha layering

### Philosophy

> Design an instrument, not a widget.
>
> A calm layout is a feature. Motion is budgeted and purposeful.

---

## 3. Theme & Palette System

The suite supports at least two palette experiences (one switch in `theme.lua`):

### Palette A: Day / Neutral (long-term use)
- Grey structure, subtle contrast
- Seasonal tint is subtle and atmospheric
- Intended for extended desktop use without fatigue

### Palette B: Tactical / Red (high-impact)
- Red chassis elements on black
- High visual separation and “powered system” mood
- Intended as an alternate experience without changing layout

### Seasonal tint behavior
Seasonal tint exists in both palettes, but where it applies may differ:

- Neutral: can wash background and/or module fills subtly
- Tactical: seasonal tint should be constrained (e.g., only within weather surfaces) to avoid muddy color mixing

Season tint mapping (conceptual):
- Winter: bluish
- Spring: yellowish
- Summer: greenish
- Autumn: reddish

---

## 4. Layout Architecture

### Core anchor
The entire HUD is anchored to a single center reference point (the tri-core "center"). Scaling and positioning derive from this anchor to preserve stability across resolutions.

### Zones
- **Top:** Linear time instruments (year line + 31-day strip)
- **Center:** Tri-core module (identity + quick weather + speed snapshot)
- **Left dock:** Network instrumentation + Station Model (advanced weather)
- **Right dock:** System instrumentation + METAR / TAF text blocks
- **Bottom dock (optional):** pfSense panel / graphs / access points (advanced profile)

### Asymmetry rule
Asymmetry is allowed and preferred for interest, but the **time spine and tri-core remain visually dominant**.

---

## 5. Linear Time System (Identity Feature)

This suite replaces the circular calendar aesthetic with a **linear system** while preserving the “now is truth” behavior.

### 5.1 Year line (months)
- Months displayed along a single horizontal line
- A vertical “now” marker (maroon) moves slowly through the year
- Month boundaries exist but are not visually heavy

### 5.2 31-day strip (always 31 days)
- Always displays exactly 31 days
- Current day is always centered
- Shows weekday letter on top row, date on bottom row
- Weekends (S/S) in alternate color

### 5.3 Season label + seasonal background
- Only the **current season label** is visible
- Season regions have a tinted background band
- A small “gap” between seasons is allowed (transition breathing space)
- The system embraces splits rather than fighting them:
  - No awkward partial labels crossing module edges
  - Option: suppress labels at split boundaries to preserve typography cleanliness

### Time movement budget
- The year marker moves continuously (daily increments)
- The 31-day strip slides one position per day
- No other part of the HUD should animate unless it carries meaning

---

## 6. Weather System (Two-Tier Model)

### 6.1 Everyday weather (central core)
- Icon + temp + compact multi-day forecast
- Designed for glance-level interpretation (civilian layer)

### 6.2 Advanced weather (station model)
- Separate module labeled STATION MODEL
- Aviation/meteorological layer (technical)
- Surface can share seasonal tint background to unify theme (as in tech-hud)

### 6.3 METAR / TAF panels
- Right dock contains METAR and TAF blocks as text
- Monospace recommended for alignment and readability
- These are supporting diagnostics, not the identity centerpiece

---

## 7. Speed Test Snapshot (Event-Driven Diagnostic)

A speed test result is treated as a **snapshot**, not live telemetry.

### Display
- Large download number (e.g., 521)
- Under it: `D  Δ±N`
  - `D` = days since last test (single digit 0–7, clamped)
  - `Δ` = deviation from paid tier baseline (download only)

### Configuration
- User enters paid tier in `theme.lua` or config file
- Fallback default: **500 down / 40 up**
- Only download is displayed in this module for cleanliness

### Intent
- If `Δ` is negative, user runs an external browser test to verify ISP degradation
- History may be retained in a rolling cache/log for later (optional)

---

## 8. Module Semantics

### Network module
- Qualitative min/mid/max style indicators are acceptable (arrows without numeric equivalents)
- Emphasize “state and shape” rather than full monitoring dashboards

### System module
- CPU/GPU/RAM/containers are largely stable; presented as status bars
- Avoid turning the suite into a task manager

### pfSense module (optional advanced/profile)
- Docked bottom module
- Can show minimal graphs, VLAN summary, AP status
- Must not overwhelm the tri-core

---

## 9. Resolution & Scaling Strategy

### Core strategy
- Same approach as tech-hud: scale from the core anchor.
- Geometry is computed in a design coordinate space and scaled outward.

### External widgets (notes / music / lyrics / sitrep variants)
- Known tradeoff: externals may drift with aspect ratio changes
- Provide user-adjustable `x/y` offsets
- Recommendation: support a “dock-relative” default (anchored to core) plus user offsets

### Stroke / font rules
- Use discrete stroke tiers (avoid fractional blur)
- Clamp font sizes or provide scale presets:
  - Compact (1080p)
  - Medium (1440p)
  - Large (4K)

---

## 10. Draw Architecture (Lua / Cairo)

### Important concept
The **interface lines / chassis geometry** should live in its own Lua module for reusability and theme-driven recoloring.

Design goal:
- Nothing should visually sit “in front of” the chassis lines; they are the base plate.
- Panels, fills, and rails are drawn first; text and icons sit above.

Recommended approach:
- `lua/ui/chassis.lua` (or similar)
  - All rails, stepped outlines, angled corners, cutouts
  - Color driven entirely by theme palette
- Widgets/modules draw into defined bounds after chassis render

---

## 11. Repo / Folder Structure (Matches clean-suite / tech-hud Patterns)

Proposed structure:

- `conky/`
  - `tri-hud.conky.conf` (main)
  - `tri-hud-*.conky.conf` (optional variants)
- `theme/`
  - `theme.lua` (single source of truth)
  - `palettes.lua` (Day/Neutral + Tactical/Red)
- `lua/`
  - `main.lua` (entry)
  - `ui/`
    - `chassis.lua` (interface rails + geometry)
    - `layout.lua` (module bounds computed from anchor + scale)
  - `widgets/`
    - `network.lua`
    - `system.lua`
    - `weather_core.lua`
    - `station_model.lua`
    - `metar_taf.lua`
    - `pfsense.lua` (optional)
  - `lib/` (copied/modified engine from clean-suite/tech-hud)
    - `draw.lua`
    - `format.lua`
    - `time.lua`
    - `scale.lua`
    - `io.lua` (cache read/write helpers)
- `scripts/`
  - (copied/modified acquisition scripts from existing suites)
  - `speedtest_snapshot.*` (writes cache)
  - weather fetchers / parsers
  - pfsense fetchers (optional)
- `cache/` (runtime; gitignored)
- `assets/`
  - icons, glyphs (if used)
- `docs/`
  - `design.md`
  - screenshots

---

## 12. Implementation Plan (Phased)

### Phase 1 — Repo skeleton + engine reuse
- Create project repo
- Copy minimal backend scripts/Lua from clean-suite/tech-hud
- Confirm Conky loads + draws a blank chassis

### Phase 2 — Chassis + layout bounds
- Build `chassis.lua` and `layout.lua`
- Anchor + scale working across 1080p/1440p/4K
- Validate stroke crispness

### Phase 3 — Time system
- Year line + 31-day strip
- Weekend coloring
- Season band + label + gap behavior

### Phase 4 — Core modules
- Everyday weather in tri-core
- Speed test snapshot module (cache-driven)

### Phase 5 — Docks
- Network + System
- Station model
- METAR/TAF

### Phase 6 — Optional advanced blocks
- pfSense panel
- AP summary
- Any additional “advanced profile” widgets

### Phase 7 — Polish + theming
- Day/Neutral vs Tactical/Red palette switch
- Seasonal tint logic per palette
- README + install + scaling presets

---

## 13. README Planned Sections

- Overview (what tri-hud is)
- Design philosophy (instrument mindset)
- Modules (what’s included)
- Themes (Day vs Tactical)
- Scaling & resolution support
- Configuration (tier baseline, seasonal tint, offsets)
- Installation
- Troubleshooting

---

## 14. Status

Design phase: active (layout + palette + module plan defined)

Next step: implement chassis + layout bounds first, then time spine.

---

End of document.
