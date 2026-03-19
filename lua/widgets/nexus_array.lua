local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local nexus_csv = dofile(SUITE_DIR .. "/lua/lib/nexus_csv.lua")

local M = {}
local nexus_text_state = { cycle_idx = nil, last_id = nil, row = nil }

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local na = ctx.nexus or {}
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_left = ctx.draw_text_left
  local draw_ellipse_arc = ctx.draw_ellipse_arc
  local cx = ctx.cx
  local cy = ctx.cy

  local w_n = px(tonumber(na.width) or 800)
  local h_n = px(tonumber(na.height) or (w_n / 2))
  local rx = w_n / 2
  local ry = h_n / 2
  local base_x = cx + px(tonumber(na.offset_x) or 0)
  local base_y = cy + px(tonumber(na.offset_y) or 0)

  local stroke_w = px(tonumber(na.stroke_width) or 2)
  local color = na.color or { 1, 1, 1 }
  local alpha = tonumber(na.alpha) or 1.0
  local lat_lines = tonumber(na.lat_lines) or 6
  local lon_lines = tonumber(na.lon_lines) or 8
  local lon_scale_x = tonumber(na.lon_scale_x) or 1.0
  local lon_scale_y = tonumber(na.lon_scale_y) or 1.0
  local persp = tonumber(na.perspective) or 2.6
  local samples = tonumber(na.samples) or 120
  local rot = na.rotation or {}
  local rot_enabled = rot.enabled == true
  local rot_period = tonumber(rot.period_seconds) or 0
  local rot_offset_s = tonumber(rot.offset_seconds) or 0
  local rot_mode = rot.mode or "rotate"
  local rot_phase = 0
  if rot_enabled and rot_period > 0 then
    local rot_time = os.time() + rot_offset_s
    rot_phase = (rot_time % rot_period) / rot_period
  end
  local rot_offset = rot_phase * 2 * math.pi
  local drift_angle = 0
  if rot_enabled and rot_mode == "drift" then
    local step_px = tonumber(rot.step_px) or 0
    local use_updates = rot.use_updates ~= false
    local tick = use_updates and tonumber(conky_parse("${updates}")) or os.time()
    local denom = rx * (lon_scale_x ~= 0 and lon_scale_x or 1)
    if denom > 0 then
      local step_angle = step_px / denom
      drift_angle = (tick or 0) * step_angle
      local cycle_px = tonumber(rot.cycle_px) or 0
      local cycle_angle = cycle_px > 0 and (cycle_px / denom) or (2 * math.pi)
      if cycle_angle > 0 then
        drift_angle = drift_angle % cycle_angle
      end
    end
  end
  local lon_offset = rot_offset + drift_angle
  local R = rx
  local scale_y = ry / rx
  local f = persp * R
  local clip_y = na.clip_y
  if clip_y ~= nil then
    clip_y = base_y + px(tonumber(clip_y) or 0)
  end

  set_rgba(cr, color, alpha)
  cairo_set_line_width(cr, stroke_w)

  if na.draw_outline ~= false then
    if clip_y then
      local steps = math.max(samples, 120)
      local started = false
      for i = 0, steps do
        local tv = (i / steps) * 2 * math.pi
        local sx = base_x + rx * math.cos(tv)
        local sy = base_y + ry * math.sin(tv)
        if sy <= clip_y then
          if not started then
            cairo_move_to(cr, sx, sy)
            started = true
          else
            cairo_line_to(cr, sx, sy)
          end
        elseif started then
          cairo_stroke(cr)
          started = false
        end
      end
      if started then
        cairo_stroke(cr)
      end
    else
      draw_ellipse_arc(cr, base_x, base_y, rx, ry, 0, 2 * math.pi)
      cairo_stroke(cr)
    end
  end

  local function project(x, y, z)
    local s = f / (f + z)
    return base_x + (x * s), base_y - (y * s * scale_y)
  end

  local function inside_ellipse(sx, sy)
    local dx = (sx - base_x) / rx
    local dy = (sy - base_y) / ry
    return (dx * dx + dy * dy) <= 1.0001
  end

  local function draw_curve(point_fn, shift_x, shift_y)
    local started = false
    for i = 0, samples do
      local tv = i / samples
      local x, y, z = point_fn(tv)
      if z >= 0 then
        local sx, sy = project(x, y, z)
        if shift_x then sx = sx + shift_x end
        if shift_y then sy = sy + shift_y end
        if not inside_ellipse(sx, sy) or (clip_y and sy > clip_y) then
          if started then
            cairo_stroke(cr)
            started = false
          end
        else
          if not started then
            cairo_move_to(cr, sx, sy)
            started = true
          else
            cairo_line_to(cr, sx, sy)
          end
        end
      elseif started then
        cairo_stroke(cr)
        started = false
      end
    end
    if started then
      cairo_stroke(cr)
    end
  end

  if na.draw_base ~= false then
    draw_curve(function(tv)
      local lon = (tv * 2 * math.pi) - math.pi
      local x = R * math.cos(lon)
      local y = 0
      local z = R * math.sin(lon)
      return x, y, z
    end)
  end

  if lon_lines > 0 then
    local draw_center = na.draw_center_meridian ~= false
    if draw_center then
      local lon = lon_offset
      draw_curve(function(tv)
        local lat = -math.pi / 2 + (tv * math.pi)
        local x = R * math.cos(lat) * math.cos(lon) * lon_scale_x
        local y = R * math.sin(lat)
        local z = R * math.cos(lat) * math.sin(lon)
        return x, y, z
      end)
    end

    local skip = tonumber(na.lon_skip) or 0
    local step = math.pi / (lon_lines + 1)
    for i = 1 + skip, lon_lines do
      local lon_a = (i * step) + lon_offset
      local lon_b = (-i * step) + lon_offset
      draw_curve(function(tv)
        local lat = -math.pi / 2 + (tv * math.pi)
        local x = R * math.cos(lat) * math.cos(lon_a) * lon_scale_x
        local y = R * math.sin(lat) * lon_scale_y
        local z = R * math.cos(lat) * math.sin(lon_a)
        return x, y, z
      end)
      draw_curve(function(tv)
        local lat = -math.pi / 2 + (tv * math.pi)
        local x = R * math.cos(lat) * math.cos(lon_b) * lon_scale_x
        local y = R * math.sin(lat) * lon_scale_y
        local z = R * math.cos(lat) * math.sin(lon_b)
        return x, y, z
      end)
    end
  end

  if lat_lines > 0 then
    local step = math.pi / (lat_lines + 1)
    for i = 1, lat_lines do
      local lat = -math.pi / 2 + (i * step)
      local r = R * math.cos(lat)
      local y = R * math.sin(lat)
      draw_curve(function(tv)
        local lon = (tv * 2 * math.pi) - math.pi
        local x = r * math.cos(lon)
        local z = r * math.sin(lon)
        return x, y, z
      end)
    end
  end

  local text = na.text or {}
  local msg = text.text or ""
  local msg2 = text.text2 or ""
  local msg3 = text.text3 or ""
  local msg4 = text.text4 or ""
  if msg ~= "" or msg2 ~= "" or msg3 ~= "" or msg4 ~= "" then
    local font = text.font or (t.fonts and t.fonts.value_c) or "Exo 2"
    local size = tonumber(text.size) or 18
    local text_color = text.color or { 0.40, 0.08, 0.12 }
    local text_alpha = tonumber(text.alpha) or 1.0
    local tx = base_x + px(tonumber(text.offset_x) or 0)
    local ty = base_y + px(tonumber(text.offset_y) or 0)
    local gap = px(tonumber(text.line_gap) or size)
    local reveal_enabled = text.reveal_enabled ~= false
    local reveal_interval = tonumber(text.reveal_interval) or 5
    local hold_seconds = tonumber(text.hold_seconds) or 15
    local clear_seconds = tonumber(text.clear_seconds) or reveal_interval
    local tnow = os.time()
    if reveal_enabled and reveal_interval > 0 then
      local total_reveal = 4 * reveal_interval
      local cycle = total_reveal + hold_seconds + clear_seconds
      if cycle > 0 then
        local cycle_idx = math.floor(tnow / cycle)
        if nexus_text_state.cycle_idx ~= cycle_idx then
            local path = SUITE_DIR .. "/config/nexus_array_phrases.csv"
          local rows = nexus_csv.load_phrases(path)
          local picked = nexus_csv.pick_weighted(rows, nexus_text_state.last_id)
          if picked then
            nexus_text_state.last_id = picked.id
            nexus_text_state.row = picked
          else
            nexus_text_state.row = nil
          end
          nexus_text_state.cycle_idx = cycle_idx
        end
      end
    end

    if nexus_text_state.row then
      local row = nexus_text_state.row
      msg2 = row.diagnosis or msg2
      msg3 = row.remediation or msg3
    end

    local lines = { msg, msg2, msg3, msg4 }
    local visible_count = #lines
    if reveal_enabled and reveal_interval > 0 then
      local total_reveal = #lines * reveal_interval
      local cycle = total_reveal + hold_seconds + clear_seconds
      local tpos = cycle > 0 and (tnow % cycle) or 0
      if tpos < total_reveal then
        visible_count = math.floor(tpos / reveal_interval) + 1
      elseif tpos < (total_reveal + hold_seconds) then
        visible_count = #lines
      else
        visible_count = 0
      end
    end
    for i = 1, #lines do
      if i > visible_count then break end
      local line = lines[i]
      if line and line ~= "" then
        draw_text_left(cr, tx, ty + (gap * (i - 1)), line, font, size, text_color, text_alpha)
      end
    end
  end

  local seg = na.segmented_line or {}
  if seg.enabled ~= false then
    local seg_x = base_x + px(tonumber(seg.offset_x) or 0)
    local seg_y = base_y + px(tonumber(seg.offset_y) or 0)
    local radius = px(tonumber(seg.circle_radius) or 6)
    local circle_color = seg.circle_color or { 0.40, 0.08, 0.12 }
    local circle_alpha = tonumber(seg.circle_alpha) or 1.0
    local active_color = seg.active_color or (t.semantic and t.semantic.active) or circle_color
    local active_alpha = tonumber(seg.active_alpha) or circle_alpha
    local interval = tonumber(seg.active_interval) or 1
    local now = os.time()
    local line_color = seg.line_color or { 0.25, 0.25, 0.25 }
    local line_alpha = tonumber(seg.line_alpha) or 1.0
    local line_w = px(tonumber(seg.line_width) or 2)

    local segments = seg.segments or {}
    local circle_count = #segments + 1
    local active_idx = 1
    if interval > 0 then
      active_idx = (math.floor(now / interval) % circle_count) + 1
    end

    local function draw_circle(x, y, idx)
      if idx == active_idx then
        set_rgba(cr, active_color, active_alpha)
      else
        set_rgba(cr, circle_color, circle_alpha)
      end
      cairo_arc(cr, x, y, radius, 0, 2 * math.pi)
      cairo_fill(cr)
    end

    draw_circle(seg_x, seg_y, 1)

    local px0, py0 = seg_x, seg_y
    for i = 1, #segments do
      local s = segments[i] or {}
      local ang = math.rad(tonumber(s.angle_deg) or 0)
      local len = px(tonumber(s.length) or 0)
      local px1 = px0 + (len * math.cos(ang))
      local py1 = py0 + (len * math.sin(ang))
      set_rgba(cr, line_color, line_alpha)
      cairo_set_line_width(cr, line_w)
      cairo_move_to(cr, px0, py0)
      cairo_line_to(cr, px1, py1)
      cairo_stroke(cr)
      draw_circle(px1, py1, i + 1)
      px0, py0 = px1, py1
    end
  end

  local grid = na.grid or {}
  if grid.enabled ~= false then
    local rows = tonumber(grid.rows) or 3
    local cols = tonumber(grid.cols) or 3
    local cell = px(tonumber(grid.cell_size) or 18)
    local gap = px(tonumber(grid.gap) or 6)
    local gx = base_x + px(tonumber(grid.offset_x) or 0)
    local gy = base_y + px(tonumber(grid.offset_y) or 0)
    local colors = grid.colors or {}
    local grid_alpha = tonumber(grid.alpha) or 1.0
    local interval = tonumber(grid.interval) or 5
    local bucket = interval > 0 and math.floor(os.time() / interval) or os.time()

    local function pick_color(idx, total)
      if total <= 0 then return { 1, 1, 1 } end
      local seed = (bucket * 1103515245 + idx * 12345) % 2147483647
      local sel = (seed % total) + 1
      return colors[sel] or colors[1] or { 1, 1, 1 }
    end

    for row = 0, rows - 1 do
      for col = 0, cols - 1 do
        local idx = (row * cols) + col + 1
        local grid_color = pick_color(idx, #colors)
        set_rgba(cr, grid_color, grid_alpha)
        local x = gx + (col * (cell + gap))
        local y = gy + (row * (cell + gap))
        cairo_rectangle(cr, x, y, cell, cell)
        cairo_fill(cr)
      end
    end
  end
end

return M
