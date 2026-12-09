# gtex62-tri-hud

> **⚠️ Retired — no longer maintained.**
> This suite has been superseded by [`gtex62-tri-hud-e`](https://github.com/GTex62/gtex62-tri-hud-e),
> the core-native rebuild running on [`gtex62-core`](https://github.com/GTex62/gtex62-core). This repository
> stays up as-is — clone or download it freely — but it will receive no further commits, fixes, or releases.
> New installs should start with `gtex62-tri-hud-e` instead.

Conky suite focused on a full-width tactical chassis with top-row status rails, left/right telemetry meters, weather and aviation data, and a standalone diagnostics panel.

## Table of Contents

- [gtex62-tri-hud](#gtex62-tri-hud)
  - [Table of Contents](#table-of-contents)
  - [Screenshots](#screenshots)
    - [Tri-HUD 1](#tri-hud-1)
    - [Tri-HUD 2](#tri-hud-2)
    - [Tri-HUD 3](#tri-hud-3)
    - [Doctor Widget](#doctor-widget)
  - [Features](#features)
  - [Requirements](#requirements)
  - [Installation](#installation)
    - [1. Install Conky + dependencies](#1-install-conky--dependencies)
    - [2. Clone this repo](#2-clone-this-repo)
    - [3. Install fonts](#3-install-fonts)
  - [Quick Start](#quick-start)
  - [Folder Structure](#folder-structure)
  - [Customization](#customization)
  - [Layout Scaling](#layout-scaling)
  - [Widgets](#widgets)
    - [Main Chassis](#main-chassis)
    - [Calendar Linear (Top)](#calendar-linear-top)
    - [Top Row Containers (Tri-HUD)](#top-row-containers-tri-hud)
    - [Celestial Line (Top Middle)](#celestial-line-top-middle)
    - [Network Meters (Tri-HUD)](#network-meters-tri-hud)
    - [System Meters (Tri-HUD)](#system-meters-tri-hud)
    - [Station Model (METAR)](#station-model-metar)
    - [SLP Meter](#slp-meter)
    - [Weather Widget](#weather-widget)
    - [AP Pulse Nodes](#ap-pulse-nodes)
    - [Atmos Array (Tri-HUD)](#atmos-array-tri-hud)
    - [Nexus Array](#nexus-array)
    - [pfSense Meter Displays](#pfsense-meter-displays)
    - [Biome Array (Tri-HUD)](#biome-array-tri-hud)
    - [Font Probe (Eurostile)](#font-probe-eurostile)
    - [Doctor (Diagnostics)](#doctor-diagnostics)
  - [Troubleshooting](#troubleshooting)
  - [Performance Notes](#performance-notes)
  - [Compatibility](#compatibility)
  - [License](#license)

## Screenshots

### Tri-HUD 1

Dark mode with the tactical palette.

![Tri-HUD dark mode with tactical palette](screenshots/gtex62-tri-hud-1.png)

### Tri-HUD 2

Light mode with the midnight palette.

![Tri-HUD light mode with midnight palette](screenshots/gtex62-tri-hud-2.png)

### Tri-HUD 3

Dark mode with the midnight palette, with AP mode showing animations.

![Tri-HUD dark mode with midnight palette and AP mode animations](screenshots/gtex62-tri-hud-3.png)

### Doctor Widget

Standalone diagnostics panel.

![Doctor widget diagnostics panel](screenshots/doctor.png)

## Features

- Full-width Tri-HUD chassis with top-row status rails, center title/time readouts, and lower weather/station layers
- Top-row NETWORK and SYSTEM containers with local/UTC time, CPU temperature history, and optional speedtest snapshot readout
- Linear celestial line plus a top linear calendar strip with events and seasonal/DST markers
- Bottom weather HUD with forecast tiles, current conditions, METAR, TAF, advisories, solar, and air-quality hooks
- Left and right vertical meter stacks for network throughput/ping/VLAN status and system disk/GPU/CPU telemetry
- NEXUS ARRAY modes for animated AP activity, biome/atmos overlays, and pfSense-linked meter scaffolding
- Embedded station model with an SLP meter showing METAR pressure in inHg and hPa
- Theme-driven palette and mode switching (`dark`/`light`) with monitor targeting and layout scaling
- Standalone doctor widget for configuration, cache, dependency, and optional SSH wiring checks

## Requirements

Base requirements for the main chassis and its helper scripts:

Core:

- Conky with Lua + Cairo support (e.g., `conky-all` on Debian/Ubuntu/Mint)
- `fontconfig` (font detection helpers)

Common utilities (used by several widgets/scripts):

- `bash`, `curl`, `jq`
- `lua` (used by helper scripts that read theme values outside Conky)
- `lm-sensors` (temps; optional but recommended)

Optional:

- `python3` + `python3-ephem` (astronomy/event generation)
- SSH access to pfSense and/or APs (for AP and pfSense meter data)
- `feh` (used by `scripts/start-conky.sh` to apply suite wallpapers)
- Ookla `speedtest` CLI (only needed for `scripts/speedtest_snapshot.sh run`)

Fonts: Bundled fonts are installed by: scripts/install-fonts.sh.  Commercial fonts are optional and not included.  See [Install fonts](#3-install-fonts) for the helper script and [Troubleshooting](#troubleshooting) for Eurostile name updates.

Per-widget dependencies are called out in the [Widgets](#widgets) section.

## Installation

Install dependencies, clone the suite into your Conky config directory, and install the bundled fonts.

### 1. Install Conky + dependencies

Debian/Ubuntu/Mint example:

```bash
sudo apt update
sudo apt install -y conky-all fontconfig curl jq lm-sensors python3 python3-ephem
sudo sensors-detect || true
```

### 2. Clone this repo

```bash
mkdir -p ~/.config/conky
cd ~/.config/conky
git clone https://github.com/GTex62/gtex62-tri-hud.git
```

### 3. Install fonts

Run the helper to install bundled fonts and refresh the cache:

```bash
bash "$HOME/.config/conky/gtex62-tri-hud/scripts/install-fonts.sh"
```

Note: The script does not install commercial fonts (Eurostile LT Std Ext Two, Eurostile LT Std, Berthold City Light, Berthold City). If you have those installed, the helper will detect and use them.

## Quick Start

The normal interactive launch path is `scripts/launch-tri-hud.sh`, which prompts for light/dark mode and palette, then hands off to `scripts/start-conky.sh` for wallpaper selection and widget startup. For manual runs, launch the chassis and doctor panel directly.

- Copy the `config/*.example` files to their non-`.example` names as needed (`config/owm.env`, `config/owm.vars`, `config/pfsense.env`, `config/pfsense.vars`, `config/ap_ipmap.csv`, `config/events_extra.txt`) and set the values inside.
- Set `CONKY_SUITE_DIR` and `CONKY_CACHE_DIR` in `scripts/conky-env.sh` if your install path or cache location differs from the defaults.
- Launch the main suite with `bash "$CONKY_SUITE_DIR/scripts/launch-tri-hud.sh"`.
- Lower-level launcher: `bash "$CONKY_SUITE_DIR/scripts/start-conky.sh"` skips the mode/palette prompt and uses the defaults from `theme.lua` unless you set launcher override environment variables first.
- Optional: launch the standalone doctor panel with `conky -c "$CONKY_SUITE_DIR/widgets/doctor.conky.conf"`.
- Main configs live in `widgets/`; shared palette/fonts live in `lua/lib/theme-core.lua` and are referenced by `theme.lua`.

Minimal manual launch:

```bash
source "$CONKY_SUITE_DIR/scripts/conky-env.sh"
conky -c "$CONKY_SUITE_DIR/widgets/tri-hud.conky.conf"
```

Common overrides (edit `scripts/conky-env.sh`):

```bash
export CONKY_SUITE_DIR="$HOME/.config/conky/gtex62-tri-hud"   # where the suite lives
export CONKY_CACHE_DIR="$HOME/.cache/conky"                   # cache location
export CONKY_SCREEN_W="3840"                                  # primary screen width (layout auto-scale)
export CONKY_SCREEN_H="2160"                                  # primary screen height (layout auto-scale)
export PFSENSE_HOST="192.168.1.1"                             # optional
export AP_IPS="192.168.1.2,192.168.1.3"                       # optional
export AP_LABELS="Closet,Office"                              # optional
export WD_BLACK_PATH="/mnt/WD_Black"                          # optional extra disk mount
```

Note: `WD_BLACK_PATH` only changes which filesystem is measured. The label text comes from `theme.lua` → `system.disk_label.wd_label` (defaults to `/WD_BLACK`), so change that too if you want it to display `/NAS`, etc.

## Folder Structure

Installed under your home config (or `${CONKY_SUITE_DIR:-~/.config/conky/gtex62-tri-hud}` if overridden):

```text
${CONKY_SUITE_DIR:-~/.config/conky/gtex62-tri-hud}/
├── config/                  # env/vars/examples (OWM, lyrics, events, ip maps, etc.)
├── design/                  # concept art, previz files, and design notes
├── docs/                    # deep dive docs for modules
├── fonts/
├── icons/                   # weather icons
├── lua/                     # widget renderers + shared modules
│   ├── lib/                 # theme core, helpers, shared drawing utils
│   ├── ui/                  # main chassis drawing/composition
│   └── widgets/             # widget-specific Lua renderers
├── screenshots/
├── scripts/                 # cache generators, fetchers, SSH polling, safety gates
├── wallpapers/
├── widgets/                 # conky configs (.conky.conf)
├── AGENTS.md
├── CONTRIBUTING.md
├── README.md
└── theme.lua
```

## Customization

Most suite tuning lives in `theme.lua`; helper scripts pick up runtime paths and machine-specific values from `scripts/conky-env.sh` and the files under `config/`.

Start here:

- **Layout / placement**: edit `theme.lua` → `layout.positions` (and `layout` scale settings)
- **Global look (fonts/colors/alpha)**: edit `theme.lua` (and `lua/lib/theme-core.lua` for shared palette/fonts)
- **Tone palette selection**: set `active_palette` in `theme.lua`; available named tone sets live in `lua/lib/theme-core.lua` → `tone_palettes`. Current groups: core (`graphite`, `tactical`, `amber`), color-led (`arctic`, `emerald`, `violet_steel`, `ember`, `forest`, `plasma`, `cobalt`, `teal_brass`, `royal`), military (`gunmetal_olive`, `khaki_signal`, `ranger`, `bunker`, `field_tan`), industrial (`rustworks`, `oxidized`, `foundry`, `hazard`, `refinery`), nocturne (`midnight`, `indigo_gold`, `moonlit`, `dusk_plum`, `nightwatch`), terminal (`phosphor`, `amber_crt`, `ice_terminal`, `scanline_red`, `cobalt_term`), botanical (`sage`, `moss`, `eucalyptus`, `cedar`, `fern`), earth-tone (`brown`, `sand`, `clay`, `olive`, `warm_gray`), neutral (`slate`, `stone`, `ash`, `fog`, `taupe`, `steel`, `cement`, `smoke`, `ink`), and imported references (`cb_black_white`, `cb_black_grey`, `cb_black_gold`).
- **Tone mode selection**: set `active_mode` in `theme.lua`; available modes live in `lua/lib/theme-core.lua` → `tone_modes` (`dark`, `light`). `ink` is intended for `light`.
- **Launcher helper**: `scripts/launch-tri-hud.sh` prompts for mode and palette at startup, then exports the selected values for the session.
- **Launcher overrides**: `CONKY_TRI_HUD_PALETTE` and `CONKY_TRI_HUD_MODE` override the theme defaults when launching the suite; `scripts/launch-tri-hud.sh` uses those same variables under the hood.
- **Monitor targeting**: set `monitor_head` in `theme.lua` (`0` = primary, `1` = secondary) to drive `xinerama_head` for all widgets
- **Widget toggles and data-source settings**: edit `theme.lua` sections such as `weather`, `station_model`, `network`, `system`, `nexus_array`, and `doctor`
- **Environment paths + optional devices**: edit `scripts/conky-env.sh`
- **Palette reference PDF**: see `docs/palette-reference.pdf`; regenerate it with `python3 scripts/generate_palette_pdf.py`

Tip: keep cache directories separated per suite if you run multiple suites:

- set `CONKY_CACHE_DIR` uniquely, and
- set `weather.icon_cache_dir` to a suite-specific subdir to avoid icon collisions.

## Layout Scaling

- Set `theme.lua` → `layout.base_width`/`layout.base_height` to the resolution your positions were designed for.
- Set `theme.lua` → `layout.scale_mode = "auto"` to scale positions based on `CONKY_SCREEN_W/H`.
- Optional: set `theme.lua` → `layout.tie_draw_scale = true` to auto-set `theme.scale` from layout scale (shrinks/expands widget drawings).
- Window sizes scale from `theme.lua` → `layout.sizes` (per-widget min/max width/height).
- Optional: set `layout.inverse_positions` keys to make specific margins grow as scale shrinks (useful for corner widgets). You can use `{ x = true }`, `{ y = true }`, or `true` (both axes).
- Optional: use `layout.position_fit` to force a position to hit a target at a specific scale (per-axis). Example: `{ ref_scale = 0.67, ref = { x = 1480, y = 665 } }`.
- You can also provide `points` (sorted by `scale` high→low) for piecewise interpolation: `{ points = { { scale = 1.00, x = 810, y = 288 }, { scale = 0.80, x = 1142, y = 482 }, { scale = 0.50, x = 2182, y = 1056 } } }`.
- Optional: set `layout.positions.<widget>.anchor = "clock_center"` to use the suite's named center anchor for offsets. Add `anchor_scale = false` to keep those offsets fixed when layout scale changes. Use `anchor_point` (`top_left`, `top_right`, `bottom_left`, `bottom_right`, `center`) to pin a specific widget corner to that anchor.
- Primary source is `CONKY_SCREEN_W`/`CONKY_SCREEN_H` in `scripts/conky-env.sh`. If unset and `xrandr` is available, the script will attempt to detect the primary monitor size.
- Helper: run `scripts/set-screen-size.sh` to detect the primary display and write `CONKY_SCREEN_W/H` into `scripts/conky-env.sh` (use `--dry-run` to preview).

---

## Widgets

The main suite is rendered by `widgets/tri-hud.conky.conf`; the sections below document the subsystems that it draws, plus the standalone doctor widget.

### Main Chassis

- **Purpose**: Full-width chassis that provides the main frame, top-row title/time readouts, connector rails, and anchor points for the Tri-HUD subsystems.
- **Dependencies**: Conky (Lua + Cairo).
- **Config snippet**:

  ```ini
  lua_load = '${env CONKY_SUITE_DIR}/lua/widgets/main.lua'
  lua_draw_hook_pre = 'draw_tri_hud'
  ```

- **Usage notes**:
  - Core frame styling lives in `theme.lua` under `background` and `chassis`.
  - The chassis is rendered from `lua/widgets/main.lua` through `lua/ui/chassis.lua`.
  - Top rail labels and connector cutouts live under `theme.rails`; the upper text stacks, title, time, CPU temp, and speedtest snapshot live under `theme.top_row`.
  - Widget placement inside the chassis is controlled by `theme.layout.positions` and `theme.layout.sizes`.
  - The chassis renderer adds thin accent lines in `lua/ui/chassis.lua`: a stepped upper outline offset above the calendar/first rail profile, and a full-width lower line offset below the bottom rail. Tune them with `theme.chassis.accent_line_thickness` and `theme.chassis.accent_line_gap`.

### Calendar Linear (Top)

- **Purpose**: Top linear calendar strip (31-day window centered on today) with moving months, a DST range line, and seasonal band.
- **Dependencies**: Conky (Lua + Cairo). Seasonal cache is optional but recommended (`scripts/seasonal_update.py`, requires `python3` + `python3-ephem`).
- **Config snippet**:

  ```ini
  lua_load = '${env CONKY_SUITE_DIR}/lua/widgets/main.lua'
  lua_draw_hook_pre = 'draw_tri_hud'
  ${execi 3600 sh -c "python3 $CONKY_SUITE_DIR/scripts/event_update.py >/dev/null 2>&1"}
  ```

- **Usage notes**:
  - Theme knobs live in `theme.lua` under `calendar`.
  - Day strip is always 31 days wide and centered on local today; months and season band slide with the center date.
  - Calendar events use `scripts/event_update.py` and optional extras from `config/events_extra.txt`; cache path/TTL can be overridden with `EVENT_CACHE`, `EVENT_EXTRA`, and `EVENT_TTL` in `config/owm.vars`.
  - `calendar.event_notes` controls the split left/right event stacks above the upper accent line, the noon side-switch, stack spacing, and the bullet markers over matching day cells.
  - Event stack bullets default to the chassis color; event stack text defaults to `tones.tone2`.
  - Current month label color/alpha use `calendar.month_current_color` and `calendar.month_current_alpha` (defaults white/1.0).
  - Seasonal boundaries use `$CONKY_CACHE_DIR/seasonal.vars` when present; otherwise fixed equinox/solstice defaults are used.
  - The DST line uses `calendar.dst.*` and reads `DST_START_DATE`/`DST_END_DATE` from the seasonal cache when present; if missing, it checks `config/owm.vars`, then falls back to local DST transitions.
  - Cache path/TTL are controlled by `SEASONAL_CACHE` and `SEASONAL_TTL` in `config/owm.vars`.
  - Generate the cache with `scripts/seasonal_update.py` (safe to reuse cache from other suites).

### Top Row Containers (Tri-HUD)

- **Purpose**: Two text stacks in the top row (left: WAN/LAN/DNS, right: KERNEL/MBD/INCEPTION).
- **Dependencies**: None (defaults use clean-suite `scripts/wan_ip.sh` + `scripts/net_extras.sh` if present).
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Theme knobs live in `theme.lua` under `top_row.containers` (rect height/gap, colors, text font/size).
- `left.width` / `right.width` control container width; `inner_pad` controls inset from connector edges.
- Label rectangles are driven by `label_lines` arrays; each item can use `text`.
- Values are driven by `lines` arrays; each item can use `source` (Conky string) or `text` (static).
- Use `value_text_*` to control the value text styling, `label_offset_y` / `value_offset_y` to nudge stacks, and `value_align_left` / `value_align_right` for alignment.
- End caps use `cap_*` knobs under `top_row.containers` (width, gap, color, alpha).
- Defaults use `network.iface` for LAN and DNS, and `stat` on `/` for INCEPTION (birth time with mtime fallback).
- Center title text under the top rail is configured under `top_row.title` (source, font, size, color, and offsets).
- The time group under the title is configured under `top_row.time` (sources, font, sizes, color, offsets, `gap_time_utc`, `gap_utc_date`).
- CPU temp in the upper section is configured under `top_row.cpu_temp` (source, font, size, color, offsets).
- CPU temp history (last hour hi/lo) uses `top_row.cpu_temp.history_*` knobs and persists to `$CONKY_CACHE_DIR/tri-hud-cpu-temp.log`.
- Speed test snapshot is configured under `top_row.speedtest` (position, fonts, sizes, baseline/fallback, `small_align`).
- Run `scripts/speedtest_snapshot.sh run` manually to cache a result; Conky reads from `$CONKY_CACHE_DIR/speedtest_snapshot.json`.

### Celestial Line (Top Middle)

- **Purpose**: Flattened volvelle line above the top-row title (sun/moon/planets move right → left; night is split at the ends with a midpoint wrap).
- **Dependencies**: `$CONKY_CACHE_DIR/sky.vars` (from `sky_update.py`), symbol-capable font, `python3-ephem`.
- **Config snippet**:

  ```ini
  # widgets/tri-hud.conky.conf
  ${execi 120 $CONKY_SUITE_DIR/scripts/sky_update.py}
  ```

- **Usage notes**:
  - Theme knobs live in `theme.lua` under `top_row.celestial_line`.
  - `line_length`, `stroke`, `gap_px`, `pad_px`, `offset_x`, and `offset_y` control geometry and placement (offsets are relative to the top-row title).
  - `horizon_color`/`horizon_alpha` and `night_color`/`night_alpha` override the line segment colors (the middle segment is the horizon line).
  - `horizon_center_color`/`horizon_center_alpha`, `horizon_edge_color`/`horizon_edge_alpha`, `horizon_fade_pct`, and `horizon_edge_px` control the horizon gradient.
  - `horizon_pct` controls how much of the visible line is allocated to the horizon segment (the remainder is split into night segments).
  - `day_*` keys are accepted as aliases for `horizon_*`.
  - If a body’s theta is temporarily unavailable, the last known position is held to avoid flicker.
  - `labels` controls the W/E end caps (text, font/size/color, gap, offsets).
  - Sun placement prefers OWM sunrise/sunset; if those are missing it falls back to `SUN_RISE_TS`/`SUN_SET_TS` in `sky.vars`.
  - Bodies continue moving through the gaps (the line is simply not drawn there).
  - `glyph_set` selects `astronomicon` (Q–W mapping) or `unicode` (☉☽☿♀♂♃♄); `font="auto"` uses `font_astronomicon` or `font_unicode` accordingly.
  - `planet_render = "circles"` renders planets as filled spheres (sun/moon remain glyphs); adjust `planet_circles` for sizes/colors.
  - `debug_mode` and `debug_theta` can override positions for testing.
  - Per-body `dr` values are vertical offsets from the line.

Generator script: `scripts/sky_update.py` calculates current azimuth/altitude for the Moon and planets, converts positions to horizon-arc angles, and writes values into `${CONKY_CACHE_DIR:-${XDG_CACHE_HOME:-~/.cache}/conky}/sky.vars` for `lua/widgets/volvelle.lua` to consume.

Manual test:

```bash
${CONKY_SUITE_DIR:-$HOME/.config/conky/gtex62-tri-hud}/scripts/sky_update.py
```

Automatic updates: `widgets/tri-hud.conky.conf` runs the generator on an interval via `execi`. If you want a different cadence, adjust that interval.

### Network Meters (Tri-HUD)

- **Purpose**: Left-of-connector vertical meter stack for the Tri-HUD NETWORK section (first meter: LIVE).
- **Dependencies**: None.
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Theme knobs live in `theme.lua` under `network.meters.live` (label box, bar sizes, gaps, colors).
- The meter group is anchored to the left of the top NETWORK connector; adjust `anchor_gap` and `offset_*` for placement.
- The triangles are driven by `${downspeedf}` and `${upspeedf}` using `down_min_kib` → `down_max_kib` and `up_min_kib` → `up_max_kib` as the 0–100% range.
- Live values are drawn next to the triangles with `value_*` knobs (uses `fonts.value_mono` by default).
- Interface is configured via `network.iface` (default `eno1`).
- The PING meter is configured under `network.meters.ping` and is placed to the right of LIVE via `gap_from_live` (default 80px). Hosts default to `8.8.8.8` (left) and `1.1.1.1` (right) with `ping_min_ms` → `ping_max_ms`.
- PING supports a vertical green stroke box around the tick column via `ping.tick_rect_*`.
- The VLAN meter is configured under `network.meters.vlan` and is placed to the right of PING via `gap_from_ping` (default 80px). Hosts and labels are ordered via `hosts` / `labels`, with triangle directions in `dirs`.

### System Meters (Tri-HUD)

- **Purpose**: Right-of-connector vertical meter stack for the Tri-HUD SYSTEM section (first meter: CONTAINMENT).
- **Dependencies**: None.
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Theme knobs live in `theme.lua` under `system.meters.containment` (label box, bar sizes, gaps, colors).
- The meter group is anchored to the right of the top SYSTEM connector; adjust `anchor_gap` and `offset_*` for placement.
- Labels default to `/R`, `S`, `N`, `E`, `WD`.
- Data sources use `${fs_used_perc}` for `types = "fs"` entries; set `types` to `"swap"` (or set the path to `"swap"`) to use `${swapperc}`.
- Set `types` to `"mount"` for optional mountpoints. Those entries return `0` until the exact mount path is present, which avoids repeated Conky `statfs` errors during startup.
- Percent normalization uses `min_pct` → `max_pct` (default 0–100, bottom=0% and top=100%).
- Default paths are `/`, `swap`, `/mnt/NAS_Data`, `/boot/efi`, and `$WD_BLACK_PATH` (fallback `/mnt/WD_Black`); the NAS and WD entries default to `types = "mount"`.
- The GPU meter group is configured under `system.meters.gpu` and sits to the right of CONTAINMENT via `gap_from_containment`.
- The GPU title pulls from `nvidia-smi --query-gpu=name` (uses a short uppercase parse); it falls back to `system.meters.gpu.label_text` if NVIDIA isn’t present.
- GPU% uses `nvidia-smi --query-gpu=utilization.gpu`; VRM% uses `nvidia-smi --query-gpu=memory.used,memory.total`.
- The CPU meter group is configured under `system.meters.cpu` and sits to the right of GPU via `gap_from_gpu`.
- GPU/CPU support a vertical green stroke box around the tick column via `tick_rect_*`.
- The CPU title pulls from `/proc/cpuinfo` (short uppercase parse); it falls back to `system.meters.cpu.label_text` if the parse is empty.
- CPU% uses `${cpu}` and RAM% uses `${memperc}`.

### Station Model (METAR)

- **Purpose**: METAR-driven station model embedded in the Tri-HUD (cloud cover, wind barb, SLP, tendency, wx, temp/dew, visibility).
- **Dependencies**: Conky (Lua + Cairo), `scripts/metar_ob.sh` (and its cache), WX Symbols font (`fonts/gtex62-wx-symbols.ttf`).
- **Config snippet**:

  ```ini
  lua_load = '${env CONKY_SUITE_DIR}/lua/widgets/station_model.lua'
  conky.text = [[
  ${lua_parse station_model draw}
  ]]
  ```

- **Usage notes**:
  - Theme knobs live in `theme.lua` under `station_model`.
  - Set `station_model.station` to your ICAO and `station_model.cache_ttl` to control refresh.
  - `station_model.cache_path` can override the decoded cache path (supports `%s` for station).
  - Tri-hud renders the station model from `lua/widgets/main.lua`; you do not need a separate `station-model.conky.conf`.
  - `station_model.station` drives the station model data + label; other widgets (METAR/TAF) can still use a different station unless they share the same cache, and overriding `station_model.cache_path` can intentionally decouple the label from the data.
  - METAR cache TTL is controlled by `METAR_TTL` in `config/owm.vars`.
  - Use `station_model.debug_metar` to override the METAR string for testing; setting it back to `""` returns the widget to live/cache METAR data on the next theme refresh.
  - Wind barbs are drawn in Lua; glyphs use the `WX Symbols` font family.
  - `station_model.font_numbers` overrides the font used for numeric values and the VRB label.
  - Set `station_model.center_text_y=true` to optically center text/glyphs on their y offsets.
  - Temp/dew values are center-aligned on `station_model.temp_dew_center_x`.
  - Use `station_model.color_cloud`, `station_model.color_wx`, and `station_model.color_tendency` to override `color_symbol` for those glyphs.
  - Station circle styling (including `offset_y`, which shifts the whole station model center) is configurable under `station_model.circle`.
  - Outer station circle styling lives under `station_model.circle_outer`.
  - Compass tick marks (N/E/S/W, 30/60/etc, and 10-degree ticks) are configurable under `station_model.compass`, including the north label and optional wind-direction highlight color.
  - `station_model.compass.wind_length` and `station_model.compass.wind_width` override the tick length/width for the highlighted wind direction (0 = use normal tick sizes).
- `station_model.compass.wind_length_add` and `station_model.compass.wind_width_add` add to the normal tick size when you want a subtle boost without overriding major/mid/minor lengths.
- Set `station_model.circle.season_tint_enable=true` to blend the circle fill with the current season tint.
- Station ICAO label lives under `station_model.station_label`.
- Missing numeric fields (SLP/visibility/tendency) render as `/`.
- Visibility fractions render as fraction glyphs using `station_model.font_numbers` by default (e.g., `1 1/2` → `1½`, `1/4` → `¼`); set `station_model.vis_fraction_glyphs=false` to use decimals instead.
- Optional meter group (LIVE-style) can be enabled under `station_model.meters.slp` and positioned with `offset_x`/`offset_y` (offsets are relative to the station model center). The SLP meter can map METAR pressure to the tick range via `hpa_min`/`hpa_max` and show `inhg`/`hpa` values using `value_*` knobs.
- SLP meter inHg values render with two decimals (e.g., `29.92`).
- Pressure tendency glyph/value is hidden when no `5appp` trend group is present; `station_model.show_tendency` overrides.
- Pressure tendency value is rendered as integer tenths (no decimal).
- Set `station_model.show_precip=true` to show 6h precip (from `RMK 6xxxx`), formatted in inches; hidden if no precip group is present. Values under 1 inch drop the leading zero (e.g., `.03`).
- Deeper references: `docs/WEATHER_STATION_MODEL.pdf` for station-model conventions and `docs/METAR_AO2_RMK_REFERENCE.md` for METAR remark decoding details.

### SLP Meter

- **Purpose**: Linear SLP meter paired with the station model, showing METAR pressure in both inHg and hPa.
- **Dependencies**: The station-model METAR pipeline (`scripts/metar_ob.sh` and its cache).
- **Config snippet**: No separate widget config; this is part of the station-model rendering inside `widgets/tri-hud.conky.conf`.
- **Usage notes**:
  - Theme knobs live in `theme.lua` under `station_model.meters.slp`.
  - Enable the meter under `station_model.meters.slp` and position it with `offset_x` / `offset_y` relative to the station model center.
  - The meter maps METAR pressure to the tick range via `hpa_min` / `hpa_max`.
  - Value styling lives under the meter's `value_*` keys and can show both `inhg` and `hpa`.
  - inHg values render with two decimals (for example `29.92`).

### Weather Widget

- **Purpose**: Bottom HUD weather section with mirrored brackets, horizon arc, and forecast tiles. The METAR and TAF text blocks sit to its right.
- **Dependencies**: OpenWeather cache (`config/owm.env`, `config/owm.vars`), `jq`, `curl`, and scripts in `scripts/` (`owm_fetch.sh`, `owm_fc_icons.sh`, `owm_fc_reduce.sh`, `owm_current_icon.sh`, plus METAR/TAF helpers).
- **Config snippet**:

  ```ini
  lua_load = '${env CONKY_SUITE_DIR}/lua/widgets/weather.lua'
  lua_draw_hook_pre = 'draw_weather_widget'
  ```

- **Usage notes**:
  - Theme knobs live in `theme.lua` under `weather_widget`, `weather`, `horizon_labels`, and `weather_markers`.
  - The OpenWeather API key is required; create one on the OpenWeather website and set `OWM_API_KEY` in `config/owm.env` (copy from `config/owm.env.example`).
  - The widget uses the icon set from `weather.icon_set` in `theme.lua` (default `icons/owm`) and writes current/forecast icons to `$CONKY_CACHE_DIR/icons` or `weather.icon_cache_dir`.
  - `weather.icon_set` accepts `owm`, `owm_default`, `owm_color`, `owm_filled`, or `owm_maroon` (folder under `icons/`) or an absolute path.
  - `weather.icon_cache_dir` can be set to a subdir under `$CONKY_CACHE_DIR` (e.g., `icons/gtex62-tri-hud`) or an absolute path to avoid cross-suite icon reuse.
  - Tri-hud runs the cache/scripts via `execi` entries in `widgets/tri-hud.conky.conf`.
  - Tri-hud renders the widget from `lua/widgets/main.lua`; you do not need a separate `weather.conky.conf`.
  - TAF fetches use a cache in `$CONKY_CACHE_DIR/taf_<station>_raw.txt`; `weather.taf.cache_ttl` controls when stale data is refreshed in the background.
  - Troubleshooting: forecast tiles need `$CONKY_CACHE_DIR/owm_forecast.json` (from `scripts/owm_fetch.sh`) and `$CONKY_CACHE_DIR/owm_days.vars` (from `scripts/owm_fc_reduce.sh`). If tiles are missing, check `$CONKY_CACHE_DIR/owm_fetch.log`, verify `jq`/`curl` are installed, and confirm `config/owm.env`/`config/owm.vars` plus `CONKY_CACHE_DIR` are set correctly.
  - `weather.vline.color` uses an RGB table; `weather.vline.alpha` controls opacity.
  - The forecast strip and `weather.vline.*` follow `theme.scale` (when `layout.tie_draw_scale=true`).
  - Forecast strip is centered on the chassis midpoint; use `weather.forecast.x_offset` and `weather.forecast.y_offset` to position it.
  - The first forecast tile (today) shows the current temp if it exceeds the forecast high; after the current temp reaches the displayed high and then falls below the observed peak, the high displays as `-` (state persists in `$CONKY_CACHE_DIR/owm_day0_peak.vars` and resets on date change).
  - The forecast reducer skips days before local today (city timezone) and clamps `D0_HI` to the current temp when `owm_current.json` is available.
  - Use `weather_widget.*_offset_{x,y}` knobs to nudge the icon, city, temp, and humidity from the chassis midpoint independently.
  - City styling uses `weather_widget.city_font`, `weather_widget.city_size`, `weather_widget.city_color`, and `weather_widget.city_alpha`.
  - Sunrise/sunset lines under the city label use `weather_widget.sun_*` and read timestamps from `OWM_DAILY_CACHE` (fallback `owm_current.json`).
  - Temp/humidity styling uses `weather_widget.temp_*` and `weather_widget.humidity_*`.
  - Aviation text layout uses `weather.metar|taf|advisories` for x/y offsets, with shared styling under `weather.aviation_style`.
  - Set `weather.aviation_style.auto_stack=true` to stack TAF/advisories under METAR based on visible line count; `gap_lines` inserts blank lines between blocks.
  - Weather elements anchor to the chassis midpoint via `weather_widget.center_*` (no separate `weather.center`).
  - Forecast font uses `weather.forecast.font = "auto"` to map to `fonts.value_c`, and `weather.forecast.font_size` controls its size.
  - Forecast temps can use a separate font via `weather.forecast.temps.font` (default "auto" = `fonts.value_c`) and `weather.forecast.temps.weight` for bold/normal.
  - `weather.forecast.date.dy` now offsets only the date line; weekday stays anchored.

### AP Pulse Nodes

- **Purpose**: Bottom-left heliocentric illustration under the “AP PULSE NODES” rail.
- **Dependencies**: None.
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Theme knobs live in `theme.lua` under `ap_pulse_nodes` (offsets, ring radii/stroke, sun/planet colors and sizes).
- Use `theme.ap_section_mode = "ap"` to show this section (and disable Atmos Array).
- `outer_radius` sets the outermost orbit ring (default 110); `ring_count` controls the number of rings (default 8).
- Planet motion uses mean-motion periods (`periods_days`) with optional `phase0_deg` offsets; colors come from `planet_colors`.
- `neptune_period_days` sets the target Neptune orbit duration in days (other planets scale proportionally).
- `ap_pulse_nodes.grid` controls the animated 5x8 pie-fill grid to the right of the helio (cell size, gap, colors, stroke).
- Per-cell update cadence comes from `grid.intervals` + `grid.interval_weights` (weighted choices), and wedge rotation comes from `grid.rotation_choices`.

### Atmos Array (Tri-HUD)

- **Purpose**: Replaces AP Pulse Nodes with air-quality meters under the left bottom rail.
- **Dependencies**: `scripts/owm_air_fetch.sh` (OpenWeather Air Pollution API), `scripts/atmos_read.py` (parser), and `jq`.
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Set `theme.ap_section_mode = "atmos"` to enable this section (AP Pulse Nodes are fully disabled).
- In `ap_section_mode = "atmos"`, the bottom-right connector aligns to the calendar gap inner edge and the right-side rail label switches to “ENVIR ARRAY” (the “NEXUS ARRAY” label is suppressed).
- Theme knobs live in `theme.lua` under `atmos_array` (label + layout) and `atmos_array.meters` (meter styling).
- Data source is `$CONKY_CACHE_DIR/owm_air.json` created by `scripts/owm_air_fetch.sh`.
- Optional AirNow merge: set `AIRNOW_ENABLE=true` and `AIRNOW_API_KEY` in `config/owm.env`, and `AIRNOW_DISTANCE` (miles) in `config/owm.vars`.
- AirNow uses the `aq/data` endpoint with a lat/lon bounding box computed from `AIRNOW_DISTANCE`, pulling a multi-hour window (`AIRNOW_WINDOW_HOURS`, default 6) of concentration data (`dataType=C`, `includerawconcentrations=1`, `monitorType=2`).
- AirNow concentration values keep per-pollutant timestamps. Each pollutant uses AirNow when its AirNow timestamp is no more than `AIRNOW_OWM_TOLERANCE` seconds older than the OpenWeather snapshot, while `AIRNOW_MAX_AGE` remains the hard stale-data ceiling.
- AirNow AQI uses the `aq/observation/latLong/current` endpoint; the AQI indicator uses the max AQI from the response when fresh (<= 1 hour).
- Scaling defaults come from `config/atmos_scales.env`; override per-group ranges in `theme.lua`:
- `atmos_array.meters.pair1` / `pair2` (`min_left`, `max_left`, `min_right`, `max_right`).
- `atmos_array.meters.gas.min_values` / `max_values` (order: O3, NO2, SO2, CO, NH3).
- Unit labels are controlled by `atmos_array.meters.style.unit_text` (or per-group `unit_text`) and spacing via `unit_gap`.
- Meter layout is 2-2-5: `pair1` (PM2.5 / O3), `pair2` (PM10 / NO2; label shows "PM1" as shorthand), and `gas` array (O3, NO2, SO2, CO, NH3) with arrows only (no numeric values).
- Meter groups are anchored off the bottom-left connector; use `atmos_array.meters.anchor_gap`, `group_gap`, and `offset_*` to position them.
- `docs/ATMOS_METERS.md` documents the layout and AQI scale.
- AirNow status marker on the bottom-left rail is configured under `atmos_array.status` (size, position, colors).
- AQI indicator square on the bottom-left rail is configured under `atmos_array.aqi_indicator` (size, position, AQI color bands).
- Per-pollutant source markers below each label are configured under `atmos_array.meters.source_markers` and reuse the `atmos_array.status` colors (black = AirNow, `tone2` = OpenWeather).
- Set `atmos_array.meters.source_markers.debug=true` to force bright debug markers (with outlines) while tuning placement.
- Tick gradients use the same knobs as PING (`tick_ramp_*`) and are enabled in `atmos_array.meters.style`.
- Green “good” markers use the PING tick-rect knobs (`tick_rect_*`) plus per-value `good_values` and `good_offset_*` in `pair1`, `pair2`, and `gas`.
- `widgets/tri-hud.conky.conf` runs `scripts/owm_air_fetch.sh` every 900s; adjust the interval if you want fresher data.

### Nexus Array

- **Purpose**: Bottom-center Nexus region. In `ap` mode it shows the animated wireframe hemisphere; in `atmos` mode it shows a six-group vertical pfSense traffic scaffold.
- **Dependencies**: Conky (Lua + Cairo), `scripts/pfsense_fetch.sh`, `scripts/pfsense_ssh_gate.sh`, SSH access to pfSense, `jq`.
- **Usage notes**:
  - Animated AP-mode knobs live in `theme.lua` under `nexus_array` (size, offsets, stroke, line counts).
  - Atmos-mode pfSense scaffold knobs live in `theme.lua` under `nexus_array_pfsense`.
  - The “NEXUS ARRAY” rail label is drawn in both `ap` and `atmos` modes.
  - Use `offset_x` / `offset_y` to place each mode-specific widget under the “NEXUS ARRAY” rail.
  - The Atmos-mode scaffold uses six vertical `LIVE`-style meter groups labeled `WAN`, `HOME`, `IoT`, `GUEST`, `INFRA`, and `CAM`.
  - `group_gap` controls the spacing between those six groups.
  - pfSense polling runs from `widgets/tri-hud.conky.conf` via `scripts/pfsense_fetch.sh`, which writes `$CONKY_CACHE_DIR/pfsense_current.json`.
  - Polling is launched in the background and `scripts/pfsense_fetch.sh` uses a lock file, so a slow SSH probe does not block startup or overlap with the next refresh tick.
  - Default poll cadence is 1 second (`${execi 1 ...}`) with `PFSENSE_CACHE_TTL=1`.
  - Configure SSH and interface names in `config/pfsense.env` / `config/pfsense.vars` (copy from the `.example` files before enabling pfSense).
  - `config/pfsense.vars` controls the pfSense interface map (`PFSENSE_IF_WAN`, `PFSENSE_IF_HOME`, `PFSENSE_IF_IOT`, `PFSENSE_IF_GUEST`, `PFSENSE_IF_INFRA`, `PFSENSE_IF_CAM`) and cache TTL.
  - `nexus_array_pfsense.link_mbps`, `link_mbps_in`, `link_mbps_out`, `floors_mbps`, `scale_mode`, and `smoothing_alpha` control normalization and response.
  - `values_enabled` shows live rate text on both sides of each meter. Use `value_decimal_cutoff_mbps` to choose where the text switches from decimal text to whole Mbps; exact zero renders as `000`, values below `1` Mbps render without a leading zero (for example `.34`), and sub-`0.01` Mbps traffic clamps to `.01` so non-zero activity does not display as `0.00`.
  - SSH lockout protection uses `scripts/pfsense_ssh_gate.sh`; if repeated SSH failures occur, polling pauses temporarily instead of hammering pfSense.
  - `nexus_array.rotation` can rotate or drift longitudinal lines (`mode`, `enabled`, `period_seconds`, `offset_seconds`, `step_px`, `cycle_px`, `use_updates`).
  - `nexus_array.segmented_line` draws a chained circle/line indicator with per-segment angles and lengths.
  - `nexus_array.grid` draws a 3x3 animated color grid (colors rotate per `interval`).
  - Dynamic status phrases are loaded from `config/nexus_array_phrases.csv` (text2/text3), randomized once per reveal cycle.

### pfSense Meter Displays

- **Purpose**: Linear meter readouts for pfSense traffic inside the NEXUS ARRAY atmospheric mode.
- **Dependencies**: `scripts/pfsense_fetch.sh`, `scripts/pfsense_ssh_gate.sh`, `jq`, and SSH access to pfSense.
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
  - Theme knobs live in `theme.lua` under `nexus_array_pfsense`.
  - pfSense traffic appears in `theme.ap_section_mode = "atmos"` as six vertical meter groups labeled `WAN`, `HOME`, `IoT`, `GUEST`, `INFRA`, and `CAM`.
  - Polling runs from `widgets/tri-hud.conky.conf` via `scripts/pfsense_fetch.sh`, which writes `$CONKY_CACHE_DIR/pfsense_current.json`.
  - `config/pfsense.env` and `config/pfsense.vars` define SSH access, interface names, and cache TTL.
  - `link_mbps`, `link_mbps_in`, `link_mbps_out`, `floors_mbps`, `scale_mode`, and `smoothing_alpha` control meter normalization and response.
  - `values_enabled` shows live rate text on both sides of each meter; values below `1` Mbps render without a leading zero (for example `.34`).
  - SSH lockout protection uses `scripts/pfsense_ssh_gate.sh`; repeated SSH failures temporarily pause polling instead of hammering pfSense.

### Biome Array (Tri-HUD)

- **Purpose**: Bottom-right solar meter stack shown alongside Atmos Array when `theme.ap_section_mode = "atmos"`.
- **Dependencies**: `scripts/solar_fetch.sh`, `scripts/solar_derive.py` (Python 3), and `jq` (for Lua-side JSON reads).
- **Config snippet**: No separate widget config; this is rendered by `lua/ui/chassis.lua` as part of `widgets/tri-hud.conky.conf`.
- **Usage notes**:
- Theme knobs live in `theme.lua` under `biome_array` and `biome_array.meters` (`solar`, `pair1`, `pair2`).
- Meter layout is 5-2-2: `solar` (UV/VI/IR/CL/RAD), plus two paired meters.
- Solar values come from `$CONKY_CACHE_DIR/owm_solar.json` (derived by `scripts/solar_derive.py` from OpenWeather caches). The Lua renderer uses the normalized `norm.*` fields, scaled to 0..100.
- `owm_solar.json` depends on `$CONKY_CACHE_DIR/owm_current.json`.
- `docs/SOLAR_ARRAY.md` documents the derivation model and ranges.
- Pollen values for `FLORA`/`SPORE` are read from `biome_array.pollen_file` (defaults to `config/pollen_mem_v1.csv`) and mapped by day-of-year.
- The bundled pollen memory files (`config/pollen_mem_v1.csv` and `config/pollen_mem_v2.csv`) are Memphis-area reference data. If you live somewhere else, you should replace them with a region-appropriate file, even if that means using an AI workflow or other local data source to generate one for your area.
- Workflow for a custom region:
  - Ask ChatGPT (or another model) to generate a CSV for your area.
  - Save the generated file under `config/` (for example `config/pollen_mem_portland_or.csv`).
  - Point `theme.lua` → `theme.biome_array.pollen_file` at that file, for example `pollen_file = "config/pollen_mem_portland_or.csv"`.
- Example prompt:

  ```text
  Generate a CSV file for a Conky pollen memory table for the Portland, Oregon metro area.

  Requirements:
  - Output only CSV data, no markdown fences or explanation.
  - Include a header row.
  - Columns must be: doy,tree,grass,weed,mold
  - Provide one row for every day of the year from 1 to 366.
  - tree, grass, weed, and mold values should be normalized integers from 0 to 100.
  - Use realistic seasonal pollen and mold-spore patterns for Portland, Oregon, with smooth transitions rather than abrupt jumps.
  - Peak tree pollen should be in spring, grass pollen in late spring to early summer, weed pollen later in summer, and spores highest in warmer/damper parts of the year.
  - Keep winter values low but not necessarily zero.
  - Make the file usable as-is for a local config file named pollen_portland_or.csv.
  ```

- Placeholder values for the paired meters come from `biome_array.meters.pair1.values` and `biome_array.meters.pair2.values` if the pollen file is missing.
- Positioning anchors off the bottom-right connector; use `biome_array.meters.offset_y` plus per-group `offset_*` and `gap_from_*` to tune placement.

### Font Probe (Eurostile)

- **Purpose**: Standalone widget to preview Eurostile family variants with sample text.
- **Dependencies**: `fc-list` (fontconfig).
- **Config snippet**:

  ```ini
  conky -c $CONKY_SUITE_DIR/widgets/font-probe.conky.conf
  ```

- **Usage notes**:
  - Uses `fc-list | grep -i 'Eurostile'` to build the list.
  - Each line shows the family/style label (left) and a sample rendered in that family (right).

### Doctor (Diagnostics)

- **Purpose**: Diagnostic widget that checks configs, dependencies, cache health, fonts, and SSH wiring.
- **Dependencies**: `bash` + core utils, `lua`, `fontconfig` (`fc-list`), `curl`/`jq` for weather checks, `python3` for derived-cache tooling, `openssh-client` for pfSense SSH checks (optional).
- **Config snippet**:

  ```bash
  conky -c "$CONKY_SUITE_DIR/widgets/doctor.conky.conf"
  ```

- **Usage notes**:
  - Sources `scripts/conky-env.sh` to resolve `CONKY_SUITE_DIR` and `CONKY_CACHE_DIR`.
  - Screenshot: [screenshots/doctor.png](screenshots/doctor.png)
  - Scans `config/owm.env` and `config/owm.vars` for setup-state mistakes as well as content mistakes: `example files only`, missing real files, unchanged example defaults, and missing/placeholder values (`OWM_API_KEY`, `LAT`, `LON`).
  - Checks the core weather and aviation pipeline first: OpenWeather caches, METAR cache, TAF script availability, icon cache, and the derived `seasonal`, `sky`, `air`, and `solar` cache files under `$CONKY_CACHE_DIR`.
  - Notes and Music/Lyrics stay visible in the report even before those widgets land; they show `NOT ENABLED` until you add and enable those features in `theme.lua`.
  - pfSense is treated as optional infrastructure. The doctor distinguishes `example files only`, missing real config files, and real config files that still match the example defaults before it runs SSH, gate, and cache checks.
  - Reports layout inputs (`CONKY_SCREEN_W/H`, `conky-env.sh` exports, helper detection, and screen-size cache flag) so placement issues are easier to diagnose.
  - Uses `theme.doctor` in `theme.lua` for placement, size, alignment, padding, font, text styling, and the colored status indicator glyph/font. The default `alignment = "middle_left"` with `y = 0` keeps the doctor vertically centered like the main HUD when both use the same height.
  - The standalone doctor panel inherits the main HUD background fill, stroke, and corner radius from `theme.background` by default; override under `theme.doctor.panel` if you want it different.
  - The pfSense SSH probe uses `scripts/pfsense_ssh_gate.sh` and attempts at most once per `DOCTOR_SSH_TTL` seconds (default `300`).
  - The doctor does not fetch data; it only validates existing caches and config.

---

## Troubleshooting

- **Nothing renders / widget exits immediately**
  - Verify you installed `conky-all` (Lua+Cairo support).
  - Launch a single widget in a terminal and read stderr:

    ```bash
    conky -c "$CONKY_SUITE_DIR/widgets/tri-hud.conky.conf"
    ```

- **Weather shows blanks / no icons**
  - Confirm `config/owm.env` / `config/owm.vars` exist and point to the correct cache paths.
  - Confirm `curl` and `jq` are installed.
  - If running multiple suites, set `weather.icon_cache_dir` to a suite-unique directory.

- **pfSense/AP widgets show SSH paused**
  - This is expected when the SSH safety gate trips (prevents sshguard lockouts).
  - Let it clear automatically or inspect the gate script output/logs under `scripts/`.

- **Fonts look wrong / missing glyphs**
  - Ensure the required fonts are installed and `fc-cache -r` has been run.
  - The Eurostile names in `lua/lib/theme-core.lua` match Adobe Font Folio 11; newer Eurostile releases may use different family names, so update those entries if needed.
  - Delete `$CONKY_CACHE_DIR/font_cache.txt` to force re-probing.

## Performance Notes

- Most heavy work is done via cached scripts. If you see CPU spikes:

  - reduce `execi` intervals in the relevant `.conky.conf`
  - disable optional data blocks such as Atmos/AP or pfSense meters in `theme.lua`
  - ensure SSH polling is not failing repeatedly (fix credentials/hosts)

## Compatibility

Tested/expected:

- Linux Mint / Ubuntu-family distros with `conky-all`
- Any resolution (but widget `gap_x/gap_y` are tuned per layout)

Likely adjustments on other setups:

- widget placement (`alignment`, `gap_x`, `gap_y`)
- font availability (install substitute families or adjust theme fonts)
- interface names (`network.iface`)

## License

This project is licensed under the **MIT License**.
