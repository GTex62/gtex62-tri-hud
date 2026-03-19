--[[
  ${CONKY_SUITE_DIR}/lua/widgets/volvelle.lua
  Celestial glyph line (flattened volvelle) for the top middle module.
]]

require "cairo"

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local CACHE_DIR = os.getenv("CONKY_CACHE_DIR") or ((os.getenv("XDG_CACHE_HOME") or (HOME .. "/.cache")) .. "/conky")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local get_theme = util.get_theme
local set_rgba = util.set_rgba
local draw_text_center_mid = util.draw_text_center_mid
local read_file = util.read_file
local parse_vars_file = util.parse_vars_file

local cairo_pattern_create_linear = _G.cairo_pattern_create_linear
local cairo_pattern_add_color_stop_rgba = _G.cairo_pattern_add_color_stop_rgba
local cairo_set_source = _G.cairo_set_source
local cairo_pattern_destroy = _G.cairo_pattern_destroy

local M = {}
local last_theta = {}

local function scale_for(layout, w, h)
  if layout then
    local mode = layout.scale_mode
    if mode == "manual" then
      return tonumber(layout.scale) or 1.0
    end
  end
  local bw = (layout and layout.base_width) or 3840
  local bh = (layout and layout.base_height) or 2160
  local sx = w / bw
  local sy = h / bh
  return math.min(sx, sy)
end

local function read_sky_vars(path)
  local out = {}
  local f = io.open(path, "r")
  if not f then return out end
  for line in f:lines() do
    local k, v = line:match("^%s*([A-Za-z0-9_]+)%s*=%s*([%-0-9%.]+)%s*$")
    if k and v then
      out[k] = tonumber(v) -- last occurrence wins
    end
  end
  f:close()
  return out
end

local function owm_daily_cache_path()
  local vars_path = SUITE_DIR .. "/config/owm.vars"
  local v = parse_vars_file(vars_path)
  local cache_path = v.OWM_DAILY_CACHE
  if not cache_path or cache_path == "" then
    cache_path = CACHE_DIR .. "/owm_forecast.json"
  end
  return cache_path
end

local function read_json_num_first(json, key)
  if not json then return nil end
  local m = json:match([[\"]] .. key .. [[\"%s*:%s*(%d+)]])
  return m and tonumber(m) or nil
end

local function sun_theta_from_owm()
  local j = read_file(owm_daily_cache_path())
  local sr = read_json_num_first(j, "sunrise")
  local ss = read_json_num_first(j, "sunset")

  if not sr or not ss then
    j = read_file(CACHE_DIR .. "/owm_current.json")
    sr = read_json_num_first(j, "sunrise")
    ss = read_json_num_first(j, "sunset")
  end

  if not sr or not ss or ss <= sr then return nil end
  local now = os.time()
  local day_p = (now - sr) / (ss - sr)
  if day_p >= 0 and day_p <= 1 then
    return day_p * 180.0
  end

  -- Night: map sunset->next sunrise across the bottom half (180..360)
  local sr_next = sr + 86400
  local ss_prev = ss - 86400
  local night_p
  if now > ss then
    night_p = (now - ss) / (sr_next - ss)
  else
    night_p = (now - ss_prev) / (sr - ss_prev)
  end
  if night_p < 0 then night_p = 0 elseif night_p > 1 then night_p = 1 end
  return 180.0 + (night_p * 180.0)
end

local function theta_to_angle(theta_deg)
  if theta_deg == nil then return nil end
  local t = theta_deg % 360
  if t < 0 then t = t + 360 end
  return t
end

local function draw_glyph(cr, x, y, glyph, font_face, font_size, col, alpha, rot)
  if not x or not y then return end
  set_rgba(cr, col, alpha)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, font_size)

  local ext = (cairo_text_extents_t and cairo_text_extents_t.create) and cairo_text_extents_t:create() or nil
  if ext then cairo_text_extents(cr, glyph, ext) end
  cairo_save(cr)
  cairo_translate(cr, x, y)
  if rot then cairo_rotate(cr, rot) end
  if ext then
    cairo_move_to(cr, -(ext.width / 2 + ext.x_bearing), ext.height / 2)
  else
    cairo_move_to(cr, 0, 0)
  end
  cairo_show_text(cr, glyph)
  cairo_restore(cr)
end

local function draw_circle(cr, x, y, radius, col, alpha)
  if not x or not y then return end
  set_rgba(cr, col, alpha)
  cairo_arc(cr, x, y, radius, 0, 2 * math.pi)
  cairo_fill(cr)
end

local function build_line_segments(line_len, gap_len, horizon_pct)
  local total = math.max(0, line_len or 0)
  local gap = math.max(0, gap_len or 0)
  local visible = math.max(0, total - (gap * 2))
  local hp = tonumber(horizon_pct) or 0.50
  if hp < 0 then hp = 0 elseif hp > 1 then hp = 1 end
  local day_len = visible * hp
  local night_len = math.max(0, (visible - day_len) / 2)
  local left = -total / 2

  local left_night_left = left
  local left_night_right = left + night_len
  local day_left = left_night_right + gap
  local day_right = day_left + day_len
  local right_night_left = day_right + gap
  local right_night_right = left + total

  return {
    total = total,
    gap = gap,
    visible = visible,
    horizon_pct = hp,
    night_len = night_len,
    day_len = day_len,
    left = left,
    left_night_left = left_night_left,
    left_night_right = left_night_right,
    day_left = day_left,
    day_right = day_right,
    right_night_left = right_night_left,
    right_night_right = right_night_right,
  }
end

local function x_for_theta(theta_deg, seg)
  local t = theta_to_angle(theta_deg)
  if t == nil then return nil end
  if seg.total <= 0 then return nil end

  if t < 180 then
    local span = seg.day_len + (seg.gap * 2)
    if span <= 0 then return nil end
    local p = t / 180.0
    local start_x = seg.right_night_left
    return start_x - (p * span)
  end

  if seg.night_len <= 0 then return nil end
  local p = (t - 180.0) / 180.0
  if p < 0.5 then
    local q = p / 0.5
    return seg.left_night_right - (q * seg.night_len)
  end
  local q = (p - 0.5) / 0.5
  return seg.right_night_right - (q * seg.night_len)
end

local function draw_line_segments(cr, cx, cy, seg, stroke_w, col, alpha, horizon_col, horizon_alpha, night_col, night_alpha,
  horizon_center_col, horizon_center_alpha, horizon_edge_col, horizon_edge_alpha, horizon_center_pct, horizon_edge_px)
  if seg.total <= 0 or stroke_w <= 0 then return end
  cairo_set_line_width(cr, stroke_w)
  cairo_set_line_cap(cr, CAIRO_LINE_CAP_BUTT)

  set_rgba(cr, night_col or col, night_alpha or alpha)
  cairo_new_path(cr)
  cairo_move_to(cr, cx + seg.left_night_left, cy)
  cairo_line_to(cr, cx + seg.left_night_right, cy)
  cairo_stroke(cr)

  set_rgba(cr, horizon_col or col, horizon_alpha or alpha)
  cairo_new_path(cr)
  cairo_move_to(cr, cx + seg.day_left, cy)
  cairo_line_to(cr, cx + seg.day_right, cy)
  local horizon_len = seg.day_right - seg.day_left
  local edge_px = math.max(0, horizon_edge_px or 0)
  if edge_px * 2 < horizon_len and edge_px > 0 then
    set_rgba(cr, night_col or col, night_alpha or alpha)
    cairo_new_path(cr)
    cairo_move_to(cr, cx + seg.day_left, cy)
    cairo_line_to(cr, cx + seg.day_left + edge_px, cy)
    cairo_stroke(cr)
  end

  local inner_left = seg.day_left + edge_px
  local inner_right = seg.day_right - edge_px
  local inner_len = inner_right - inner_left
  if inner_len > 0 then
    local use_center = horizon_center_col or horizon_col or col
    local use_edge = horizon_edge_col or night_col or col
    local use_center_alpha = horizon_center_alpha or horizon_alpha or alpha
    local use_edge_alpha = horizon_edge_alpha or night_alpha or alpha
    local pct = tonumber(horizon_center_pct)
    if pct == nil then pct = 1.0 end
    if pct < 0 then pct = 0 elseif pct > 1 then pct = 1 end
    local fade = (1.0 - pct) / 2.0
    if fade <= 0 then
      set_rgba(cr, use_center, use_center_alpha)
      cairo_new_path(cr)
      cairo_move_to(cr, cx + inner_left, cy)
      cairo_line_to(cr, cx + inner_right, cy)
      cairo_stroke(cr)
    elseif fade >= 0.5 then
      set_rgba(cr, use_edge, use_edge_alpha)
      cairo_new_path(cr)
      cairo_move_to(cr, cx + inner_left, cy)
      cairo_line_to(cr, cx + inner_right, cy)
      cairo_stroke(cr)
    else
      local pat = cairo_pattern_create_linear(cx + inner_left, cy, cx + inner_right, cy)
      local function stop(at, c, a)
        local r = c[1] or 1
        local g = c[2] or 1
        local b = c[3] or 1
        cairo_pattern_add_color_stop_rgba(pat, at, r, g, b, a or 1)
      end
      stop(0, use_edge, use_edge_alpha)
      stop(fade, use_center, use_center_alpha)
      stop(1 - fade, use_center, use_center_alpha)
      stop(1, use_edge, use_edge_alpha)
      cairo_set_source(cr, pat)
      cairo_new_path(cr)
      cairo_move_to(cr, cx + inner_left, cy)
      cairo_line_to(cr, cx + inner_right, cy)
      cairo_stroke(cr)
      cairo_pattern_destroy(pat)
    end
  end

  if edge_px * 2 < horizon_len and edge_px > 0 then
    set_rgba(cr, night_col or col, night_alpha or alpha)
    cairo_new_path(cr)
    cairo_move_to(cr, cx + seg.day_right - edge_px, cy)
    cairo_line_to(cr, cx + seg.day_right, cy)
    cairo_stroke(cr)
  elseif edge_px == 0 then
    cairo_stroke(cr)
  end

  set_rgba(cr, night_col or col, night_alpha or alpha)
  cairo_new_path(cr)
  cairo_move_to(cr, cx + seg.right_night_left, cy)
  cairo_line_to(cr, cx + seg.right_night_right, cy)
  cairo_stroke(cr)
end

local function draw_volvelle_line_impl(cr, t, layout, cx, cy)
  if conky_window == nil then return end

  local w, h = conky_window.width, conky_window.height
  local s = scale_for(layout, w, h)
  local function px(v) return v * s end

  local top_row = t.top_row or {}
  local v = (type(top_row.celestial_line) == "table") and top_row.celestial_line or {}
  if v.enabled == false then return end

  local line_len = px(tonumber(v.line_length) or 360)
  local line_gap = px(tonumber(v.gap_px) or 10)
  local line_stroke = px(tonumber(v.stroke) or 3)
  local line_col = v.color or (t.tones and t.tones.tone2) or { 0.60, 0.60, 0.60 }
  local line_alpha = tonumber(v.alpha) or 0.90
  local horizon_col = v.horizon_color or v.day_color
  local horizon_alpha = tonumber(v.horizon_alpha or v.day_alpha)
  local horizon_center_col = v.horizon_center_color or v.day_center_color
  local horizon_center_alpha = tonumber(v.horizon_center_alpha or v.day_center_alpha)
  local horizon_edge_col = v.horizon_edge_color or v.day_edge_color
  local horizon_edge_alpha = tonumber(v.horizon_edge_alpha or v.day_edge_alpha)
  local horizon_center_pct = tonumber(v.horizon_fade_pct or v.day_fade_pct) or 1.0
  local horizon_edge_px = px(tonumber(v.horizon_edge_px or v.day_edge_px) or 0)
  local night_col = v.night_color
  local night_alpha = tonumber(v.night_alpha)
  local pad_px = px(tonumber(v.pad_px) or 0)

  local horizon_pct = tonumber(v.horizon_pct or v.day_pct) or 0.50
  local seg = build_line_segments(line_len, line_gap, horizon_pct)
  draw_line_segments(cr, cx, cy, seg, line_stroke, line_col, line_alpha, horizon_col, horizon_alpha, night_col, night_alpha,
    horizon_center_col, horizon_center_alpha, horizon_edge_col, horizon_edge_alpha, horizon_center_pct, horizon_edge_px)

  local labels = (type(v.labels) == "table") and v.labels or {}
  if labels.enabled ~= false then
    local text_w = tostring(labels.text_w or "W")
    local text_e = tostring(labels.text_e or "E")
    local font = labels.font or (t.fonts and t.fonts.value_c) or "Sans"
    local size = px(tonumber(labels.size) or 12)
    local color = labels.color or line_col
    local alpha = tonumber(labels.alpha) or line_alpha
    local gap = px(tonumber(labels.gap) or 8)
    local off_x = px(tonumber(labels.offset_x) or 0)
    local off_y = px(tonumber(labels.offset_y) or 0)
    local off_l = px(tonumber(labels.offset_left_x) or 0)
    local off_r = px(tonumber(labels.offset_right_x) or 0)
    local y = cy + off_y
    if text_w ~= "" then
      draw_text_center_mid(cr, cx + seg.left - gap + off_x + off_l, y, text_w, font, size, color, alpha)
    end
    if text_e ~= "" then
      draw_text_center_mid(cr, cx + seg.left + seg.total + gap + off_x + off_r, y, text_e, font, size, color, alpha)
    end
  end

  local glyph_set = v.glyph_set or "astronomicon"
  local font_face = v.font
  if font_face == nil or font_face == "" or font_face == "auto" then
    if glyph_set == "unicode" then
      font_face = v.font_unicode or "Symbola"
    else
      font_face = v.font_astronomicon or "Astronomicon"
    end
  end
  local glyphs = (type(v.glyphs) == "table") and v.glyphs or {}
  local function glyph_opt(name, key, default)
    local gcfg = glyphs[name]
    if type(gcfg) == "table" and gcfg[key] ~= nil then return gcfg[key] end
    return default
  end

  local function rot_rad(name, default)
    local deg = glyph_opt(name, "rot_deg", default)
    if deg == nil then return 0 end
    return (tonumber(deg) or 0) * math.pi / 180
  end

  local glyph_size = px(tonumber(v.glyph_pt) or 16)
  local glyph_col = v.glyph_color or (t.tones and t.tones.tone4) or { 1, 1, 1 }
  local glyph_alpha = tonumber(v.glyph_alpha) or 0.95
  local planet_render = v.planet_render or "glyphs"
  local planet_circles = (type(v.planet_circles) == "table") and v.planet_circles or {}
  local function gray(vv) return { vv, vv, vv } end
  local tones = t.tones or {}
  local moon_col = tones.tone4 or gray(0.92)
  local planet_cols = {
    MERCURY = tones.tone3 or gray(0.70),
    VENUS   = tones.tone3 or gray(0.80),
    MARS    = tones.tone3 or gray(0.75),
    JUPITER = tones.tone3 or gray(0.85),
    SATURN  = tones.tone3 or gray(0.78),
  }

  local sun_size = px(glyph_opt("SUN", "pt", v.sun_pt or (v.glyph_pt or 16)))
  local sun_col = glyph_opt("SUN", "color", v.sun_color or { 1.00, 0.62, 0.00 })
  local sun_alpha = glyph_opt("SUN", "alpha", v.sun_alpha or 0.95)
  local sun_dy = px(glyph_opt("SUN", "dr", v.sun_dr or 0))

  local moon_size = px(glyph_opt("MOON", "pt", v.moon_pt or (v.glyph_pt or 16)))
  local moon_col_override = glyph_opt("MOON", "color", nil)
  if moon_col_override ~= nil then moon_col = moon_col_override end
  local moon_alpha = glyph_opt("MOON", "alpha", v.moon_alpha or glyph_alpha)
  local moon_dy = px(glyph_opt("MOON", "dr", v.moon_dr or 0))

  local function planet_cfg(name, def_col, def_dy)
    local col = glyph_opt(name, "color", def_col)
    local alpha = glyph_opt(name, "alpha", glyph_alpha)
    local pt = glyph_opt(name, "pt", v.planet_pt or (v.glyph_pt or 16))
    local dy = px(glyph_opt(name, "dr", def_dy or 0))
    return col, alpha, pt, dy
  end

  local mercury_col, mercury_alpha, mercury_pt, mercury_dy = planet_cfg("MERCURY", planet_cols.MERCURY, -8)
  local venus_col, venus_alpha, venus_pt, venus_dy = planet_cfg("VENUS", planet_cols.VENUS, -4)
  local mars_col, mars_alpha, mars_pt, mars_dy = planet_cfg("MARS", planet_cols.MARS, 4)
  local jupiter_col, jupiter_alpha, jupiter_pt, jupiter_dy = planet_cfg("JUPITER", planet_cols.JUPITER, 8)
  local saturn_col, saturn_alpha, saturn_pt, saturn_dy = planet_cfg("SATURN", planet_cols.SATURN, 12)

  local sky = read_sky_vars(CACHE_DIR .. "/sky.vars")

  local debug_mode = v.debug_mode == true
  local debug_theta = v.debug_theta
  local function stable_theta(key, theta)
    if theta == nil then
      return last_theta[key]
    end
    last_theta[key] = theta
    return theta
  end
  local function pick_theta(key, fallback)
    if not debug_mode then return fallback end
    if type(debug_theta) == "number" then return debug_theta end
    if type(debug_theta) == "table" then
      local val = debug_theta[key]
      if val == nil then val = debug_theta.ALL end
      if val ~= nil then
        local num = tonumber(val)
        if num ~= nil then return num end
      end
    end
    return fallback
  end

  local function moon_theta_from_rise_set()
    local fallback = pick_theta("MOON", sky.MOON_THETA)
    if debug_mode then return fallback end
    local rise_ts = sky.MOON_RISE_TS
    local set_ts = sky.MOON_SET_TS
    if not (rise_ts and set_ts) then return fallback end

    local now = os.time()
    if set_ts < rise_ts then
      -- Handle wrap when next_set occurs before next_rise (crosses midnight)
      local rise_prev = rise_ts - 86400
      local set_next = set_ts + 86400
      if now >= rise_prev and now <= set_ts then
        local p = (now - rise_prev) / math.max(1, set_ts - rise_prev)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      elseif now >= set_ts and now <= rise_ts then
        local p = (now - set_ts) / math.max(1, rise_ts - set_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return 180.0 + (p * 180.0)
      elseif now >= rise_ts and now <= set_next then
        local p = (now - rise_ts) / math.max(1, set_next - rise_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      end
    else
      if now >= rise_ts and now <= set_ts then
        -- Moon above horizon: east (0°) → west (180°)
        local p = (now - rise_ts) / math.max(1, set_ts - rise_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      end

      -- Moon below horizon: west (180°) → east (360°)
      if now < rise_ts then
        local prev_set = sky.MOON_SET_PREV_TS or (set_ts - 86400)
        if prev_set and rise_ts > prev_set then
          local p = (now - prev_set) / math.max(1, rise_ts - prev_set)
          if p < 0 then p = 0 elseif p > 1 then p = 1 end
          return 180.0 + (p * 180.0)
        end
      elseif now > set_ts then
        local next_rise = rise_ts + 86400
        local p = (now - set_ts) / math.max(1, next_rise - set_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return 180.0 + (p * 180.0)
      end
    end

    return fallback
  end

  local glyph_map = {
    astronomicon = {
      SUN = "Q",
      MOON = "R",
      MERCURY = "S",
      VENUS = "T",
      MARS = "U",
      JUPITER = "V",
      SATURN = "W",
    },
    unicode = {
      SUN = "☉",
      MOON = "☽",
      MERCURY = "☿",
      VENUS = "♀",
      MARS = "♂",
      JUPITER = "♃",
      SATURN = "♄",
    },
  }
  local gmap = glyph_map[(glyph_set == "unicode") and "unicode" or "astronomicon"]

  local function sun_theta_from_rise_set()
    local rise_ts = sky.SUN_RISE_TS
    local set_ts = sky.SUN_SET_TS
    if not (rise_ts and set_ts) then return nil end

    local now = os.time()
    if set_ts < rise_ts then
      local rise_prev = rise_ts - 86400
      local set_next = set_ts + 86400
      if now >= rise_prev and now <= set_ts then
        local p = (now - rise_prev) / math.max(1, set_ts - rise_prev)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      elseif now >= set_ts and now <= rise_ts then
        local p = (now - set_ts) / math.max(1, rise_ts - set_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return 180.0 + (p * 180.0)
      elseif now >= rise_ts and now <= set_next then
        local p = (now - rise_ts) / math.max(1, set_next - rise_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      end
    else
      if now >= rise_ts and now <= set_ts then
        local p = (now - rise_ts) / math.max(1, set_ts - rise_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return p * 180.0
      end

      if now < rise_ts then
        local prev_set = sky.SUN_SET_PREV_TS or (set_ts - 86400)
        if prev_set and rise_ts > prev_set then
          local p = (now - prev_set) / math.max(1, rise_ts - prev_set)
          if p < 0 then p = 0 elseif p > 1 then p = 1 end
          return 180.0 + (p * 180.0)
        end
      elseif now > set_ts then
        local next_rise = rise_ts + 86400
        local p = (now - set_ts) / math.max(1, next_rise - set_ts)
        if p < 0 then p = 0 elseif p > 1 then p = 1 end
        return 180.0 + (p * 180.0)
      end
    end

    return nil
  end

  local sun_theta = stable_theta("SUN", pick_theta("SUN", sun_theta_from_owm() or sun_theta_from_rise_set() or sky.SUN_THETA))
  local bodies = {
    { key = "SUN", glyph = gmap.SUN, theta = sun_theta, dy = sun_dy, rot = rot_rad("SUN", 0), pt = sun_size, col = sun_col, alpha = sun_alpha },
    { key = "MOON", glyph = gmap.MOON, theta = stable_theta("MOON", moon_theta_from_rise_set()), dy = moon_dy, rot = rot_rad("MOON", 0), pt = moon_size, col = moon_col, alpha = moon_alpha },
    { key = "MERCURY", glyph = gmap.MERCURY, theta = stable_theta("MERCURY", pick_theta("MERCURY", sky.MERCURY_THETA)), dy = mercury_dy, rot = rot_rad("MERCURY", 0), pt = mercury_pt, col = mercury_col, alpha = mercury_alpha },
    { key = "VENUS", glyph = gmap.VENUS, theta = stable_theta("VENUS", pick_theta("VENUS", sky.VENUS_THETA)), dy = venus_dy, rot = rot_rad("VENUS", 0), pt = venus_pt, col = venus_col, alpha = venus_alpha },
    { key = "MARS", glyph = gmap.MARS, theta = stable_theta("MARS", pick_theta("MARS", sky.MARS_THETA)), dy = mars_dy, rot = rot_rad("MARS", 0), pt = mars_pt, col = mars_col, alpha = mars_alpha },
    { key = "JUPITER", glyph = gmap.JUPITER, theta = stable_theta("JUPITER", pick_theta("JUPITER", sky.JUPITER_THETA)), dy = jupiter_dy, rot = rot_rad("JUPITER", 0), pt = jupiter_pt, col = jupiter_col, alpha = jupiter_alpha },
    { key = "SATURN", glyph = gmap.SATURN, theta = stable_theta("SATURN", pick_theta("SATURN", sky.SATURN_THETA)), dy = saturn_dy, rot = rot_rad("SATURN", 0), pt = saturn_pt, col = saturn_col, alpha = saturn_alpha },
  }

  local list = {}
  for _, b in ipairs(bodies) do
    local x_rel = x_for_theta(b.theta, seg)
    if x_rel then
      b.x_rel = x_rel
      table.insert(list, b)
    end
  end

  if pad_px > 0 and #list > 1 then
    table.sort(list, function(a, b) return a.x_rel < b.x_rel end)
    local min_x = seg.left
    local max_x = seg.left + seg.total
    local prev = nil
    for _, b in ipairs(list) do
      local x = b.x_rel
      if prev then
        if (x - prev) < pad_px then
          x = prev + pad_px
        end
      end
      if x < min_x then x = min_x end
      if x > max_x then x = max_x end
      b.x_adj = x
      prev = x
    end
  end

  for _, b in ipairs(bodies) do
    local x_rel = b.x_adj or b.x_rel
    local y = (cy or 0) + (b.dy or 0)
    if x_rel then
      local x = (cx or 0) + x_rel
      local is_planet = (b.key ~= "SUN" and b.key ~= "MOON")
      if planet_render == "circles" and is_planet then
        local pc = planet_circles[b.key] or {}
        local radius = px(tonumber(pc.r) or ((b.pt or glyph_size) / 2))
        local col = pc.color or b.col or glyph_col
        local alpha = tonumber(pc.alpha) or (type(col) == "table" and col[4]) or b.alpha or glyph_alpha
        draw_circle(cr, x, y, radius, col, alpha)
      else
        draw_glyph(cr, x, y, b.glyph, font_face, b.pt or glyph_size, b.col or glyph_col, b.alpha or glyph_alpha, b.rot)
      end
    end
  end
end

function M.draw_line(cr, t, layout, cx, cy)
  if not cr or not t then return end
  draw_volvelle_line_impl(cr, t, layout or {}, cx or 0, cy or 0)
end

return M
