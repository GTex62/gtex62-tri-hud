local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local biome_data = dofile(SUITE_DIR .. "/lua/lib/biome_data.lua")

local M = {}

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local biome = ctx.biome or {}
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_center_mid = ctx.draw_text_center_mid
  local draw_text_left = ctx.draw_text_left
  local draw_text_right = ctx.draw_text_right
  local right_x = ctx.right_x
  local conn_w = ctx.conn_w
  local conn_y = ctx.conn_y
  local conn_h = ctx.conn_h

  local meters = biome.meters or {}
  if meters.enabled == false then return end

  local solar = meters.solar or {}
  local pair1 = meters.pair1 or {}
  local pair2 = meters.pair2 or {}
  local values = biome_data.read_values(biome, meters)
  local solar_values = values.solar
  local pair1_values = values.pair1
  local pair2_values = values.pair2

  local global_dx = px(tonumber(meters.offset_x) or 0)
  local global_dy = px(tonumber(meters.offset_y) or 0)

  local function solar_metrics(group)
    local label_w = px(tonumber(group.label_box_w) or 188.8)
    local label_h = px(tonumber(group.label_box_h) or 17.5)
    local bar_w = px(tonumber(group.bar_w) or 40.2)
    local bar_h = px(tonumber(group.bar_h) or 169.8)
    local bar_stroke = px(tonumber(group.bar_stroke) or 1)
    local label_gap = px(tonumber(group.label_gap) or 10)
    local text_gap = px(tonumber(group.text_gap) or 10)
    local text_size = tonumber(group.text_size) or 14
    local group_w = label_w
    local group_h = label_h + label_gap + bar_h + text_gap + text_size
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

  local function draw_solar(group, m, x, y, group_values)
    local label_x = x
    local label_y = y

    set_rgba(cr, group.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(group.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, m.label_w, m.label_h)
    cairo_fill(cr)

    local label_font = group.label_font or "Orbitron Black"
    local label_size = tonumber(group.label_size) or 14
    local label_color = group.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(group.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (m.label_w / 2), label_y + (m.label_h / 2), tostring(group.label_text or "SOLAR"), label_font, label_size, label_color, label_alpha)

    local bars_y = label_y + m.label_h + m.label_gap
    local left_bar_x = x
    local right_bar_x = x + m.group_w - m.bar_w

    set_rgba(cr, group.bar_color or { 0.60, 0.60, 0.60 }, tonumber(group.bar_alpha) or 1.0)
    cairo_set_line_width(cr, m.bar_stroke)

    cairo_move_to(cr, left_bar_x, bars_y)
    cairo_line_to(cr, left_bar_x + m.bar_w, bars_y)
    cairo_line_to(cr, left_bar_x + m.bar_w, bars_y + m.bar_h)
    cairo_line_to(cr, left_bar_x, bars_y + m.bar_h)
    cairo_stroke(cr)

    cairo_move_to(cr, right_bar_x + m.bar_w, bars_y)
    cairo_line_to(cr, right_bar_x, bars_y)
    cairo_line_to(cr, right_bar_x, bars_y + m.bar_h)
    cairo_line_to(cr, right_bar_x + m.bar_w, bars_y + m.bar_h)
    cairo_stroke(cr)

    local inner_w = px(tonumber(group.inner_group_w) or 94.1)
    local inner_x = x + (m.group_w - inner_w) / 2
    local line_alpha = tonumber(group.line_alpha) or (tonumber(group.bar_alpha) or 1.0)
    if inner_w > 0 then
      set_rgba(cr, group.bar_color or { 0.60, 0.60, 0.60 }, line_alpha)
      cairo_set_line_width(cr, m.bar_stroke)
      cairo_move_to(cr, inner_x, bars_y)
      cairo_line_to(cr, inner_x + inner_w, bars_y)
      cairo_move_to(cr, inner_x, bars_y + m.bar_h)
      cairo_line_to(cr, inner_x + inner_w, bars_y + m.bar_h)
      cairo_stroke(cr)
    end

    local tick_w = px(tonumber(group.tick_w) or 1)
    local tick_gap = px(tonumber(group.tick_gap) or 2)
    local tick_len = px(tonumber(group.tick_len) or 6)
    local tick_h = px(tonumber(group.tick_h) or 143.5)
    local tick_start_y = bars_y + ((m.bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = group.tick_color or group.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(group.tick_alpha) or tonumber(group.bar_alpha) or 1.0
    local ramp_enabled = (group.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(group.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(group.tick_ramp_full_pct) or 0.95
    local ramp_col = group.tick_ramp_color or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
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
      left_bar_x + (m.bar_w / 2),
      inner_x + (inner_step * 0.5),
      inner_x + (inner_step * 1.5),
      inner_x + (inner_step * 2.5),
      right_bar_x + (m.bar_w / 2),
    }
    for _, cx in ipairs(centers) do
      draw_dash_column(cx)
    end

    if group.triangle_enabled ~= false then
      local tri_w = px(tonumber(group.triangle_w) or 10)
      local tri_h = px(tonumber(group.triangle_h) or 12)
      local tri_oy = px(tonumber(group.triangle_offset_y) or 0)
      local inset = px(tonumber(group.triangle_inset) or 2)
      local tri_half = tri_h / 2
      local tick_top = tick_start_y + tri_half + tri_oy
      local tick_bot = tick_end_y - tri_half + tri_oy
      local min_pct = tonumber(group.min_pct) or 0
      local max_pct = tonumber(group.max_pct) or 100
      local dirs = group.dirs or {}
      local tri_offsets = group.triangle_offset_x or {}

      local function tri_base_x(i)
        if i == 1 then return left_bar_x + m.bar_w - inset end
        if i == 5 then return right_bar_x + inset end
        return centers[i] or left_bar_x
      end

      local span_px = math.max(0, tick_bot - tick_top)
      set_rgba(cr, group.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(group.triangle_alpha) or 0.95)
      for i = 1, 5 do
        local value = tonumber(group_values[i]) or 0
        local pct = 0
        if max_pct > min_pct then
          pct = clamp((value - min_pct) / (max_pct - min_pct), 0, 1)
        end
        local cy = tick_bot - (span_px * pct)
        local bx = tri_base_x(i) + px(tonumber(tri_offsets[i]) or 0)
        local dir = tostring(dirs[i] or "right")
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

    local text_font = group.text_font or label_font
    local text_color = group.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(group.text_alpha) or 1.0
    local text_y = bars_y + m.bar_h + m.text_gap
    local labels = group.labels or {}
    for i, cx in ipairs(centers) do
      draw_text_center_mid(cr, cx, text_y, tostring(labels[i] or ""), text_font, m.text_size, text_color, text_alpha)
    end
  end

  local function pair_metrics(group)
    local label_w = px(tonumber(group.label_box_w) or 97.4)
    local label_h = px(tonumber(group.label_box_h) or 17.5)
    local bar_w = px(tonumber(group.bar_w) or 40.2)
    local bar_h = px(tonumber(group.bar_h) or 169.8)
    local bar_gap = px(tonumber(group.bar_gap) or 10)
    local bar_stroke = px(tonumber(group.bar_stroke) or 1)
    local label_gap = px(tonumber(group.label_gap) or 10)
    local text_gap = px(tonumber(group.text_gap) or 10)
    local text_size = tonumber(group.text_size) or 14
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + bar_h + text_gap + text_size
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

  local function draw_pair(group, m, x, y, group_values)
    local label_x = x + (m.group_w - m.label_w) / 2
    local label_y = y

    set_rgba(cr, group.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(group.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, m.label_w, m.label_h)
    cairo_fill(cr)

    local label_font = group.label_font or "Orbitron Black"
    local label_size = tonumber(group.label_size) or 14
    local label_color = group.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(group.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (m.label_w / 2), label_y + (m.label_h / 2), tostring(group.label_text or "PAIR"), label_font, label_size, label_color, label_alpha)

    local bars_x = x + (m.group_w - ((m.bar_w * 2) + m.bar_gap)) / 2
    local bars_y = label_y + m.label_h + m.label_gap

    set_rgba(cr, group.bar_color or { 0.60, 0.60, 0.60 }, tonumber(group.bar_alpha) or 1.0)
    cairo_set_line_width(cr, m.bar_stroke)

    cairo_move_to(cr, bars_x, bars_y)
    cairo_line_to(cr, bars_x + m.bar_w, bars_y)
    cairo_line_to(cr, bars_x + m.bar_w, bars_y + m.bar_h)
    cairo_line_to(cr, bars_x, bars_y + m.bar_h)
    cairo_stroke(cr)

    local rx = bars_x + m.bar_w + m.bar_gap
    cairo_move_to(cr, rx + m.bar_w, bars_y)
    cairo_line_to(cr, rx, bars_y)
    cairo_line_to(cr, rx, bars_y + m.bar_h)
    cairo_line_to(cr, rx + m.bar_w, bars_y + m.bar_h)
    cairo_stroke(cr)

    local tick_w = px(tonumber(group.tick_w) or 1)
    local tick_gap = px(tonumber(group.tick_gap) or 2)
    local tick_len = px(tonumber(group.tick_len) or 6)
    local tick_h = px(tonumber(group.tick_h) or 143.5)
    local tick_start_y = bars_y + ((m.bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = group.tick_color or group.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(group.tick_alpha) or tonumber(group.bar_alpha) or 1.0
    local ramp_enabled = (group.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(group.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(group.tick_ramp_full_pct) or 0.95
    local ramp_col = group.tick_ramp_color or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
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

    local tick_cx = x + (m.group_w / 2)
    if group.tick_rect_enabled ~= false then
      local rect_w = px(tonumber(group.tick_rect_w) or 14)
      local rect_h = px(tonumber(group.tick_rect_h) or (tonumber(group.tick_h) or 143.5))
      local rect_ox = px(tonumber(group.tick_rect_offset_x) or 0)
      local rect_oy = px(tonumber(group.tick_rect_offset_y) or 0)
      local rect_stroke = px(tonumber(group.tick_rect_stroke) or 1)
      local rect_col = group.tick_rect_color or (t.semantic and t.semantic.good) or { 0.00, 0.39, 0.00 }
      local rect_alpha = tonumber(group.tick_rect_alpha) or tick_alpha
      local rect_x = tick_cx - (rect_w / 2) + rect_ox
      local rect_y = tick_start_y + ((tick_h - rect_h) / 2) + rect_oy
      set_rgba(cr, rect_col, rect_alpha)
      cairo_set_line_width(cr, rect_stroke)
      cairo_move_to(cr, rect_x, rect_y)
      cairo_line_to(cr, rect_x, rect_y + rect_h)
      cairo_move_to(cr, rect_x + rect_w, rect_y)
      cairo_line_to(cr, rect_x + rect_w, rect_y + rect_h)
      cairo_stroke(cr)
    end
    draw_dash_column(tick_cx)

    local tri_w = px(tonumber(group.triangle_w) or 10)
    local tri_h = px(tonumber(group.triangle_h) or 12)
    local tri_oy = px(tonumber(group.triangle_offset_y) or 0)
    local inset = px(tonumber(group.triangle_inset) or 2)
    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local left_cy = center_cy
    local right_cy = center_cy

    local min_pct = tonumber(group.min_pct) or 0
    local max_pct = tonumber(group.max_pct) or 100
    local left_val = tonumber(group_values[1]) or 0
    local right_val = tonumber(group_values[2]) or 0

    if max_pct > min_pct then
      local span_px = math.max(0, tick_bot - tick_top)
      left_cy = tick_bot - (span_px * clamp((left_val - min_pct) / (max_pct - min_pct), 0, 1))
      right_cy = tick_bot - (span_px * clamp((right_val - min_pct) / (max_pct - min_pct), 0, 1))
    end

    local lx = bars_x + m.bar_w - inset
    local rx_edge = rx + inset

    if group.triangle_enabled ~= false then
      set_rgba(cr, group.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(group.triangle_alpha) or 0.95)
      cairo_move_to(cr, lx - tri_w, left_cy)
      cairo_line_to(cr, lx, left_cy - (tri_h / 2))
      cairo_line_to(cr, lx, left_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, rx_edge + tri_w, right_cy)
      cairo_line_to(cr, rx_edge, right_cy - (tri_h / 2))
      cairo_line_to(cr, rx_edge, right_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    local text_font = group.text_font or label_font
    local text_color = group.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(group.text_alpha) or 1.0

    do
      local value_font = group.value_font or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(group.value_size) or m.text_size
      local value_color = group.value_color or text_color
      local value_alpha = tonumber(group.value_alpha) or text_alpha
      local value_dx = px(tonumber(group.value_offset_x) or 0)
      local value_dy = px(tonumber(group.value_offset_y) or 0)
      local fmt = group.value_format or "%03.0f"

      draw_text_left(cr, lx + value_dx, left_cy + value_dy, string.format(fmt, left_val), value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, right_cy + value_dy, string.format(fmt, right_val), value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + m.bar_h + m.text_gap
    local labels = group.labels or {}
    local left_label = labels.left or labels.down or labels[1] or "L"
    local right_label = labels.right or labels.up or labels[2] or "R"
    draw_text_center_mid(cr, bars_x + (m.bar_w / 2), text_y, tostring(left_label), text_font, m.text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + m.bar_w + m.bar_gap + (m.bar_w / 2), text_y, tostring(right_label), text_font, m.text_size, text_color, text_alpha)
  end

  local solar_group = nil
  if solar.enabled ~= false then
    local m_solar = solar_metrics(solar)
    local anchor_gap = px(tonumber(solar.anchor_gap) or 20)
    local x = right_x + conn_w + anchor_gap + global_dx + px(tonumber(solar.offset_x) or 0)
    local y = conn_y + ((conn_h - m_solar.group_h) / 2) + global_dy + px(tonumber(solar.offset_y) or 0)
    solar_group = { x = x, y = y, w = m_solar.group_w, h = m_solar.group_h }
    draw_solar(solar, m_solar, x, y, solar_values)
  end

  local pair1_group = nil
  if pair1.enabled ~= false then
    local m_pair1 = pair_metrics(pair1)
    local x
    local y
    local gap_from_solar = px(tonumber(pair1.gap_from_solar) or 80)
    if solar_group then
      x = solar_group.x + solar_group.w + gap_from_solar + px(tonumber(pair1.offset_x) or 0)
      y = solar_group.y + px(tonumber(pair1.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(pair1.anchor_gap) or 20)
      x = right_x + conn_w + anchor_gap + global_dx + px(tonumber(pair1.offset_x) or 0)
      y = conn_y + ((conn_h - m_pair1.group_h) / 2) + global_dy + px(tonumber(pair1.offset_y) or 0)
    end
    pair1_group = { x = x, y = y, w = m_pair1.group_w, h = m_pair1.group_h }
    draw_pair(pair1, m_pair1, x, y, pair1_values)
  end

  if pair2.enabled ~= false then
    local m_pair2 = pair_metrics(pair2)
    local x
    local y
    local gap_from_pair1 = px(tonumber(pair2.gap_from_pair1) or 80)
    if pair1_group then
      x = pair1_group.x + pair1_group.w + gap_from_pair1 + px(tonumber(pair2.offset_x) or 0)
      y = pair1_group.y + px(tonumber(pair2.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(pair2.anchor_gap) or 20)
      x = right_x + conn_w + anchor_gap + global_dx + px(tonumber(pair2.offset_x) or 0)
      y = conn_y + ((conn_h - m_pair2.group_h) / 2) + global_dy + px(tonumber(pair2.offset_y) or 0)
    end
    draw_pair(pair2, m_pair2, x, y, pair2_values)
  end
end

return M
