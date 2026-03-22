-- gtex62-tri-hud theme scaffold (minimal; expand as modules are added)

----------------------------------------------------------------
-- Shared Theme Core
----------------------------------------------------------------
local theme_core = dofile(os.getenv("CONKY_SUITE_DIR") .. "/lua/lib/theme-core.lua")
local fonts = theme_core.fonts
local font_profiles = theme_core.font_profiles
local pick_font = theme_core.pick_font
local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local CLEAN_SUITE_DIR = os.getenv("CONKY_CLEAN_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-clean-suite")

local theme = {}

theme.meta = {
  name = "gtex62-tri-hud",
  version = "0.0.1",
}

-- Monitor selection (0 = primary, 1 = secondary)
theme.monitor_head = 0

-- Tone palette selection.
-- Available palettes live in lua/lib/theme-core.lua -> tone_palettes.
theme.active_palette = os.getenv("CONKY_TRI_HUD_PALETTE") or "tactical"
theme.active_mode = os.getenv("CONKY_TRI_HUD_MODE") or "dark" -- light or dark.

local palette = theme_core.get_palette(theme.active_palette, theme.active_mode)
local tones = palette.tones
local roles = palette.roles
local semantic = palette.semantic
local domain = palette.domain

-- Palette
-- Base palette + fonts (shared with other suites)
theme.palette = palette
theme.tone_palettes = theme_core.tone_palettes
theme.tone_modes = theme_core.tone_modes
theme.tones = tones
theme.roles = roles
theme.semantic = semantic
theme.domain = domain
theme.fonts = fonts
theme.font_profiles = font_profiles

-- Draw scale (used by util.scale)
theme.scale = 1.0

-- Global Layout
theme.layout = {
  base_width = 3840,
  base_height = 2160,
  scale_mode = "manual",
  anchor = { x = 0, y = 0 },
  scale = 1.0,
}

-- Screenshot overrides
theme.screenshot = {
  wan_ip = "",
}

-- Standalone doctor widget
theme.doctor = {
  enabled = true,
  alignment = "middle_left",
  x = 50,
  y = 0,
  min_w = 460,
  max_w = 460,
  min_h = 924,
  padding_left = 26,
  padding_top = 26,
  font = fonts.value_mono,
  size = 7,
  color = roles.text_primary,
  alpha = 0.90,
  status_font = "DejaVu Sans",
  status_size = 8,
  status_glyph = "●",
  panel = {
    enabled = true,
    radius = 28,        -- tighter than the main HUD so the narrower doctor panel matches visually
    fill_color = nil,   -- falls back to theme.background.fill_color
    fill_alpha = nil,   -- falls back to theme.background.fill_alpha
    stroke_color = nil, -- falls back to theme.background.stroke_color
    stroke_alpha = nil, -- falls back to theme.background.stroke_alpha
    stroke_width = nil, -- falls back to theme.background.stroke_width
  },
}

-- Script Paths
local net_extras = CLEAN_SUITE_DIR .. "/scripts/net_extras.sh"
local wan_ip = CLEAN_SUITE_DIR .. "/scripts/wan_ip.sh"

----------------------------------------------------------------
-- Chassis
----------------------------------------------------------------
-- Chassis Base
theme.background = {
  enabled = true,
  radius = 40,
  fill_color = roles.bg_fill,
  fill_alpha = 1.0,
  stroke_color = roles.bg_border,
  stroke_alpha = 0.70,
  stroke_width = 6,
}

-- Chassis stroke tiers (shared across modules)
theme.chassis = {
  stroke_thick = 18,
  stroke_thicker = 28,
  stroke_color = roles.chassis,
  stroke_alpha = 0.95,
  corner_small = 14,
  corner_large = 50,
  accent_line_thickness = 2,
  accent_line_gap = 4,
}

-- Rail labels (cutouts + text)
theme.rails = {
  top = {
    network = {
      text = "NETWORK",
      gap_width = 180,    -- (px)
      gap_offset = -900,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    system = {
      text = "SYSTEM",
      gap_width = 160,    -- (px)
      gap_offset = 910,   -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    environmental = {
      text = "ENVIRONMENTAL",
      gap_width = 296,    -- (px)
      gap_offset = -150,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
  },
  middle = {
    station = {
      text = "STATION MODEL",
      gap_width = 280,    -- (px)
      gap_offset = -850,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    metar = {
      text = "METAR",
      rail_width = 745,
      rail_offset_x = 665,
      rail_offset_y = 20, -- below top section bottom rail
      gap_width = 140,    -- (px)
      gap_offset = -270,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    taf = {
      text = "TAF",
      rail_width = 745,
      rail_offset_x = 665,
      rail_offset_y = 177, -- ~160px below METAR rail
      gap_width = 85,      -- (px)
      gap_offset = -295,   -- (px)
      font = fonts.title,  -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
  },
  bottom = {
    access = {
      text = "AP PULSE NODES",
      gap_width = 300,    -- (px)
      gap_offset = -840,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    nexus = {
      text = "NEXUS ARRAY",
      gap_width = 250,    -- (px)
      gap_offset = -170,  -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
    envir = {
      text = "BIOME ARRAY",
      gap_width = 250,    -- (px)
      gap_offset = 864,   -- (px)
      font = fonts.title, -- PRO_SQUARE_EXT
      size = 21,
      color = roles.text_primary,
      alpha = 1.0,
      y_offset = 0,
    },
  },
}

----------------------------------------------------------------
-- Calendar block (linear time system)
----------------------------------------------------------------
theme.calendar = {
  -- Calendar: Layout & Stroke
  enabled = true,
  width = 1380,            -- 4K base width (px)
  height = 112,
  y_offset = -525,         -- shift entire chassis relative to screen center (px)

  stroke_size = "thicker", -- "thick" or "thicker"

  top_gap_width = 780,     -- gap for day/date strip (px)
  top_gap_offset = 0,      -- shift gap center left/right (px)

  -- Calendar: Fill
  fill_color = roles.bg_fill,
  fill_alpha = 0.10,

  -- Calendar: Day/Date
  day_font = fonts.accent_black,
  day_size = 12,
  day_color = roles.text_primary,
  day_alpha = 0.95,

  date_font = fonts.value_c,
  date_size = 14,
  date_color = roles.text_primary,
  date_alpha = 0.95,
  day_strip_y_offset = -30, -- day/date strip vertical offset (px)
  day_date_gap = 0,         -- gap between day + date rows (px)

  -- Calendar: Day Marker
  day_marker = {
    enabled = true,
    width = 18,     -- chevron width (px)
    height = 12,    -- chevron height (px)
    y_offset = -18, -- offset from top of day row (px)
    color = roles.text_secondary,
    alpha = 0.90,
  },

  -- Calendar: Event Notes
  event_notes = {
    enabled = true,
    y_offset = -100, -- baseline offset above the accent line (px)
    x_pad = 32,      -- horizontal padding from the accent line drops (px)
    line_gap = 4,    -- extra gap between stacked event lines (px)
    font = fonts.value_c,
    text_size = 16,
    color = tones.tone2,
    alpha = 0.85,
    bullet_radius = 4,
    bullet_gap = 12,
    bullet_color = nil,    -- falls back to theme.chassis.stroke_color
    bullet_alpha = 0.90,
    day_bullet_radius = 4, -- event day bullet radius above accent line (px)
    day_bullet_gap = 8,    -- gap between accent line and day bullet (px)
    window_days = 10,
    switch_hour = 12,
    max_lines_left = 0,
    max_lines_right = 0,
  },

  -- Calendar: Month Row
  month_font = fonts.value_c,
  month_size = 12,
  month_color = roles.text_muted,
  month_alpha = 0.95,
  month_current_color = roles.text_primary,
  month_current_alpha = 1.0,
  month_gap = 5,
  month_bg_color = roles.bg_fill,
  month_bg_alpha = 0.45,
  month_bg_gap = 6,
  month_bg_pad = 4,
  month_y_offset = 10,    -- month row vertical offset (px)
  month_row_width = 0,    -- 0 = full calendar width (px)
  month_row_padding = 14, -- padding between rails and month row (px)

  -- Calendar: Season Row
  month_season_gap = 5,
  season_font = fonts.value_c,
  season_size = 12,
  season_color = roles.text_secondary,
  season_alpha = 0.85,
  season_gap = 10,
  season_y_offset = 12,    -- season row vertical offset (px)
  season_row_width = 0,    -- 0 = full calendar width (px)
  season_row_padding = 14, -- padding between rails and season row (px)

  -- Calendar: DST Range Line
  dst = {
    enabled = true,
    stroke = 3,
    color = roles.text_primary,
    alpha = 0.20,
    y_offset = 0,     -- offset from the midpoint between month + season rows (px)
    row_width = 0,    -- 0 = full calendar width (px)
    row_padding = 14, -- padding between rails and DST row (px)
    gap_px = 6,       -- segment inset at DST start/end (px)
  },

  -- Calendar: Season Tint
  season_tint_enabled = true,
  season_tint_alpha = 0.12,
  season_tint_colors = domain.seasons,
}

----------------------------------------------------------------
-- Meters Network
----------------------------------------------------------------
theme.network = {
  -- Network: Interface
  iface = "eno1",

  -- Network: Meters
  meters = {
    enabled = true,

    -- Network: Live Meter
    live = {
      label_text = "LIVE",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2, -- tone2 main meter tone
      label_box_alpha = 1.0,

      unit_text = "",
      unit_font = fonts.value_mono,
      unit_size = 12,
      unit_color = tones.tone2, -- tone2 main meter tone
      unit_alpha = 1.0,
      unit_offset_y = 6,
      unit_gap = 0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2, -- tone2 main meter tone
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2, -- tone2 main meter tone
      tick_alpha = 1.0,
      tick_ramp_enabled = false,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp, -- semantic ramp

      tick_rect_enabled = false,
      tick_rect_w = 11,                -- distance between green lines (px)
      tick_rect_h = 60,                -- green line height (px)
      tick_rect_stroke = 3,            -- green line stroke (px)
      tick_rect_color = semantic.good, -- semantic good
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,          -- global x offset (px)
      tick_rect_offset_y = 0,          -- global y offset (px)

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1, -- tone1 chassis marker
      triangle_alpha = 0.95,

      down_min_kib = 0,
      down_max_kib = 256,
      up_min_kib = 0,
      up_max_kib = 128,
      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2, -- tone2 main meter tone
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",
      value_format_large = "%.1f",
      value_large_threshold = 1000,
      value_large_div = 1024,

      labels = {
        down = "DN",
        up = "UP",
      },

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2, -- tone2 main meter tone
      text_alpha = 1.0,
      anchor_gap = 20,

      offset_x = -350,
      offset_y = 5,
    },

    -- Network: Ping Meter
    ping = {
      enabled = true,
      label_text = "PING",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2, -- tone2 main meter tone
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2, -- tone2 main meter tone
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2, -- tone2 main meter tone
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp, -- semantic ramp

      tick_rect_enabled = true,
      tick_rect_w = 11,
      tick_rect_h = 60,
      tick_rect_stroke = 2,
      tick_rect_color = semantic.good, -- semantic good
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,
      tick_rect_offset_y = 40,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1, -- tone1 chassis marker
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2, -- tone2 main meter tone
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",

      labels = {
        left = "8.8",
        right = "1.1",
      },
      ping_left_host = "8.8.8.8",
      ping_right_host = "1.1.1.1",
      ping_min_ms = 0,
      ping_max_ms = 100,
      ping_interval = 10,

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      anchor_gap = 20,

      gap_from_live = 30, -- (px)
      offset_x = 0,
      offset_y = 0,
    },

    -- Network: VLAN Meter
    vlan = {
      enabled = true,
      label_text = "VLAN",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 188.8,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone3,
      bar_alpha = 0.6,

      inner_group_w = 94.1,
      line_alpha = 0.6,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.70,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = 4,
      triangle_offset_x = { -29, -19, -15, -15, 0 },
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      labels = { "10", "20", "30", "40", "50" },
      hosts = {
        "192.168.10.1",
        "192.168.20.1",
        "192.168.30.1",
        "192.168.40.1",
        "192.168.50.1",
      },
      dirs = { "right", "right", "right", "right", "right" },

      ping_min_ms = 0,
      ping_max_ms = 0.5,
      ping_interval = 1,

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      anchor_gap = 20,

      gap_from_ping = 30, -- (px)
      offset_x = 0,
      offset_y = 0,
    },
  },
}

----------------------------------------------------------------
-- Meters System
----------------------------------------------------------------
theme.system = {
  -- System: Meters
  meters = {
    enabled = true,

    -- System: Containment Meter
    containment = {
      enabled = true,
      label_text = "CONTAINMENT",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 188.8,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone3,
      bar_alpha = 0.6,

      inner_group_w = 94.1,
      line_alpha = 0.6,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.70,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = 4,
      triangle_offset_x = { -29, -19, -15, -15, 0 },
      triangle_color = tones.tone1, -- tone1 chassis marker
      triangle_alpha = 0.95,

      min_pct = 0,
      max_pct = 100,
      labels = { "/R", "S", "N", "E", "WD" },
      types = { "fs", "swap", "mount", "fs", "mount" },
      paths = {
        "/",
        "swap",
        "/mnt/NAS_Data",
        "/boot/efi",
        os.getenv("WD_BLACK_PATH") or "/mnt/WD_Black",
      },
      dirs = { "right", "right", "right", "right", "right" },

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      anchor_gap = 24,

      offset_x = 0,
      offset_y = 5,
    },

    -- System: GPU Meter
    gpu = {
      enabled = true,
      label_text = "GPU",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      tick_rect_enabled = true,
      tick_rect_w = 11,
      tick_rect_h = 80,
      tick_rect_stroke = 2,
      tick_rect_color = semantic.good,
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,
      tick_rect_offset_y = 30,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",

      min_pct = 0,
      max_pct = 100,
      name_interval = 30,
      gpu_interval = 10,
      vrm_interval = 10,

      labels = { "GPU", "VRM" },
      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,

      anchor_gap = 20,
      gap_from_containment = 30,
      offset_x = 0,
      offset_y = 0,
    },

    -- System: CPU Meter
    cpu = {
      enabled = true,
      label_text = "CPU",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      tick_rect_enabled = true,
      tick_rect_w = 11,
      tick_rect_h = 90,
      tick_rect_stroke = 2,
      tick_rect_color = semantic.good,
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,
      tick_rect_offset_y = 25,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",

      min_pct = 0,
      max_pct = 100,
      name_interval = 300,
      labels = { "CPU", "RAM" },
      label_gap = 4,

      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      anchor_gap = 20,
      gap_from_gpu = 30,
      offset_x = 0,
      offset_y = 0,
    },
  },
}

-- Network locals
local iface = (theme.network and theme.network.iface) or "eno1"

----------------------------------------------------------------
-- Top Middle Module
----------------------------------------------------------------
theme.top_row = {
  -- Top Row: Containers
  containers = {
    enabled = true,
    -- Top Row: Containers Style
    rect_h = 24,
    rect_gap = 4,
    rect_color = roles.panel_fill,
    rect_alpha = 1.0,
    rect_stroke_color = roles.panel_text,
    rect_stroke_alpha = 1.0,
    rect_stroke_width = 8,

    text_font = fonts.title,
    text_size = 14,
    text_color = roles.panel_text,
    text_alpha = 1.0,

    value_text_font = fonts.title,
    value_text_size = 14,
    value_text_color = roles.marker,
    value_text_alpha = 1.0,
    value_offset_x = 174,
    value_align_left = "center",
    value_align_right = "center",

    cap_enabled = true,
    cap_width = 30,
    cap_gap = 188,
    cap_color = roles.panel_fill,
    cap_alpha = 0.95,

    inner_pad = 16,
    label_offset_y = 0,
    value_offset_y = 0,

    -- Top Row: Containers Left
    left = {
      enabled = true,
      width = 160,
      offset_x = -177,
      offset_y = -15,
      label_lines = {
        { source = "${execi 10 sh -c '" .. net_extras .. " wan_ip_label | grep -q \"(VPN)\" && echo \"VPN IP\" || echo \"WAN IP\"'}" },
        { text = "LAN IP" },
        { text = "DNS SERVER" },
      },

      lines = {
        {
          source = "${execi 10 sh -c '" .. wan_ip .. " >/dev/null 2>&1; " .. net_extras .. " wan_ip'}",
          screenshot_key = "wan_ip"
        },
        { source = "${addr " .. iface .. "}" },
        { source = "${execi 60 " .. net_extras .. " dns1 " .. iface .. "}" },
      },

    },
    -- Top Row: Containers Right
    right = {
      enabled = true,
      width = 160,
      offset_x = 177,
      offset_y = -15,
      label_lines = {
        { text = "KERNEL" },
        { text = "MBD" },
        { text = "INCEPTION" },
      },

      lines = {
        { source = "${execi 10 sh -c 'uname -r | sed s/generic/G/'}" },
        { source = "${execi 300 sh -c 'cat /sys/devices/virtual/dmi/id/board_name | sed s/-DELUXE\\ II//'}" },
        { source = "${execi 3600 sh -c 'b=$(stat -c %W / 2>/dev/null); if [ \"$b\" = \"-1\" ] || [ -z \"$b\" ]; then b=$(stat -c %Y / 2>/dev/null); fi; now=$(date +%s); days=$(( (now - b) / 86400 )); if [ $days -lt 0 ]; then days=0; fi; printf \"SPAN %04d\" \"$days\"'}" },
      },
    },
  },

  -- Top Row: Title
  title = {
    enabled = true,
    source =
    "${execi 3600 sh -c 'grep -m1 \"^CODENAME=\" /etc/linuxmint/info 2>/dev/null | cut -d= -f2 | tr -d \"\\\"\" | tr \"[:lower:]\" \"[:upper:]\"'}",
    font = fonts.title,
    size = 24,
    color = roles.text_primary,
    alpha = 1.0,
    offset_x = 0,
    offset_y = 90,
  },

  -- Top Row: Celestial Line
  celestial_line = {
    enabled = true,
    line_length = 680,
    stroke = 1,
    gap_px = 10,
    pad_px = 12,
    color = roles.chrome,
    alpha = 0.60,
    horizon_color = roles.chrome,
    night_color = roles.chrome,
    horizon_center_color = roles.text_primary,
    horizon_edge_color = roles.chrome,
    horizon_fade_pct = 0.20,
    horizon_edge_px = 20,
    horizon_pct = 0.65,
    offset_x = 0,
    offset_y = -52,

    labels = {
      enabled = true,
      text_w = "W",
      text_e = "E",
      font = fonts.value_c,
      size = 14,
      color = roles.marker,
      alpha = 0.90,
      gap = 12,
      offset_x = 0,
      offset_y = 0,
      offset_left_x = 0,
      offset_right_x = 0,
    },

    glyph_set = "astronomicon",
    font = "auto",
    font_astronomicon = pick_font({ "Astronomicon" }, "Astronomicon"),
    font_unicode = pick_font({ "Symbola", "DejaVu Sans" }, "Symbola"),

    glyph_pt = 16,
    glyph_color = roles.text_primary,
    glyph_alpha = 0.95,
    planet_render = "glyphs",

    debug_mode = false,
    debug_theta = { ALL = 45 },

    glyphs = {
      SUN = {
        pt = 34,
        color = roles.marker,
        alpha = 0.95,
        dr = -2,
        rot_deg = 0,
      },
      MOON = {
        pt = 26,
        color = roles.marker,
        alpha = 0.95,
        dr = -2,
        rot_deg = 0,
      },
      MERCURY = {
        pt = 20,
        color = tones.tone3,
        alpha = 0.75,
        dr = -2,
        rot_deg = 0,
      },
      VENUS = {
        pt = 20,
        color = tones.tone3,
        alpha = 0.70,
        dr = -2,
        rot_deg = 0,
      },
      MARS = {
        pt = 20,
        color = tones.tone3,
        alpha = 0.70,
        dr = -2,
        rot_deg = 0,
      },
      JUPITER = {
        pt = 20,
        color = tones.tone3,
        alpha = 0.60,
        dr = -2,
        rot_deg = 0,
      },
      SATURN = {
        pt = 20,
        color = tones.tone3,
        alpha = 0.65,
        dr = -2,
        rot_deg = 0,
      },
    },

    planet_circles = {
      VENUS   = { r = 6, color = domain.planets.venus },   -- cream-yellow
      MARS    = { r = 7, color = domain.planets.mars },    -- orange
      JUPITER = { r = 7, color = domain.planets.jupiter }, -- pale tan
      SATURN  = { r = 6, color = domain.planets.saturn },  -- pale gold
      MERCURY = { r = 5, color = domain.planets.mercury }, -- gray-silver
    },
  },

  -- Top Row: Time
  time = {
    enabled = true,
    font = fonts.title,
    font_utc = fonts.value_c,
    font_date = fonts.value_c,
    size_time = 32,
    size_utc = 15,
    size_date = 20,
    color = roles.text_muted,
    color_utc = roles.text_secondary,
    color_date = roles.text_secondary,
    alpha = 1.0,
    alpha_utc = 0.50,
    alpha_date = 0.50,
    line_gap = 0,
    gap_time_utc = -6, -- (px)
    gap_utc_date = 8,  -- (px)
    offset_x = 0,
    offset_y = 60,
    source_time = "${time %H:%M}",
    source_utc =
    "${tztime UTC %H:%M} (${time %Z} ${execpi 300 date +%z | awk '{s=substr($0,1,1); h=substr($0,2,2)+0; m=substr($0,4,2)+0; if(m==0) printf(\"%s%d\",s,h); else printf(\"%s%d:%02d\",s,h,m)}'})",
    source_date = "${time %Y.%m.%d}",
    utc_prefix = "UTC ",
  },

  -- Top Row: Speedtest
  speedtest = {
    enabled = true,
    script = SUITE_DIR .. "/scripts/speedtest_snapshot.sh",
    server_id = 26915,
    refresh_interval = 300,
    baseline_down_mbps = 500,
    baseline_up_mbps = 40,
    fallback_down_mbps = 500,
    max_age_days = 7,
    font_big = fonts.title,
    font_small = "Rajdhani",
    size_big = 60,
    size_small = 14,
    color_big = tones.tone3,   -- tone3 light support
    color_small = tones.tone2, -- tone3 light support
    alpha = 1.0,
    line_gap = 6,
    small_align = "right",
    small_offset_x = 0,
    offset_x = -260,
    offset_y = 200,
  },

  -- Top Row: CPU Temp
  cpu_temp = {
    enabled = true,
    source = "${hwmon temp 1}C",
    font = fonts.title,
    size = 60,
    color = tones.tone3, -- tone3 light support
    alpha = 1.0,
    offset_x = 260,
    offset_y = 200,
    history_enabled = true,
    history_window = 3600,
    history_interval = 60,
    history_font = "Rajdhani",
    history_size = 14,
    history_color = tones.tone2, -- tone3 light support
    history_alpha = 1.0,
    history_offset_x = 0,
    history_offset_y = 40,
  },
}

----------------------------------------------------------------
-- Station Model (left dock)
----------------------------------------------------------------
theme.station_model = {
  -- Station Model: Data & Cache
  enabled = true,
  station = "KMEM",
  wrap_col = 240,
  cache_ttl = 60,
  cache_path = "",
  debug_metar = "",
  debug = false,

  -- Station Model: Anchor & Layout
  center_x_offset = -900,
  center_y_offset = 69,
  center_text_y = true,

  -- Station Model: Typography
  font_symbol = "WX Symbols",
  font_value = "auto",
  font_small = "auto",
  font_numbers = fonts.value_mono,

  -- Station Model: Palette & Alpha
  color_symbol = tones.tone4,
  color_cloud = tones.tone2,
  color_wx = tones.tone3,
  color_tendency = tones.tone4,
  color_text = tones.tone4,
  color_dim = tones.tone4,
  alpha_symbol = 1.00,
  alpha_text = 0.85,

  -- Station Model: Sizing
  cloud_size = 30,
  wx_size = 38,
  value_size = 16,
  vis_size = 16,
  tendency_size = 16,
  vis_fraction_glyphs = true,

  -- Station Model: Core Geometry
  circle = {
    enabled = true,
    radius = 105,
    offset_y = 0,
    stroke_width = 8.0,
    fill_color = tones.tone1,
    fill_alpha = 0.00,
    season_tint_enable = true,
    season_tint_amount = 0.06,
    stroke_color = tones.tone0,
    stroke_alpha = 1.00,
  },
  circle_outer = {
    enabled = false,
    radius = nil,
    radius_offset = 6,
    stroke_width = 8.0,
    stroke_color = tones.tone4,
    stroke_alpha = 1.00,
  },
  compass = {
    enabled = true,
    offset = -10,
    length_major = 12,
    length_mid = 8,
    length_minor = 5,
    width_major = 4.0,
    width_mid = 3.0,
    width_minor = 2.0,
    wind_length = 0,
    wind_width = 0,
    wind_length_add = 1.6,
    wind_width_add = 1.2,
    color_major = tones.tone4,
    color_mid = tones.tone3,
    color_minor = tones.tone3,
    color_wind = roles.chassis,
    alpha = 0.90,
    wind_alpha = 1.00,
    n_label = {
      enabled = true,
      text = "N",
      offset = 10,
      size = 16,
      color = tones.tone3,
      alpha = 0.70,
    },
  },

  -- Station Model: Wind
  wind = {
    staff_len = 63,
    staff_start = 19,
    line_width = 3.0,
    barb_spacing = 8,
    barb_len = 22,
    half_barb_len = 12,
    barb_angle_deg = 70,
    barb_side = "cw",
    pennant_len = 18,
    pennant_width = 10,
    pennant_height = 14,
    color = tones.tone4,
    alpha = 0.50,
    calm_circle = false,
    calm_radius = 8,
  },
  wind_text = {
    enabled = true,
    offset_x = 0,
    offset_y = -2,
    size = 16,
    color = roles.text_primary,
    alpha = 0.80,
  },

  -- Station Model: Metric Offsets
  temp_dew = {
    dx = -50,
    dy = -42,
    gap = 80,
    center_x = nil,
  },
  slp = {
    dx = 32,
    dy = -42,
  },
  vis = {
    dx = -68,
    dy = 0,
    frac_font = "Nimbus Mono PS",
    frac_size = 24,
    frac_dx = 4,
    frac_dy = 0,
  },
  tendency = {
    enabled = true,
    dx = 32,
    dy = 0,
    value_dx = 0,
  },
  tendency_glyph = {
    enabled = true,
    dx = 0,
    dy = 0,
    size = 25,
  },
  precip = {
    dx = 30,
    dy = 38,
    size = 16,
  },
  wx = {
    dx = 0,
    dy = 0,
  },
  wx_glyph = {
    dx = -44,
    dy = 0,
  },

  -- Station Model: Labels
  temp_label = {
    enabled = false,
  },
  dew_label = {
    enabled = false,
  },
  slp_label = {
    enabled = false,
  },
  vis_label = {
    enabled = false,
  },
  tendency_label = {
    enabled = false,
  },
  station_label = {
    enabled = true,
    font = "auto",
    size = 16,
    color = tones.tone4,
    alpha = 1.0,
    x_offset = -40,
    y_offset = -234,
  },

  -- Station Model: Formatting & Fallbacks
  show_precip = true,
  show_tendency = nil,
  wind_vrb_label = "VRB",
  missing = "/",
  missing_dim_alpha = 0.35,

  -- Station Model: Meters
  -- SLP meter config (matches network/cpu/gpu meters where possible)
  meters = {
    enabled = true,
    slp = {
      enabled = true,
      label_text = "SLP",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 158,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 70,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = -5,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      hpa_min = 950,
      hpa_max = 1050,
      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_gap = 6,
      value_offset_y = 0,
      value_left_dx = 0,
      value_right_dx = 0,

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      offset_x = 230,
      offset_y = 4,
      labels = {
        down = "inHG",
        up = "hPa",
      },
    },
  },
}

----------------------------------------------------------------
-- Weather (middle row)
----------------------------------------------------------------
theme.weather_widget = {
  -- positioning (from window center)
  center_x_offset = 20,
  center_y_offset = -120,

  -- widget title / brackets
  title_text = "WEATHER",
  title_size = 24,
  title_alpha = 0.75,
  title_y_offset = 90,
  title_font = "auto",
  draw_title = false,
  draw_brackets = false,

  -- city label
  city_offset_x = 140,
  city_offset_y = 80,
  city_font = fonts.value_c,
  city_size = 16,
  city_color = tones.tone3,
  city_alpha = 0.85,
  sun_enabled = true,
  sun_font = "auto",
  sun_size = 14,
  sun_color = tones.tone3,
  sun_alpha = 0.85,
  sun_offset_x = 14,
  sun_offset_y = 28,
  sun_line_gap = 2,

  -- current icon
  icon_size = 128,
  icon_offset_x = -260,
  icon_offset_y = 100,

  -- temp/humidity
  temp_offset_x = -90,
  temp_offset_y = 100,
  temp_font = "auto",
  temp_size = 35,
  temp_color = tones.tone4,
  temp_alpha = 0.95,

  humidity_offset_x = -90,
  humidity_offset_y = 130,
  humidity_font = fonts.value_c,
  humidity_size = 20,
  humidity_color = tones.tone4,
  humidity_alpha = 0.85,
}

theme.weather = {
  -- current/forecast icon selection
  icon_set = "owm_maroon",
  icon_cache_dir = "icons/gtex62-tri-hud",

  vline = {
    length = 60,
    width = 4,
    color = tones.tone2,
    alpha = 1.0,
    dx = -160,
    dy = 70,
  },

  -- Forecast strip
  forecast = {
    x_offset = -60,
    y_offset = 180,
    font = "auto",
    font_size = 20,
    dow_weight = "bold",
    tiles = 6,
    tile_w = 64,
    gap = 26,
    tile = { w = 64, h = 110 },
    date = {
      pt = 14,
      dy = 4,
      color = tones.tone3,
    },
    icon = {
      size = 50,
      dy = 50,
    },
    temps = {
      font = "auto",
      weight = "bold",
      pt = 20,
      dy = 115,
      color_hi = tones.tone4,
      color_lo = tones.tone2,
    },
    alpha = 1.0,
  },

  -- METAR / TAF
  aviation_style = { -- Applies to METAR, TAF and Advisories sections
    font = fonts.value_mono,
    size = 16,
    color = tones.tone2,
    alpha = 0.99,
    line_gap = 4,
    auto_stack = false,
    gap_lines = 1,
  },
  metar = {
    enabled = true,
    station = "KMEM",
    wrap_col = 66,
    pad_cols = 0,
    max_lines = 6,
    x_offset = 310,
    y_offset = -47,
  },
  taf = {
    enabled = true,
    station = "KMEM",
    wrap_col = 66,
    pad_cols = 0,
    max_lines = 7,
    indent_cols = 5,
    cache_ttl = 30,
    x_offset = 312,
    y_offset = 110,
  },
  advisories = {
    enabled = false,
    station = "KMEM",
    radius_nm = 300,
    wrap_col = 42,
    pad_cols = 16,
    max_lines = 3,
    x_offset = 260,
    y_offset = 240,
  },
}

----------------------------------------------------------------
-- AP Section Mode
----------------------------------------------------------------
theme.ap_section_mode = "atmos" -- "ap" | "atmos"

----------------------------------------------------------------
-- AP Pulse Nodes
----------------------------------------------------------------
theme.ap_pulse_nodes = {
  enabled = true,
  center_offset_x = -920,
  center_offset_y = 0,
  outer_radius = 110,
  ring_count = 8,
  ring_stroke = 2,
  ring_color = tones.tone1,
  ring_alpha = 1.0,
  sun_radius = 10,
  sun_color = semantic.active,
  sun_alpha = 1.0,
  planet_radius = 4,
  planet_colors = {
    tones.tone4,   -- tone4 brightest (Mercury)
    tones.tone3,   -- tone3 accent detail (Venus)
    semantic.good, -- semantic good (Earth)
    tones.tone4,   -- tone4 brightest (Mars)
    tones.tone3,   -- tone3 accent detail (Jupiter)
    tones.tone4,   -- tone4 brightest (Saturn)
    tones.tone3,   -- tone3 accent detail (Uranus)
    tones.tone4,   -- tone4 brightest (Neptune)
  },
  planet_alpha = 1.0,
  planet_angles = { -15, 30, 75, 120, 165, 210, 255, 300 },
  neptune_period_days = 0.3, -- speed up planet rotations. 0.5 = Neptune 12 hours, 1 = Neptune 24 hours, etc.

  grid = {
    enabled = true,
    cols = 5,
    rows = 5,
    cell_size = 25,
    gap = 18,
    gap_from_helio = 40,
    offset_x = 0,
    offset_y = 0,
    colors = {
      tones.tone3,
      tones.tone0,
      tones.tone4,
      tones.tone1,
    },
    alpha = 1.0,
    stroke_width = 0,
    stroke_color = tones.tone0,
    stroke_alpha = 1.0,
    intervals = { 5, 7, 10 },
    interval_weights = { 2, 3, 6 },
    rotation_choices = { 0, 45 },
  },
}

----------------------------------------------------------------
-- Atmos Array (air quality meters)
----------------------------------------------------------------
theme.atmos_array = {
  enabled = true,
  label = {
    text = "ATMOS ARRAY",
    gap_width = 260,    -- (px)
    gap_offset = -860,  -- (px)
    font = fonts.title, -- PRO_SQUARE_EXT
    size = 21,
    color = tones.tone4,
    alpha = 1.0,
    y_offset = 0,
  },
  status = {
    enabled = false,
    size = 10,     -- square size (px)
    offset_x = 30, -- from left edge of bottom-left rail (px)
    offset_y = 0,  -- relative to rail vertical center (px)
    color_ok = roles.darkest,
    color_fallback = tones.tone2,
    alpha = 1.0,
  },
  aqi_indicator = {
    enabled = true,
    size = 10,      -- square size (px)
    offset_x = 318, -- from left edge of bottom-left rail (px)
    offset_y = 0,   -- relative to rail vertical center (px)
    alpha = 0.5,
    colors = {
      good = domain.aqi.good,                     -- 0-50 (rgb 0,228,0)
      moderate = domain.aqi.moderate,             -- 51-100 (rgb 255,255,0)
      usg = domain.aqi.usg,                       -- 101-150 (rgb 255,126,0)
      unhealthy = domain.aqi.unhealthy,           -- 151-200 (rgb 255,0,0)
      very_unhealthy = domain.aqi.very_unhealthy, -- 201-300 (rgb 143,63,151)
      hazardous = domain.aqi.hazardous,           -- 301-500 (rgb 126,0,35)
    },
  },
  meters = {
    enabled = true,
    anchor_gap = 20, -- gap from bottom-left connector edge (px)
    group_gap = 30,  -- gap between meter groups (px)
    offset_x = -350, -- global x offset for the meter block (px)
    offset_y = 5,    -- global y offset for the meter block (px)

    style = {
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      unit_text = "", -- optional unit label for pair meters (e.g., "UG/M3")
      unit_font = fonts.value_mono,
      unit_size = 12,
      unit_color = tones.tone2,
      unit_alpha = 1.0,
      unit_offset_y = 6, -- unit label baseline offset (px)
      unit_gap = 0,      -- extra gap between label and bars when unit_text is set (px)

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.80,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp, -- semantic ramp

      tick_rect_enabled = true,        -- green "good" marker lines
      tick_rect_w = 6,                 -- base x offset from tick center (px)
      tick_rect_stroke = 2,            -- line stroke (px)
      tick_rect_color = semantic.good,
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0, -- global x offset (px)
      tick_rect_offset_y = 0, -- global y offset (px)

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",
      value_format_large = "%.1f",
      value_large_threshold = 1000,
      value_large_div = 1000,

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
    },
    source_markers = {
      enabled = true,
      size = 6,           -- marker square size (px)
      offset_x = 0,       -- horizontal offset from label center (px)
      offset_y = -175,    -- vertical offset below label center (px)
      alpha = 0.60,       -- uses atmos_array.status colors

      debug = false,      -- force visible debug markers
      debug_size = 14,    -- override size when debug=true (px)
      debug_offset_x = 0, -- override x offset when debug=true (px)
      debug_offset_y = 0, -- override y offset when debug=true (px)
    },

    pair1 = {
      label_text = "AEROSOL",
      labels = { left = "PM2", right = "O3" },
      min_left = 0,               -- PM2 lower bound
      max_left = 200,             -- PM2 upper bound
      min_right = 0,              -- O3 lower bound
      max_right = 300,            -- O3 upper bound
      good_offset_x = { -11, 0 }, -- per-value x offset from tick center (px)
      good_offset_y = { 0, 0 },   -- per-value y offset (px)
    },
    pair2 = {
      label_text = "OXIDANTS",
      labels = { left = "PM1", right = "NO2" },
      min_left = 0,               -- PM1 lower bound
      max_left = 300,             -- PM1 upper bound
      min_right = 0,              -- NO2 lower bound
      max_right = 200,            -- NO2 upper bound
      good_offset_x = { -11, 0 }, -- per-value x offset from tick center (px)
      good_offset_y = { 0, 0 },   -- per-value y offset (px)
    },
    gas = {
      label_text = "GASES",
      unit_text = "", -- optional unit label for gas array (e.g., "UG/M3")
      unit_font = fonts.value_mono,
      unit_size = 12,
      unit_color = tones.tone2,
      unit_alpha = 1.0,
      unit_offset_y = 0, -- unit label baseline offset (px)

      label_box_w = 188.8,
      label_box_h = 17.5,
      label_gap = 4,
      inner_group_w = 94.1,

      min_values = { 0, 0, 0, 0, 0 },          -- per-gas lower bounds (O3, NO2, SO2, CO, NH3)
      max_values = { 300, 200, 50, 5000, 50 }, -- per-gas upper bounds (O3, NO2, SO2, CO, NH3)

      labels = { "O3", "NO", "SO", "CO", "NH3" },
      dirs = { "right", "right", "right", "right", "right" },
      triangle_offset_x = { -29, -19, -15, -15, 0 },
      triangle_inset = 4,
      good_offset_x = { 0, 0, 0, 0, 0 }, -- per-gas x offset (px)
      good_offset_y = { 0, 0, 0, 0, 0 }, -- per-gas y offset (px)
    },
  },
}


----------------------------------------------------------------
-- Nexus Array (wireframe hemisphere)
----------------------------------------------------------------
theme.nexus_array = {
  enabled = true,
  offset_x = 320,
  offset_y = 660,
  width = 1000,
  height = 700,
  stroke_width = 2,
  color = tones.tone4,
  alpha = 1.0,
  lat_lines = 13,
  lon_lines = 7,
  draw_outline = true,
  draw_base = true,
  draw_center_meridian = true,
  lon_skip = 0,
  lon_scale_x = 1.12,
  lon_scale_y = 1.0,
  rotation = {
    enabled = true,     -- master on/off
    mode = "drift",     -- "rotate" (angle) or "drift" (per-update px -> angle)
    period_seconds = 1, -- full rotation period when mode="rotate"
    offset_seconds = 1, -- phase offset for rotate mode
    step_px = 4,        -- pixels per update when mode="drift"
    cycle_px = 0,       -- wrap distance in px (0 = auto = 2 * width)
    use_updates = true, -- use ${updates} ticks (false = os.time)
  },
  perspective = 2.6,
  samples = 140,
  clip_y = -150,
  text = {
    text = "ARRAY STATUS: FAIL!",
    text2 = "INCOMPLETE VARIABLE COLLATION",
    text3 = "PROBABILITY MATRIX RE-CONFIGURING",
    text4 = "ERROR STATE RECONCILIATION",
    font = fonts.title,
    size = 16,
    color = tones.tone1,
    alpha = 1.0,
    offset_x = -700,
    offset_y = -380,
    line_gap = 18,
    reveal_enabled = true,
    reveal_interval = 6,
    hold_seconds = 15,
    clear_seconds = 5,
  },
  segmented_line = {
    enabled = true,
    offset_x = -280,
    offset_y = -250,
    circle_radius = 6,
    circle_color = tones.tone3,
    circle_alpha = 1.0,
    active_color = tones.tone1,
    active_alpha = 1.0,
    active_interval = 1,
    line_color = tones.tone3,
    line_alpha = 1.0,
    line_width = 2,
    segments = {
      { angle_deg = -10, length = 190 },
      { angle_deg = 35,  length = 70 },
      { angle_deg = -5,  length = 80 },
      { angle_deg = 25,  length = 70 },
      { angle_deg = 5,   length = 130 },
    },
  },
  grid = {
    enabled = true,
    offset_x = -650,
    offset_y = -290,
    rows = 3,
    cols = 3,
    cell_size = 26,
    gap = 4,
    colors = {
      tones.tone3,
      tones.tone0,
      tones.tone4,
      tones.tone1,
    },
    alpha = 1.0,
    interval = 5,
  },
}

----------------------------------------------------------------
-- Nexus Array (pfSense)
----------------------------------------------------------------
theme.nexus_array_pfsense = {
  enabled = true,
  offset_x = 0,
  offset_y = 285,
  group_gap = 20,                                             -- spacing between vertical meter groups (px)
  values_enabled = true,                                      -- show numeric rate values beside triangles
  placeholder_value = "---",                                  -- fallback text when values are disabled/unavailable
  keys = { "WAN", "HOME", "IOT", "GUEST", "INFRA", "CAM" },   -- data keys / interface order
  labels = { "WAN", "HOME", "IoT", "GUEST", "INFRA", "CAM" }, -- rendered label text

  -- pfSense rate normalization
  link_mbps = {
    WAN = 700,
    HOME = 700,
    IOT = 700,
    GUEST = 700,
    INFRA = 700,
    CAM = 700,
  },
  link_mbps_in = {
    WAN = 500,
    HOME = 100,
    IOT = 100,
    GUEST = 50,
    INFRA = 100,
    CAM = 100,
  },
  link_mbps_out = {
    WAN = 50,
    HOME = 100,
    IOT = 100,
    GUEST = 100,
    INFRA = 100,
    CAM = 100,
  },
  floors_mbps = {
    WAN = 0,
    HOME = 0,
    IOT = 0,
    GUEST = 0,
    INFRA = 0,
    CAM = 0,
  },
  scale_mode = "sqrt", -- linear | sqrt | log
  scale_log_base = 4.0,
  scale_log_min_norm = 0.0008,
  scale_sqrt_gamma = 0.35,
  value_decimal_cutoff_mbps = 10, -- show x.x below this Mbps value, then switch to whole Mbps
  clamp_min_pct = 0.0,            -- normalized lower clamp (0..1)
  clamp_max_pct = 1.0,            -- normalized upper clamp (0..1)
  smoothing_alpha = 0.35,         -- EMA alpha for triangle movement
}
----------------------------------------------------------------
-- Biome Array
----------------------------------------------------------------

theme.biome_array = {
  enabled = true,
  pollen_file = "config/pollen_mem_v1.csv", -- replace with your own region-specific file under config/
  meters = {
    enabled = true,
    offset_x = 0,
    offset_y = 5,

    solar = {
      enabled = true,
      label_text = "SOLAR",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 188.8,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      inner_group_w = 94.1,
      line_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.80,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = 4,
      triangle_offset_x = { -29, -19, -15, -15, 0 },
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      min_pct = 0,
      max_pct = 100,
      labels = { "UV", "VI", "IR", "CL", "RAD" },
      dirs = { "right", "right", "right", "right", "right" },
      values = { 0, 0, 0, 0, 0 },

      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      anchor_gap = 24,

      offset_x = 0,
      offset_y = 0,
    },

    pair1 = {
      enabled = true,
      label_text = "FLORA",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      tick_rect_enabled = true,
      tick_rect_w = 11,
      tick_rect_h = 80,
      tick_rect_stroke = 2,
      tick_rect_color = semantic.good,
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,
      tick_rect_offset_y = 30,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",

      min_pct = 0,
      max_pct = 100,

      labels = { "TR", "GR" },
      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      values = { 0, 0 },

      anchor_gap = 20,
      gap_from_solar = 30,
      offset_x = 0,
      offset_y = 0,
    },

    pair2 = {
      enabled = true,
      label_text = "SPORE",
      label_font = 'Orbitron Black',
      label_size = 13,
      label_color = tones.tone0,
      label_alpha = 1.0,
      label_box_w = 97.4,
      label_box_h = 17.5,
      label_box_color = tones.tone2,
      label_box_alpha = 1.0,

      bar_w = 40.2,
      bar_h = 169.8,
      bar_gap = 18,
      bar_stroke = 1,
      bar_color = tones.tone2,
      bar_alpha = 1.0,

      tick_w = 1,
      tick_gap = 2,
      tick_len = 6,
      tick_h = 143.5,
      tick_color = tones.tone2,
      tick_alpha = 1.0,
      tick_ramp_enabled = true,
      tick_ramp_start_pct = 0.50,
      tick_ramp_full_pct = 0.95,
      tick_ramp_color = semantic.ramp,

      tick_rect_enabled = true,
      tick_rect_w = 11,
      tick_rect_h = 90,
      tick_rect_stroke = 2,
      tick_rect_color = semantic.good,
      tick_rect_alpha = 1.0,
      tick_rect_offset_x = 0,
      tick_rect_offset_y = 25,

      triangle_enabled = true,
      triangle_w = 10,
      triangle_h = 12,
      triangle_offset_y = 0,
      triangle_inset = -4,
      triangle_color = tones.tone1,
      triangle_alpha = 0.95,

      value_font = fonts.value_mono,
      value_size = 14,
      value_color = tones.tone2,
      value_alpha = 1.0,
      value_offset_x = -42,
      value_offset_y = 5,
      value_format = "%03.0f",

      min_pct = 0,
      max_pct = 100,

      labels = { "WD", "MD" },
      label_gap = 4,
      text_gap = 10,
      text_font = fonts.title,
      text_size = 13,
      text_color = tones.tone2,
      text_alpha = 1.0,
      values = { 0, 0 },

      anchor_gap = 20,
      gap_from_pair1 = 30,
      offset_x = 0,
      offset_y = 0,
    },
  },
}

return theme
