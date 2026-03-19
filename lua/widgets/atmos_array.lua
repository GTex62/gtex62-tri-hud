local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local air_quality = dofile(SUITE_DIR .. "/lua/lib/air_quality.lua")

local M = {}

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function pick(tbl, idx)
  if type(tbl) ~= "table" then return nil end
  return tbl[idx]
end

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_center_mid = ctx.draw_text_center_mid
  local draw_text_left = ctx.draw_text_left
  local draw_text_right = ctx.draw_text_right
  local rail_left = ctx.rail_left
  local top_y = ctx.top_y
  local top_h = ctx.top_h
  local left_x = ctx.left_x
  local conn_y = ctx.conn_y
  local conn_h = ctx.conn_h
  local atmos = ctx.atmos or {}

  local meters = atmos.meters or {}
  if meters.enabled == false then return end

  local scales = util.parse_vars_file(SUITE_DIR .. "/config/atmos_scales.env") or {}
  local scale_key = {
    pm1 = "PM10",
    pm25 = "PM25",
    pm10 = "PM10",
    o3 = "O3",
    no2 = "NO2",
    so2 = "SO2",
    co = "CO",
    nh3 = "NH3",
  }

  local function scale_max(key, fallback)
    local sk = scale_key[key]
    local v = sk and tonumber(scales[sk .. "_MAX"] or "")
    if v then return v end
    return fallback
  end

  local function scale_green(key, fallback)
    local sk = scale_key[key]
    local v = sk and tonumber(scales[sk .. "_GREEN"] or "")
    if v then return v end
    return fallback
  end

  local data = air_quality.read_cache()
  local status = atmos.status or {}
  local marker = meters.source_markers or {}
  local marker_enabled = (marker.enabled ~= false)
  local marker_size = px(tonumber(marker.size) or 6)
  local marker_ox = px(tonumber(marker.offset_x) or 0)
  local marker_oy = px(tonumber(marker.offset_y) or 10)
  local marker_alpha = tonumber(marker.alpha) or 1.0
  local marker_ok = status.color_ok or { 0, 0, 0 }
  local marker_fb = status.color_fallback or { 1, 1, 1 }
  local marker_outline = false
  local marker_outline_w = 1
  local marker_outline_col = { 1, 1, 1 }
  local marker_outline_alpha = 1.0

  if marker.debug == true then
    marker_enabled = true
    marker_size = px(tonumber(marker.debug_size) or math.max(tonumber(marker.size) or 6, 14))
    marker_ox = px(tonumber(marker.debug_offset_x) or 0)
    marker_oy = px(tonumber(marker.debug_offset_y) or 0)
    marker_alpha = 1.0
    marker_ok = { 1.0, 0.35, 0.0 }
    marker_fb = { 0.0, 0.65, 1.0 }
    marker_outline = true
    marker_outline_w = px(1)
    marker_outline_col = { 1.0, 1.0, 1.0 }
    marker_outline_alpha = 1.0
  end

  local function is_airnow_value(key)
    local selected = data.airnow_selected or {}
    return selected[key] == true
  end

  if status.enabled ~= false then
    local size = px(tonumber(status.size) or 10)
    local ox = px(tonumber(status.offset_x) or 24)
    local oy = px(tonumber(status.offset_y) or 0)
    local x = rail_left + ox
    local y = top_y + ((top_h - size) / 2) + oy
    local col_ok = status.color_ok or { 0, 0, 0 }
    local col_fb = status.color_fallback or { 1, 1, 1 }
    local col = (data.airnow_valid == true) and col_ok or col_fb
    local alpha = tonumber(status.alpha) or 1.0
    set_rgba(cr, col, alpha)
    cairo_rectangle(cr, x, y, size, size)
    cairo_fill(cr)
  end

  local aqi_indicator = atmos.aqi_indicator or {}
  if aqi_indicator.enabled ~= false then
    local aqi_val = tonumber(data.aqi)
    local airnow_aqi = tonumber(data.airnow_aqi)
    local airnow_aqi_ts = tonumber(data.airnow_aqi_ts)
    local use_airnow = false
    if airnow_aqi ~= nil and airnow_aqi_ts ~= nil then
      local age = os.time() - airnow_aqi_ts
      if age < 0 then age = 0 end
      use_airnow = age <= 3600
    end
    if use_airnow and airnow_aqi ~= nil then
      aqi_val = airnow_aqi
    end
    if aqi_val ~= nil then
      if aqi_val <= 5 then
        local map = { [1] = 50, [2] = 100, [3] = 150, [4] = 200, [5] = 300 }
        aqi_val = map[aqi_val] or aqi_val
      end
      local size = px(tonumber(aqi_indicator.size) or 10)
      local ox = px(tonumber(aqi_indicator.offset_x) or 300)
      local oy = px(tonumber(aqi_indicator.offset_y) or tonumber(status.offset_y) or 0)
      local x = rail_left + ox
      local y = top_y + ((top_h - size) / 2) + oy
      local colors = aqi_indicator.colors or {}
      local col = colors.good or { 0.00, 0.89, 0.00 }
      if aqi_val >= 301 then
        col = colors.hazardous or { 0.49, 0.00, 0.14 }
      elseif aqi_val >= 201 then
        col = colors.very_unhealthy or { 0.56, 0.25, 0.59 }
      elseif aqi_val >= 151 then
        col = colors.unhealthy or { 1.00, 0.00, 0.00 }
      elseif aqi_val >= 101 then
        col = colors.usg or { 1.00, 0.49, 0.00 }
      elseif aqi_val >= 51 then
        col = colors.moderate or { 1.00, 1.00, 0.00 }
      end
      local alpha = tonumber(aqi_indicator.alpha) or 1.0
      set_rgba(cr, col, alpha)
      cairo_rectangle(cr, x, y, size, size)
      cairo_fill(cr)
    end
  end

  local style = meters.style or {}
  local function gget(group, key)
    if group and group[key] ~= nil then return group[key] end
    return style[key]
  end

  local function group_metrics(group)
    local label_w = px(tonumber(gget(group, "label_box_w")) or 97.4)
    local label_h = px(tonumber(gget(group, "label_box_h")) or 17.5)
    local bar_w = px(tonumber(gget(group, "bar_w")) or 40.2)
    local bar_h = px(tonumber(gget(group, "bar_h")) or 169.8)
    local bar_gap = px(tonumber(gget(group, "bar_gap")) or 10)
    local bar_stroke = px(tonumber(gget(group, "bar_stroke")) or 1)
    local label_gap = px(tonumber(gget(group, "label_gap")) or 10)
    local text_gap = px(tonumber(gget(group, "text_gap")) or 10)
    local text_size = tonumber(gget(group, "text_size")) or 14
    local unit_text = tostring(gget(group, "unit_text") or "")
    local unit_gap = px(tonumber(gget(group, "unit_gap")) or 0)
    local unit_space = (unit_text ~= "" and unit_gap or 0)
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + unit_space + bar_h + text_gap + text_size
    return {
      label_w = label_w,
      label_h = label_h,
      bar_w = bar_w,
      bar_h = bar_h,
      bar_gap = bar_gap,
      bar_stroke = bar_stroke,
      label_gap = label_gap,
      text_gap = text_gap,
      text_size = text_size,
      group_w = group_w,
      group_h = group_h,
    }
  end

  local function draw_dual_group(group, metrics, x, y, left_key, right_key, left_val, right_val, left_src, right_src)
    local label_w = metrics.label_w
    local label_h = metrics.label_h
    local bar_w = metrics.bar_w
    local bar_h = metrics.bar_h
    local bar_gap = metrics.bar_gap
    local bar_stroke = metrics.bar_stroke
    local label_gap = metrics.label_gap
    local text_gap = metrics.text_gap
    local text_size = metrics.text_size
    local group_w = metrics.group_w

    local label_x = x + (group_w - label_w) / 2
    local label_y = y

    set_rgba(cr, gget(group, "label_box_color") or { 0.75, 0.75, 0.75 }, tonumber(gget(group, "label_box_alpha")) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = gget(group, "label_font") or "Orbitron Black"
    local label_size = tonumber(gget(group, "label_size")) or 14
    local label_color = gget(group, "label_color") or { 0, 0, 0 }
    local label_alpha = tonumber(gget(group, "label_alpha")) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2), tostring(group.label_text or "AIR"), label_font, label_size, label_color, label_alpha)

    local unit_text = tostring(gget(group, "unit_text") or "")
    local unit_gap = px(tonumber(gget(group, "unit_gap")) or 0)
    if unit_text ~= "" then
      local unit_font = gget(group, "unit_font") or label_font
      local unit_size = tonumber(gget(group, "unit_size")) or 11
      local unit_color = gget(group, "unit_color") or { 0.60, 0.60, 0.60 }
      local unit_alpha = tonumber(gget(group, "unit_alpha")) or 1.0
      local unit_oy = px(tonumber(gget(group, "unit_offset_y")) or 0)
      local unit_y = label_y + label_h + unit_oy
      draw_text_center_mid(cr, label_x + (label_w / 2), unit_y, unit_text, unit_font, unit_size, unit_color, unit_alpha)
    end
    local unit_space = (unit_text ~= "" and unit_gap or 0)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap + unit_space

    set_rgba(cr, gget(group, "bar_color") or { 0.60, 0.60, 0.60 }, tonumber(gget(group, "bar_alpha")) or 1.0)
    cairo_set_line_width(cr, bar_stroke)

    cairo_move_to(cr, bars_x, bars_y)
    cairo_line_to(cr, bars_x + bar_w, bars_y)
    cairo_line_to(cr, bars_x + bar_w, bars_y + bar_h)
    cairo_line_to(cr, bars_x, bars_y + bar_h)
    cairo_stroke(cr)

    local rx = bars_x + bar_w + bar_gap
    cairo_move_to(cr, rx + bar_w, bars_y)
    cairo_line_to(cr, rx, bars_y)
    cairo_line_to(cr, rx, bars_y + bar_h)
    cairo_line_to(cr, rx + bar_w, bars_y + bar_h)
    cairo_stroke(cr)

    local tick_w = px(tonumber(gget(group, "tick_w")) or 1)
    local tick_gap = px(tonumber(gget(group, "tick_gap")) or 2)
    local tick_len = px(tonumber(gget(group, "tick_len")) or 6)
    local tick_h = px(tonumber(gget(group, "tick_h")) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = gget(group, "tick_color") or gget(group, "bar_color") or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(gget(group, "tick_alpha")) or tonumber(gget(group, "bar_alpha")) or 1.0
    local ramp_enabled = (gget(group, "tick_ramp_enabled") ~= false)
    local ramp_start = tonumber(gget(group, "tick_ramp_start_pct")) or 0.50
    local ramp_full = tonumber(gget(group, "tick_ramp_full_pct")) or 0.95
    local ramp_col = gget(group, "tick_ramp_color") or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
    local span = tick_end_y - tick_start_y
    if span <= 0 then span = 1 end

    local function blend_color(a, b, tval)
      tval = math.max(0, math.min(1, tval))
      return {
        (a[1] or 0) + ((b[1] or 0) - (a[1] or 0)) * tval,
        (a[2] or 0) + ((b[2] or 0) - (a[2] or 0)) * tval,
        (a[3] or 0) + ((b[3] or 0) - (a[3] or 0)) * tval,
      }
    end

    local function color_for_y(yv)
      if not ramp_enabled then return base_tick end
      local pct = (tick_end_y - yv) / span
      if pct <= ramp_start then return base_tick end
      if pct >= ramp_full then return ramp_col end
      local tval = (pct - ramp_start) / (ramp_full - ramp_start)
      return blend_color(base_tick, ramp_col, tval)
    end

    local function draw_dash_column(cx)
      local half = tick_len / 2
      local yv = tick_start_y
      while yv <= tick_end_y do
        local col = color_for_y(yv)
        set_rgba(cr, col, tick_alpha)
        cairo_move_to(cr, cx - half, yv)
        cairo_line_to(cr, cx + half, yv)
        cairo_stroke(cr)
        yv = yv + tick_w + tick_gap
      end
    end

    local tick_cx = x + (group_w / 2)
    draw_dash_column(tick_cx)

    local tri_w = px(tonumber(gget(group, "triangle_w")) or 10)
    local tri_h = px(tonumber(gget(group, "triangle_h")) or 12)
    local tri_oy = px(tonumber(gget(group, "triangle_offset_y")) or 0)
    local inset = px(tonumber(gget(group, "triangle_inset")) or 2)
    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local left_cy = center_cy
    local right_cy = center_cy

    local left_min = tonumber(group.min_left or 0) or 0
    local right_min = tonumber(group.min_right or 0) or 0
    local left_max = tonumber(group.max_left) or scale_max(left_key, 100) or 100
    local right_max = tonumber(group.max_right) or scale_max(right_key, 100) or 100
    local left_has = (left_val ~= nil)
    local right_has = (right_val ~= nil)
    local left_value = tonumber(left_val or 0) or 0
    local right_value = tonumber(right_val or 0) or 0
    local span_px = tick_bot - tick_top
    if span_px < 0 then span_px = 0 end

    if gget(group, "tick_rect_enabled") ~= false then
      local line_w = px(tonumber(gget(group, "tick_rect_w")) or 0)
      local line_ox = px(tonumber(gget(group, "tick_rect_offset_x")) or 0)
      local line_oy = px(tonumber(gget(group, "tick_rect_offset_y")) or 0)
      local line_stroke = px(tonumber(gget(group, "tick_rect_stroke")) or 1)
      local line_col = gget(group, "tick_rect_color") or (t.semantic and t.semantic.good) or { 0.00, 0.39, 0.00 }
      local line_alpha = tonumber(gget(group, "tick_rect_alpha")) or tick_alpha
      local good_vals = group.good_values or {}
      local offx = group.good_offset_x or {}
      local offy = group.good_offset_y or {}

      local function value_y(value, min_v, max_v)
        if max_v <= min_v then return tick_end_y end
        local pct = clamp((value - min_v) / (max_v - min_v), 0, 1)
        return tick_end_y - ((tick_end_y - tick_start_y) * pct)
      end

      local left_default = scale_green(left_key, left_min)
      local right_default = scale_green(right_key, right_min)
      local left_good = tonumber(pick(good_vals, 1) or left_default or left_min) or left_min
      local right_good = tonumber(pick(good_vals, 2) or right_default or right_min) or right_min
      local left_top = value_y(left_good, left_min, left_max) + line_oy + px(tonumber(pick(offy, 1)) or 0)
      local right_top = value_y(right_good, right_min, right_max) + line_oy + px(tonumber(pick(offy, 2)) or 0)
      local left_x = tick_cx + line_w + line_ox + px(tonumber(pick(offx, 1)) or 0)
      local right_x = tick_cx + line_w + line_ox + px(tonumber(pick(offx, 2)) or 0)
      local left_h = math.max(0, tick_end_y - left_top)
      local right_h = math.max(0, tick_end_y - right_top)

      set_rgba(cr, line_col, line_alpha)
      cairo_set_line_width(cr, line_stroke)
      cairo_move_to(cr, left_x, tick_end_y - left_h)
      cairo_line_to(cr, left_x, tick_end_y)
      cairo_move_to(cr, right_x, tick_end_y - right_h)
      cairo_line_to(cr, right_x, tick_end_y)
      cairo_stroke(cr)
    end

    if left_max > left_min then
      local pct = clamp((left_value - left_min) / (left_max - left_min), 0, 1)
      left_cy = tick_bot - (span_px * pct)
    end
    if right_max > right_min then
      local pct = clamp((right_value - right_min) / (right_max - right_min), 0, 1)
      right_cy = tick_bot - (span_px * pct)
    end

    local lx = bars_x + bar_w - inset
    local rx_edge = rx + inset

    if gget(group, "triangle_enabled") ~= false then
      local tri_base = gget(group, "triangle_color") or { 0.40, 0.08, 0.12 }
      local tri_alpha = tonumber(gget(group, "triangle_alpha")) or 0.95

      if left_has then
        set_rgba(cr, tri_base, tri_alpha)
        cairo_move_to(cr, lx - tri_w, left_cy)
        cairo_line_to(cr, lx, left_cy - (tri_h / 2))
        cairo_line_to(cr, lx, left_cy + (tri_h / 2))
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      if right_has then
        set_rgba(cr, tri_base, tri_alpha)
        cairo_move_to(cr, rx_edge + tri_w, right_cy)
        cairo_line_to(cr, rx_edge, right_cy - (tri_h / 2))
        cairo_line_to(cr, rx_edge, right_cy + (tri_h / 2))
        cairo_close_path(cr)
        cairo_fill(cr)
      end
    end

    local text_font = gget(group, "text_font") or label_font
    local text_color = gget(group, "text_color") or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(gget(group, "text_alpha")) or 1.0

    do
      local value_font = gget(group, "value_font") or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(gget(group, "value_size")) or text_size
      local value_color = gget(group, "value_color") or text_color
      local value_alpha = tonumber(gget(group, "value_alpha")) or text_alpha
      local value_dx = px(tonumber(gget(group, "value_offset_x")) or 6)
      local value_dy = px(tonumber(gget(group, "value_offset_y")) or 0)
      local fmt = gget(group, "value_format") or "%.0f"
      local fmt_large = gget(group, "value_format_large") or "%.1f"
      local thresh = tonumber(gget(group, "value_large_threshold")) or 1000
      local div = tonumber(gget(group, "value_large_div")) or 1000
      if div == 0 then div = 1000 end

      local function format_value(v, has_value)
        if not has_value then return "--" end
        if v >= thresh then return string.format(fmt_large, v / div) end
        return string.format(fmt, v)
      end

      draw_text_left(cr, lx + value_dx, left_cy + value_dy, format_value(left_value, left_has), value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, right_cy + value_dy, format_value(right_value, right_has), value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    local labels = group.labels or {}
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, tostring(labels.left or ""), text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y, tostring(labels.right or ""), text_font, text_size, text_color, text_alpha)

    if marker_enabled and marker_size > 0 then
      local mk = marker_size
      local cy = text_y + marker_oy
      local function draw_marker(cx, use_airnow)
        local col = use_airnow and marker_ok or marker_fb
        set_rgba(cr, col, marker_alpha)
        cairo_rectangle(cr, cx - (mk / 2) + marker_ox, cy - (mk / 2), mk, mk)
        cairo_fill(cr)
        if marker_outline then
          set_rgba(cr, marker_outline_col, marker_outline_alpha)
          cairo_set_line_width(cr, marker_outline_w)
          cairo_rectangle(cr, cx - (mk / 2) + marker_ox, cy - (mk / 2), mk, mk)
          cairo_stroke(cr)
        end
      end
      draw_marker(bars_x + (bar_w / 2), left_src == true)
      draw_marker(bars_x + bar_w + bar_gap + (bar_w / 2), right_src == true)
    end
  end

  local function gas_metrics(group)
    local label_w = px(tonumber(gget(group, "label_box_w")) or 188.8)
    local label_h = px(tonumber(gget(group, "label_box_h")) or 17.5)
    local bar_w = px(tonumber(gget(group, "bar_w")) or 40.2)
    local bar_h = px(tonumber(gget(group, "bar_h")) or 169.8)
    local bar_stroke = px(tonumber(gget(group, "bar_stroke")) or 1)
    local label_gap = px(tonumber(gget(group, "label_gap")) or 10)
    local text_gap = px(tonumber(gget(group, "text_gap")) or 10)
    local text_size = tonumber(gget(group, "text_size")) or 14
    local unit_text = tostring(gget(group, "unit_text") or "")
    local unit_gap = px(tonumber(gget(group, "unit_gap")) or 0)
    local unit_space = (unit_text ~= "" and unit_gap or 0)
    local group_w = label_w
    local group_h = label_h + label_gap + unit_space + bar_h + text_gap + text_size
    return {
      label_w = label_w,
      label_h = label_h,
      bar_w = bar_w,
      bar_h = bar_h,
      bar_stroke = bar_stroke,
      label_gap = label_gap,
      text_gap = text_gap,
      text_size = text_size,
      group_w = group_w,
      group_h = group_h,
    }
  end

  local function draw_gas_array(group, metrics, x, y, values, keys, sources)
    local label_w = metrics.label_w
    local label_h = metrics.label_h
    local bar_w = metrics.bar_w
    local bar_h = metrics.bar_h
    local bar_stroke = metrics.bar_stroke
    local label_gap = metrics.label_gap
    local text_gap = metrics.text_gap
    local text_size = metrics.text_size
    local group_w = metrics.group_w

    local label_x = x
    local label_y = y
    set_rgba(cr, gget(group, "label_box_color") or { 0.75, 0.75, 0.75 }, tonumber(gget(group, "label_box_alpha")) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = gget(group, "label_font") or "Orbitron Black"
    local label_size = tonumber(gget(group, "label_size")) or 14
    local label_color = gget(group, "label_color") or { 0, 0, 0 }
    local label_alpha = tonumber(gget(group, "label_alpha")) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2), tostring(group.label_text or "GAS ARRAY"), label_font, label_size, label_color, label_alpha)

    local unit_text = tostring(gget(group, "unit_text") or "")
    local unit_gap = px(tonumber(gget(group, "unit_gap")) or 0)
    if unit_text ~= "" then
      local unit_font = gget(group, "unit_font") or label_font
      local unit_size = tonumber(gget(group, "unit_size")) or 11
      local unit_color = gget(group, "unit_color") or { 0.60, 0.60, 0.60 }
      local unit_alpha = tonumber(gget(group, "unit_alpha")) or 1.0
      local unit_oy = px(tonumber(gget(group, "unit_offset_y")) or 6)
      local unit_y = label_y + label_h + unit_oy
      draw_text_center_mid(cr, label_x + (label_w / 2), unit_y, unit_text, unit_font, unit_size, unit_color, unit_alpha)
    end
    local unit_space = (unit_text ~= "" and unit_gap or 0)

    local bars_y = label_y + label_h + label_gap + unit_space
    local left_bar_x = x
    local right_bar_x = x + group_w - bar_w

    set_rgba(cr, gget(group, "bar_color") or { 0.60, 0.60, 0.60 }, tonumber(gget(group, "bar_alpha")) or 1.0)
    cairo_set_line_width(cr, bar_stroke)

    cairo_move_to(cr, left_bar_x, bars_y)
    cairo_line_to(cr, left_bar_x + bar_w, bars_y)
    cairo_line_to(cr, left_bar_x + bar_w, bars_y + bar_h)
    cairo_line_to(cr, left_bar_x, bars_y + bar_h)
    cairo_stroke(cr)

    cairo_move_to(cr, right_bar_x + bar_w, bars_y)
    cairo_line_to(cr, right_bar_x, bars_y)
    cairo_line_to(cr, right_bar_x, bars_y + bar_h)
    cairo_line_to(cr, right_bar_x + bar_w, bars_y + bar_h)
    cairo_stroke(cr)

    local inner_w = px(tonumber(gget(group, "inner_group_w")) or 94.1)
    local inner_x = x + (group_w - inner_w) / 2
    local line_alpha = tonumber(gget(group, "line_alpha")) or (tonumber(gget(group, "bar_alpha")) or 1.0)
    if inner_w > 0 then
      set_rgba(cr, gget(group, "bar_color") or { 0.60, 0.60, 0.60 }, line_alpha)
      cairo_set_line_width(cr, bar_stroke)
      cairo_move_to(cr, inner_x, bars_y)
      cairo_line_to(cr, inner_x + inner_w, bars_y)
      cairo_move_to(cr, inner_x, bars_y + bar_h)
      cairo_line_to(cr, inner_x + inner_w, bars_y + bar_h)
      cairo_stroke(cr)
    end

    local tick_w = px(tonumber(gget(group, "tick_w")) or 1)
    local tick_gap = px(tonumber(gget(group, "tick_gap")) or 2)
    local tick_len = px(tonumber(gget(group, "tick_len")) or 6)
    local tick_h = px(tonumber(gget(group, "tick_h")) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = gget(group, "tick_color") or gget(group, "bar_color") or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(gget(group, "tick_alpha")) or tonumber(gget(group, "bar_alpha")) or 1.0
    local ramp_enabled = (gget(group, "tick_ramp_enabled") ~= false)
    local ramp_start = tonumber(gget(group, "tick_ramp_start_pct")) or 0.50
    local ramp_full = tonumber(gget(group, "tick_ramp_full_pct")) or 0.95
    local ramp_col = gget(group, "tick_ramp_color") or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
    local span = tick_end_y - tick_start_y
    if span <= 0 then span = 1 end

    local function blend_color(a, b, tval)
      tval = math.max(0, math.min(1, tval))
      return {
        (a[1] or 0) + ((b[1] or 0) - (a[1] or 0)) * tval,
        (a[2] or 0) + ((b[2] or 0) - (a[2] or 0)) * tval,
        (a[3] or 0) + ((b[3] or 0) - (a[3] or 0)) * tval,
      }
    end

    local function color_for_y(yv)
      if not ramp_enabled then return base_tick end
      local pct = (tick_end_y - yv) / span
      if pct <= ramp_start then return base_tick end
      if pct >= ramp_full then return ramp_col end
      local tval = (pct - ramp_start) / (ramp_full - ramp_start)
      return blend_color(base_tick, ramp_col, tval)
    end

    local function draw_dash_column(cx)
      local half = tick_len / 2
      local yv = tick_start_y
      while yv <= tick_end_y do
        local col = color_for_y(yv)
        set_rgba(cr, col, tick_alpha)
        cairo_move_to(cr, cx - half, yv)
        cairo_line_to(cr, cx + half, yv)
        cairo_stroke(cr)
        yv = yv + tick_w + tick_gap
      end
    end

    local inner_step = inner_w / 3
    local centers = {
      left_bar_x + (bar_w / 2),
      inner_x + (inner_step * 0.5),
      inner_x + (inner_step * 1.5),
      inner_x + (inner_step * 2.5),
      right_bar_x + (bar_w / 2),
    }
    for _, cx in ipairs(centers) do
      draw_dash_column(cx)
    end

    if gget(group, "tick_rect_enabled") ~= false then
      local line_w = px(tonumber(gget(group, "tick_rect_w")) or 0)
      local line_ox = px(tonumber(gget(group, "tick_rect_offset_x")) or 0)
      local line_oy = px(tonumber(gget(group, "tick_rect_offset_y")) or 0)
      local line_stroke = px(tonumber(gget(group, "tick_rect_stroke")) or 1)
      local line_col = gget(group, "tick_rect_color") or (t.semantic and t.semantic.good) or { 0.00, 0.39, 0.00 }
      local line_alpha = tonumber(gget(group, "tick_rect_alpha")) or tick_alpha
      local good_vals = group.good_values or {}
      local offx = group.good_offset_x or {}
      local offy = group.good_offset_y or {}
      local span_px = math.max(0, tick_end_y - tick_start_y)

      for i = 1, 5 do
        local min_v = (type(group.min_values) == "table" and tonumber(group.min_values[i])) or 0
        local max_v = (type(group.max_values) == "table" and tonumber(group.max_values[i])) or scale_max(keys[i], 100) or 100
        local good_v = tonumber(good_vals[i])
        if good_v == nil then good_v = scale_green(keys[i], min_v) end
        if good_v == nil then good_v = min_v end
        local denom = max_v - min_v
        local pct = 0
        if denom > 0 then pct = clamp((good_v - min_v) / denom, 0, 1) end
        local top_line_y = tick_end_y - (span_px * pct)
        top_line_y = top_line_y + line_oy + px(tonumber(offy[i]) or 0)
        local line_x = (centers[i] or 0) + line_w + line_ox + px(tonumber(offx[i]) or 0)
        local h = math.max(0, tick_end_y - top_line_y)
        set_rgba(cr, line_col, line_alpha)
        cairo_set_line_width(cr, line_stroke)
        cairo_move_to(cr, line_x, tick_end_y - h)
        cairo_line_to(cr, line_x, tick_end_y)
        cairo_stroke(cr)
      end
    end

    if gget(group, "triangle_enabled") ~= false then
      local tri_w = px(tonumber(gget(group, "triangle_w")) or 10)
      local tri_h = px(tonumber(gget(group, "triangle_h")) or 12)
      local tri_oy = px(tonumber(gget(group, "triangle_offset_y")) or 0)
      local inset = px(tonumber(gget(group, "triangle_inset")) or 2)
      local tri_half = tri_h / 2
      local tick_top = tick_start_y + tri_half + tri_oy
      local tick_bot = tick_end_y - tri_half + tri_oy
      local dirs = group.dirs or {}
      local tri_offsets = group.triangle_offset_x or {}
      local base_tri = gget(group, "triangle_color") or { 0.40, 0.08, 0.12 }
      local tri_alpha = tonumber(gget(group, "triangle_alpha")) or 0.95
      local span_px = math.max(0, tick_bot - tick_top)

      local function tri_base_x(i)
        if i == 1 then return left_bar_x + bar_w - inset end
        if i == 5 then return right_bar_x + inset end
        return centers[i] or left_bar_x
      end

      for i = 1, 5 do
        local key = keys[i]
        local value = tonumber(values[i] or 0) or 0
        local min_v = (type(group.min_values) == "table" and tonumber(group.min_values[i])) or 0
        local max_v = (type(group.max_values) == "table" and tonumber(group.max_values[i])) or scale_max(key, 100) or 100
        local denom = max_v - min_v
        local pct = 0
        if denom > 0 then pct = clamp((value - min_v) / denom, 0, 1) end
        local cy = tick_bot - (span_px * pct)
        local bx = tri_base_x(i) + px(tonumber(tri_offsets[i]) or 0)
        local dir = tostring(dirs[i] or "right")
        set_rgba(cr, base_tri, tri_alpha)
        if dir == "left" then
          cairo_move_to(cr, bx - tri_w, cy)
          cairo_line_to(cr, bx, cy - (tri_h / 2))
          cairo_line_to(cr, bx, cy + (tri_h / 2))
        else
          cairo_move_to(cr, bx + tri_w, cy)
          cairo_line_to(cr, bx, cy - (tri_h / 2))
          cairo_line_to(cr, bx, cy + (tri_h / 2))
        end
        cairo_close_path(cr)
        cairo_fill(cr)
      end
    end

    local text_font = gget(group, "text_font") or label_font
    local text_color = gget(group, "text_color") or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(gget(group, "text_alpha")) or 1.0
    local text_y = bars_y + bar_h + text_gap
    local labels = group.labels or {}
    for i, cx in ipairs(centers) do
      draw_text_center_mid(cr, cx, text_y, tostring(labels[i] or ""), text_font, text_size, text_color, text_alpha)
    end

    if marker_enabled and marker_size > 0 then
      local mk = marker_size
      local cy = text_y + marker_oy
      for i, cx in ipairs(centers) do
        local use_airnow = (type(sources) == "table" and sources[i] == true)
        local col = use_airnow and marker_ok or marker_fb
        set_rgba(cr, col, marker_alpha)
        cairo_rectangle(cr, cx - (mk / 2) + marker_ox, cy - (mk / 2), mk, mk)
        cairo_fill(cr)
        if marker_outline then
          set_rgba(cr, marker_outline_col, marker_outline_alpha)
          cairo_set_line_width(cr, marker_outline_w)
          cairo_rectangle(cr, cx - (mk / 2) + marker_ox, cy - (mk / 2), mk, mk)
          cairo_stroke(cr)
        end
      end
    end
  end

  local anchor_gap = px(tonumber(meters.anchor_gap) or 20)
  local group_gap = px(tonumber(meters.group_gap) or 80)
  local group_dx = px(tonumber(meters.offset_x) or 0)
  local group_dy = px(tonumber(meters.offset_y) or 0)

  local g1 = meters.pair1 or {}
  local g2 = meters.pair2 or {}
  local g3 = meters.gas or {}
  local m1 = group_metrics(g1)
  local m2 = group_metrics(g2)
  local m3 = gas_metrics(g3)
  local max_h = math.max(m1.group_h, m2.group_h, m3.group_h)
  local start_x = left_x - anchor_gap - m1.group_w + group_dx
  local atmos_top_y = conn_y + ((conn_h - max_h) / 2) + group_dy

  draw_dual_group(g1, m1, start_x, atmos_top_y + ((max_h - m1.group_h) / 2), "pm25", "o3", data.pm25, data.o3, is_airnow_value("pm2_5"), is_airnow_value("o3"))
  draw_dual_group(g2, m2, start_x + m1.group_w + group_gap, atmos_top_y + ((max_h - m2.group_h) / 2), "pm1", "no2", data.pm1, data.no2, is_airnow_value("pm10"), is_airnow_value("no2"))
  draw_gas_array(
    g3,
    m3,
    start_x + m1.group_w + m2.group_w + (group_gap * 2),
    atmos_top_y + ((max_h - m3.group_h) / 2),
    { data.o3, data.no2, data.so2, data.co, data.nh3 },
    { "o3", "no2", "so2", "co", "nh3" },
    { is_airnow_value("o3"), is_airnow_value("no2"), is_airnow_value("so2"), is_airnow_value("co"), is_airnow_value("nh3") }
  )
end

return M
