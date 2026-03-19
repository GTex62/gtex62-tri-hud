local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local pf_reader = dofile(SUITE_DIR .. "/lua/lib/pfsense.lua")

local M = {}

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local pf = ctx.nexus_pfsense or {}
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_center_mid = ctx.draw_text_center_mid
  local draw_text_left = ctx.draw_text_left
  local draw_text_right = ctx.draw_text_right
  local cx = ctx.cx
  local cy = ctx.cy

  local live = (((t.network or {}).meters or {}).live or {})
  local fonts = t.fonts or {}
  local display = pf_reader.read_display(t, pf)
  local labels = pf.labels or { "WAN", "HOME", "IoT", "GUEST", "INFRA", "CAM" }
  local count = #labels
  if count < 1 then return end

  local function opt(name, fallback)
    local v = pf[name]
    if v == nil then v = live[name] end
    if v == nil then v = fallback end
    return v
  end

  local label_w = px(tonumber(opt("label_box_w", 97.4)) or 97.4)
  local label_h = px(tonumber(opt("label_box_h", 17.5)) or 17.5)
  local bar_w = px(tonumber(opt("bar_w", 40.2)) or 40.2)
  local bar_h = px(tonumber(opt("bar_h", 169.8)) or 169.8)
  local bar_gap = px(tonumber(opt("bar_gap", 18)) or 18)
  local bar_stroke = px(tonumber(opt("bar_stroke", 1)) or 1)
  local label_gap = px(tonumber(opt("label_gap", 4)) or 4)
  local text_gap = px(tonumber(opt("text_gap", 10)) or 10)
  local text_size = tonumber(opt("text_size", 13)) or 13
  local group_gap = px(tonumber(pf.group_gap) or 16)
  local values_enabled = pf.values_enabled == true
  local placeholder_value = tostring(pf.placeholder_value or "000")

  local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
  local group_h = label_h + label_gap + bar_h + text_gap + text_size
  local total_w = (group_w * count) + (group_gap * (count - 1))
  local start_x = cx - (total_w / 2) + px(tonumber(pf.offset_x) or 0)
  local start_y = cy + px(tonumber(pf.offset_y) or 0)

  local label_font = opt("label_font", "Orbitron Black")
  local label_size = tonumber(opt("label_size", 13)) or 13
  local label_color = opt("label_color", { 0, 0, 0 })
  local label_alpha = tonumber(opt("label_alpha", 1.0)) or 1.0
  local label_box_color = opt("label_box_color", { 0.75, 0.75, 0.75 })
  local label_box_alpha = tonumber(opt("label_box_alpha", 1.0)) or 1.0

  local bar_color = opt("bar_color", { 0.60, 0.60, 0.60 })
  local bar_alpha = tonumber(opt("bar_alpha", 1.0)) or 1.0
  local tick_w = px(tonumber(opt("tick_w", 1)) or 1)
  local tick_gap = px(tonumber(opt("tick_gap", 2)) or 2)
  local tick_len = px(tonumber(opt("tick_len", 6)) or 6)
  local tick_h = px(tonumber(opt("tick_h", 143.5)) or 143.5)
  local base_tick = opt("tick_color", bar_color)
  local tick_alpha = tonumber(opt("tick_alpha", bar_alpha)) or 1.0
  local ramp_enabled = (opt("tick_ramp_enabled", false) == true)
  local ramp_start = tonumber(opt("tick_ramp_start_pct", 0.50)) or 0.50
  local ramp_full = tonumber(opt("tick_ramp_full_pct", 0.95)) or 0.95
  local ramp_col = opt("tick_ramp_color",
    (((t.palette or {}).accent or {}).maroon) or { 0.40, 0.08, 0.12 })

  local tri_enabled = (opt("triangle_enabled", true) ~= false)
  local tri_w = px(tonumber(opt("triangle_w", 10)) or 10)
  local tri_h = px(tonumber(opt("triangle_h", 12)) or 12)
  local tri_oy = px(tonumber(opt("triangle_offset_y", 0)) or 0)
  local tri_inset = px(tonumber(opt("triangle_inset", -4)) or -4)
  local tri_color = opt("triangle_color", { 0.40, 0.08, 0.12 })
  local tri_alpha = tonumber(opt("triangle_alpha", 0.95)) or 0.95

  local text_font = opt("text_font", fonts.title or "Orbitron Black")
  local text_color = opt("text_color", { 0.60, 0.60, 0.60 })
  local text_alpha = tonumber(opt("text_alpha", 1.0)) or 1.0
  local dn_text = tostring((pf.dn_text or ((live.labels or {}).down)) or "DN")
  local up_text = tostring((pf.up_text or ((live.labels or {}).up)) or "UP")

  local value_font = opt("value_font", fonts.value_mono or "Nimbus Mono PS")
  local value_size = tonumber(opt("value_size", text_size)) or text_size
  local value_color = opt("value_color", text_color)
  local value_alpha = tonumber(opt("value_alpha", text_alpha)) or text_alpha
  local value_dx = px(tonumber(opt("value_offset_x", -42)) or -42)
  local value_dy = px(tonumber(opt("value_offset_y", 5)) or 5)

  local function blend_color(a, b, tval)
    tval = math.max(0, math.min(1, tval))
    return {
      (a[1] or 0) + ((b[1] or 0) - (a[1] or 0)) * tval,
      (a[2] or 0) + ((b[2] or 0) - (a[2] or 0)) * tval,
      (a[3] or 0) + ((b[3] or 0) - (a[3] or 0)) * tval,
    }
  end

  for i = 1, count do
    local x = start_x + ((i - 1) * (group_w + group_gap))
    local y = start_y
    local group_data = (display.groups or {})[i] or {}

    local label_x = x + (group_w - label_w) / 2
    local label_y = y
    set_rgba(cr, label_box_color, label_box_alpha)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2),
      tostring(group_data.label or labels[i] or ""), label_font, label_size, label_color, label_alpha)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap

    set_rgba(cr, bar_color, bar_alpha)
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

    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h
    local span = tick_end_y - tick_start_y
    if span <= 0 then span = 1 end

    local function color_for_y(yv)
      if not ramp_enabled then return base_tick end
      local pct = (tick_end_y - yv) / span
      if pct <= ramp_start then return base_tick end
      if pct >= ramp_full then return ramp_col end
      local tval = (pct - ramp_start) / (ramp_full - ramp_start)
      return blend_color(base_tick, ramp_col, tval)
    end

    local function draw_dash_column(cx_tick)
      local half = tick_len / 2
      local yv = tick_start_y
      cairo_set_line_width(cr, tick_w)
      while yv <= tick_end_y do
        set_rgba(cr, color_for_y(yv), tick_alpha)
        cairo_move_to(cr, cx_tick - half, yv)
        cairo_line_to(cr, cx_tick + half, yv)
        cairo_stroke(cr)
        yv = yv + tick_w + tick_gap
      end
    end

    local tick_cx = x + (group_w / 2)
    draw_dash_column(tick_cx)

    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local span_px = tick_bot - tick_top
    if span_px < 0 then span_px = 0 end
    local dn_pct = math.max(0, math.min(1, (tonumber(group_data.down_pct) or 0) / 100))
    local up_pct = math.max(0, math.min(1, (tonumber(group_data.up_pct) or 0) / 100))
    local dn_cy = tick_bot - (span_px * dn_pct)
    local up_cy = tick_bot - (span_px * up_pct)
    local lx = bars_x + bar_w - tri_inset
    local rx_edge = rx + tri_inset

    if tri_enabled then
      set_rgba(cr, tri_color, tri_alpha)

      cairo_move_to(cr, lx - tri_w, dn_cy)
      cairo_line_to(cr, lx, dn_cy - (tri_h / 2))
      cairo_line_to(cr, lx, dn_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, rx_edge + tri_w, up_cy)
      cairo_line_to(cr, rx_edge, up_cy - (tri_h / 2))
      cairo_line_to(cr, rx_edge, up_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    if values_enabled then
      local dn_text = tostring(group_data.down_text or placeholder_value)
      local up_text = tostring(group_data.up_text or placeholder_value)
      draw_text_left(cr, lx + value_dx, dn_cy + value_dy, dn_text,
        value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, up_cy + value_dy, up_text,
        value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, dn_text,
      text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y, up_text,
      text_font, text_size, text_color, text_alpha)
  end
end

return M
