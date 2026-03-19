local M = {}

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_center_mid = ctx.draw_text_center_mid
  local draw_text_left = ctx.draw_text_left
  local draw_text_right = ctx.draw_text_right
  local left_x = ctx.left_x
  local conn_y = ctx.conn_y
  local conn_h = ctx.conn_h
  local clamp = ctx.clamp
  local trim = ctx.trim
  local to_num = ctx.to_num
  local cparse = ctx.cparse

  local net = t.network or {}
  local meters = net.meters or {}
  local live = meters.live or {}
  local ping = meters.ping or {}
  local vlan = meters.vlan or {}
  local live_group = nil
  local ping_group = nil

  if meters.enabled ~= false and live.enabled ~= false then
    local label_w = px(tonumber(live.label_box_w) or 97.4)
    local label_h = px(tonumber(live.label_box_h) or 17.5)
    local bar_w = px(tonumber(live.bar_w) or 40.2)
    local bar_h = px(tonumber(live.bar_h) or 169.8)
    local bar_gap = px(tonumber(live.bar_gap) or 10)
    local bar_stroke = px(tonumber(live.bar_stroke) or 2)
    local label_gap = px(tonumber(live.label_gap) or 10)
    local text_gap = px(tonumber(live.text_gap) or 10)

    local text_size = tonumber(live.text_size) or 14
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local anchor_gap = px(tonumber(live.anchor_gap) or 20)
    local x = left_x - anchor_gap - group_w + px(tonumber(live.offset_x) or 0)
    local y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(live.offset_y) or 0)
    live_group = { x = x, y = y, w = group_w, h = group_h }

    local label_x = x + (group_w - label_w) / 2
    local label_y = y

    set_rgba(cr, live.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(live.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = live.label_font or "Orbitron Black"
    local label_size = tonumber(live.label_size) or 14
    local label_color = live.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(live.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2),
      tostring(live.label_text or "LIVE"), label_font, label_size, label_color, label_alpha)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap

    set_rgba(cr, live.bar_color or { 0.60, 0.60, 0.60 }, tonumber(live.bar_alpha) or 1.0)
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

    local tick_w = px(tonumber(live.tick_w) or 1)
    local tick_gap = px(tonumber(live.tick_gap) or 2)
    local tick_len = px(tonumber(live.tick_len) or 6)
    local tick_h = px(tonumber(live.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = live.tick_color or live.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(live.tick_alpha) or tonumber(live.bar_alpha) or 1.0
    local ramp_enabled = (live.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(live.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(live.tick_ramp_full_pct) or 0.95
    local ramp_col = live.tick_ramp_color
      or (t.semantic and t.semantic.ramp)
      or { 0.40, 0.08, 0.12 }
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
    if live.tick_rect_enabled ~= false then
      local rect_w = px(tonumber(live.tick_rect_w) or 14)
      local rect_h = px(tonumber(live.tick_rect_h) or (tonumber(live.tick_h) or 143.5))
      local rect_ox = px(tonumber(live.tick_rect_offset_x) or 0)
      local rect_oy = px(tonumber(live.tick_rect_offset_y) or 0)
      local rect_stroke = px(tonumber(live.tick_rect_stroke) or 1)
      local rect_col = live.tick_rect_color
        or (t.semantic and t.semantic.good)
        or { 0.00, 0.39, 0.00 }
      local rect_alpha = tonumber(live.tick_rect_alpha) or tick_alpha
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

    local tri_w = px(tonumber(live.triangle_w) or 10)
    local tri_h = px(tonumber(live.triangle_h) or 12)
    local tri_oy = px(tonumber(live.triangle_offset_y) or 0)
    local inset = px(tonumber(live.triangle_inset) or 2)

    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local down_cy = center_cy
    local up_cy = center_cy
    local down_kib = 0
    local up_kib = 0

    local down_min = tonumber(live.down_min_kib) or 0
    local down_max = tonumber(live.down_max_kib) or 50
    local up_min = tonumber(live.up_min_kib) or 0
    local up_max = tonumber(live.up_max_kib) or 50
    local iface = tostring(net.iface or "eno1")
    if iface ~= "" then
      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end
      if down_max > down_min then
        down_kib = to_num(trim(cparse("${downspeedf " .. iface .. "}")))
        local pct = clamp((down_kib - down_min) / (down_max - down_min), 0, 1)
        down_cy = tick_bot - (span_px * pct)
      end
      if up_max > up_min then
        up_kib = to_num(trim(cparse("${upspeedf " .. iface .. "}")))
        local pct = clamp((up_kib - up_min) / (up_max - up_min), 0, 1)
        up_cy = tick_bot - (span_px * pct)
      end
    end

    local lx = bars_x + bar_w - inset
    local rx_edge = rx + inset

    if live.triangle_enabled ~= false then
      set_rgba(cr, live.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(live.triangle_alpha) or 0.95)

      cairo_move_to(cr, lx - tri_w, down_cy)
      cairo_line_to(cr, lx, down_cy - (tri_h / 2))
      cairo_line_to(cr, lx, down_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, rx_edge + tri_w, up_cy)
      cairo_line_to(cr, rx_edge, up_cy - (tri_h / 2))
      cairo_line_to(cr, rx_edge, up_cy + (tri_h / 2))
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    local text_font = live.text_font or label_font
    local text_color = live.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(live.text_alpha) or 1.0

    do
      local value_font = live.value_font or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(live.value_size) or text_size
      local value_color = live.value_color or text_color
      local value_alpha = tonumber(live.value_alpha) or text_alpha
      local value_dx = px(tonumber(live.value_offset_x) or 6)
      local value_dy = px(tonumber(live.value_offset_y) or 0)
      local fmt = live.value_format or "%.0f"
      local fmt_large = live.value_format_large or "%.1f"
      local thresh = tonumber(live.value_large_threshold) or 1000
      local div = tonumber(live.value_large_div) or 1024
      if div == 0 then div = 1024 end
      local function format_value(v)
        if v >= thresh then
          return string.format(fmt_large, v / div)
        end
        return string.format(fmt, v)
      end
      draw_text_left(cr, lx + value_dx, down_cy + value_dy, format_value(down_kib),
        value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, up_cy + value_dy, format_value(up_kib),
        value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    local labels = live.labels or {}
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, tostring(labels.down or "DN"),
      text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y,
      tostring(labels.up or "UP"), text_font, text_size, text_color, text_alpha)
  end

  if meters.enabled ~= false and ping.enabled ~= false then
    local label_w = px(tonumber(ping.label_box_w) or 97.4)
    local label_h = px(tonumber(ping.label_box_h) or 17.5)
    local bar_w = px(tonumber(ping.bar_w) or 40.2)
    local bar_h = px(tonumber(ping.bar_h) or 169.8)
    local bar_gap = px(tonumber(ping.bar_gap) or 10)
    local bar_stroke = px(tonumber(ping.bar_stroke) or 2)
    local label_gap = px(tonumber(ping.label_gap) or 10)
    local text_gap = px(tonumber(ping.text_gap) or 10)

    local text_size = tonumber(ping.text_size) or 14
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local x = nil
    local y = nil
    local gap_from_live = px(tonumber(ping.gap_from_live) or 80)
    if live_group then
      x = live_group.x + live_group.w + gap_from_live + px(tonumber(ping.offset_x) or 0)
      y = live_group.y + px(tonumber(ping.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(ping.anchor_gap) or 20)
      x = left_x - anchor_gap - group_w + px(tonumber(ping.offset_x) or 0)
      y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(ping.offset_y) or 0)
    end
    ping_group = { x = x, y = y, w = group_w, h = group_h }

    local label_x = x + (group_w - label_w) / 2
    local label_y = y

    set_rgba(cr, ping.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(ping.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = ping.label_font or "Orbitron Black"
    local label_size = tonumber(ping.label_size) or 14
    local label_color = ping.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(ping.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2),
      tostring(ping.label_text or "PING"), label_font, label_size, label_color, label_alpha)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap

    set_rgba(cr, ping.bar_color or { 0.60, 0.60, 0.60 }, tonumber(ping.bar_alpha) or 1.0)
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

    local tick_w = px(tonumber(ping.tick_w) or 1)
    local tick_gap = px(tonumber(ping.tick_gap) or 2)
    local tick_len = px(tonumber(ping.tick_len) or 6)
    local tick_h = px(tonumber(ping.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = ping.tick_color or ping.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(ping.tick_alpha) or tonumber(ping.bar_alpha) or 1.0
    local ramp_enabled = (ping.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(ping.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(ping.tick_ramp_full_pct) or 0.95
    local ramp_col = ping.tick_ramp_color
      or (t.semantic and t.semantic.ramp)
      or { 0.40, 0.08, 0.12 }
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
    if ping.tick_rect_enabled ~= false then
      local rect_w = px(tonumber(ping.tick_rect_w) or 14)
      local rect_h = px(tonumber(ping.tick_rect_h) or (tonumber(ping.tick_h) or 143.5))
      local rect_ox = px(tonumber(ping.tick_rect_offset_x) or 0)
      local rect_oy = px(tonumber(ping.tick_rect_offset_y) or 0)
      local rect_stroke = px(tonumber(ping.tick_rect_stroke) or 1)
      local rect_col = ping.tick_rect_color
        or (t.semantic and t.semantic.good)
        or { 0.00, 0.39, 0.00 }
      local rect_alpha = tonumber(ping.tick_rect_alpha) or tick_alpha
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

    local tri_w = px(tonumber(ping.triangle_w) or 10)
    local tri_h = px(tonumber(ping.triangle_h) or 12)
    local tri_oy = px(tonumber(ping.triangle_offset_y) or 0)
    local inset = px(tonumber(ping.triangle_inset) or 2)

    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local left_cy = center_cy
    local right_cy = center_cy
    local left_ms = 0
    local right_ms = 0

    local ping_min = tonumber(ping.ping_min_ms) or 0
    local ping_max = tonumber(ping.ping_max_ms) or 200
    local ping_interval = tonumber(ping.ping_interval) or 10
    local host_left = tostring(ping.ping_left_host or "8.8.8.8")
    local host_right = tostring(ping.ping_right_host or "1.1.1.1")

    local function ping_ms(host)
      if host == "" then return 0 end
      local cmd = "${execi " .. ping_interval ..
        " sh -c 'h=" .. host ..
        "; t=$(ping -n -c1 -W1 $h 2>/dev/null | grep -o \"time=[0-9.]*\" | head -n1 | cut -d= -f2);" ..
        " [ -n \"$t\" ] && echo \"$t\" || echo \"0\"'}"
      return to_num(trim(cparse(cmd)))
    end

    if ping_max > ping_min then
      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end
      left_ms = ping_ms(host_left)
      right_ms = ping_ms(host_right)
      local pct_left = clamp((left_ms - ping_min) / (ping_max - ping_min), 0, 1)
      local pct_right = clamp((right_ms - ping_min) / (ping_max - ping_min), 0, 1)
      left_cy = tick_bot - (span_px * pct_left)
      right_cy = tick_bot - (span_px * pct_right)
    end

    local lx = bars_x + bar_w - inset
    local rx_edge = rx + inset

    if ping.triangle_enabled ~= false then
      set_rgba(cr, ping.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(ping.triangle_alpha) or 0.95)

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

    local text_font = ping.text_font or label_font
    local text_color = ping.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(ping.text_alpha) or 1.0

    do
      local value_font = ping.value_font or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(ping.value_size) or text_size
      local value_color = ping.value_color or text_color
      local value_alpha = tonumber(ping.value_alpha) or text_alpha
      local value_dx = px(tonumber(ping.value_offset_x) or 0)
      local value_dy = px(tonumber(ping.value_offset_y) or 0)
      local fmt = ping.value_format or "%02.0f"

      draw_text_left(cr, lx + value_dx, left_cy + value_dy, string.format(fmt, left_ms),
        value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, right_cy + value_dy, string.format(fmt, right_ms),
        value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    local labels = ping.labels or {}
    local left_label = labels.left or labels.down or "8.8"
    local right_label = labels.right or labels.up or "1.1"
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, tostring(left_label),
      text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y,
      tostring(right_label), text_font, text_size, text_color, text_alpha)
  end

  if meters.enabled ~= false and vlan.enabled ~= false then
    local label_w = px(tonumber(vlan.label_box_w) or 188.8)
    local label_h = px(tonumber(vlan.label_box_h) or 17.5)
    local bar_w = px(tonumber(vlan.bar_w) or 40.2)
    local bar_h = px(tonumber(vlan.bar_h) or 169.8)
    local bar_stroke = px(tonumber(vlan.bar_stroke) or 1)
    local label_gap = px(tonumber(vlan.label_gap) or 10)
    local text_gap = px(tonumber(vlan.text_gap) or 10)

    local text_size = tonumber(vlan.text_size) or 14
    local group_w = label_w
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local x = nil
    local y = nil
    local gap_from_ping = px(tonumber(vlan.gap_from_ping) or 80)
    if ping_group then
      x = ping_group.x + ping_group.w + gap_from_ping + px(tonumber(vlan.offset_x) or 0)
      y = ping_group.y + px(tonumber(vlan.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(vlan.anchor_gap) or 20)
      x = left_x - anchor_gap - group_w + px(tonumber(vlan.offset_x) or 0)
      y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(vlan.offset_y) or 0)
    end

    local label_x = x
    local label_y = y

    set_rgba(cr, vlan.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(vlan.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = vlan.label_font or "Orbitron Black"
    local label_size = tonumber(vlan.label_size) or 14
    local label_color = vlan.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(vlan.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2),
      tostring(vlan.label_text or "VLAN"), label_font, label_size, label_color, label_alpha)

    local bars_y = label_y + label_h + label_gap
    local left_bar_x = x
    local right_bar_x = x + group_w - bar_w

    set_rgba(cr, vlan.bar_color or { 0.60, 0.60, 0.60 }, tonumber(vlan.bar_alpha) or 1.0)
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

    local inner_w = px(tonumber(vlan.inner_group_w) or 94.1)
    local inner_x = x + (group_w - inner_w) / 2
    local line_alpha = tonumber(vlan.line_alpha) or (tonumber(vlan.bar_alpha) or 1.0)
    if inner_w > 0 then
      set_rgba(cr, vlan.bar_color or { 0.60, 0.60, 0.60 }, line_alpha)
      cairo_set_line_width(cr, bar_stroke)
      cairo_move_to(cr, inner_x, bars_y)
      cairo_line_to(cr, inner_x + inner_w, bars_y)
      cairo_move_to(cr, inner_x, bars_y + bar_h)
      cairo_line_to(cr, inner_x + inner_w, bars_y + bar_h)
      cairo_stroke(cr)
    end

    local tick_w = px(tonumber(vlan.tick_w) or 1)
    local tick_gap = px(tonumber(vlan.tick_gap) or 2)
    local tick_len = px(tonumber(vlan.tick_len) or 6)
    local tick_h = px(tonumber(vlan.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = vlan.tick_color or vlan.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(vlan.tick_alpha) or tonumber(vlan.bar_alpha) or 1.0
    local ramp_enabled = (vlan.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(vlan.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(vlan.tick_ramp_full_pct) or 0.95
    local ramp_col = vlan.tick_ramp_color
      or (t.semantic and t.semantic.ramp)
      or { 0.40, 0.08, 0.12 }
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
    local c1 = left_bar_x + (bar_w / 2)
    local c2 = inner_x + (inner_step * 0.5)
    local c3 = inner_x + (inner_step * 1.5)
    local c4 = inner_x + (inner_step * 2.5)
    local c5 = right_bar_x + (bar_w / 2)
    local centers = { c1, c2, c3, c4, c5 }
    for _, cx in ipairs(centers) do
      draw_dash_column(cx)
    end

    if vlan.triangle_enabled ~= false then
      local tri_w = px(tonumber(vlan.triangle_w) or 10)
      local tri_h = px(tonumber(vlan.triangle_h) or 12)
      local tri_oy = px(tonumber(vlan.triangle_offset_y) or 0)
      local inset = px(tonumber(vlan.triangle_inset) or 2)

      local tri_half = tri_h / 2
      local tick_top = tick_start_y + tri_half + tri_oy
      local tick_bot = tick_end_y - tri_half + tri_oy

      local ping_min = tonumber(vlan.ping_min_ms) or 0
      local ping_max = tonumber(vlan.ping_max_ms) or 200
      local ping_interval = tonumber(vlan.ping_interval) or 10
      local hosts = vlan.hosts or {}
      local dirs = vlan.dirs or {}
      local tri_offsets = vlan.triangle_offset_x or {}

      local function ping_ms(host)
        if host == "" then return 0 end
        local cmd = "${execi " .. ping_interval ..
          " sh -c 'h=" .. host ..
          "; t=$(ping -n -c1 -W1 $h 2>/dev/null | grep -o \"time=[0-9.]*\" | head -n1 | cut -d= -f2);" ..
          " [ -n \"$t\" ] && echo \"$t\" || echo \"0\"'}"
        return to_num(trim(cparse(cmd)))
      end

      local function tri_base_x(i)
        if i == 1 then
          return left_bar_x + bar_w - inset
        elseif i == 5 then
          return right_bar_x + inset
        end
        return centers[i] or left_bar_x
      end

      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end

      set_rgba(cr, vlan.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(vlan.triangle_alpha) or 0.95)
      for i = 1, 5 do
        local host = tostring(hosts[i] or "")
        local dir = tostring(dirs[i] or "right")
        local value = ping_ms(host)
        local pct = 0
        if ping_max > ping_min then
          pct = clamp((value - ping_min) / (ping_max - ping_min), 0, 1)
        end
        local cy = tick_bot - (span_px * pct)
        local bx = tri_base_x(i) + px(tonumber(tri_offsets[i]) or 0)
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

    local text_font = vlan.text_font or label_font
    local text_color = vlan.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(vlan.text_alpha) or 1.0
    local text_y = bars_y + bar_h + text_gap
    local labels = vlan.labels or {}
    for i, cx in ipairs(centers) do
      draw_text_center_mid(cr, cx, text_y, tostring(labels[i] or ""), text_font, text_size, text_color, text_alpha)
    end
  end
end

return M
