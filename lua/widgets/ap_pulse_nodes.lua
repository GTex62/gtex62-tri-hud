local M = {}

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local ap = ctx.ap or {}
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local base_x = ctx.base_x
  local base_y = ctx.base_y

  local function utc_now_seconds()
    local now = os.time()
    local utc_tbl = os.date("!*t", now)
    ---@cast utc_tbl osdate
    local utc = os.time(utc_tbl)
    local offset = os.difftime(now, utc)
    return now - offset
  end

  local function utc_seconds(y, mo, d, h, mi, s)
    local local_t = os.time({
      year = y,
      month = mo,
      day = d,
      hour = h or 0,
      min = mi or 0,
      sec = s or 0,
      isdst = false
    })
    local utc_tbl = os.date("!*t", local_t)
    ---@cast utc_tbl osdate
    local utc = os.time(utc_tbl)
    local offset = os.difftime(local_t, utc)
    return local_t - offset
  end

  local j2000 = utc_seconds(2000, 1, 1, 12, 0, 0)
  local t_days = (utc_now_seconds() - j2000) / 86400

  local outer = px(tonumber(ap.outer_radius) or 110)
  local rings = tonumber(ap.ring_count) or 8
  if rings < 1 then rings = 1 end
  local ring_color = ap.ring_color or (t.tones and t.tones.tone2) or { 0.50, 0.50, 0.50 }
  local ring_alpha = tonumber(ap.ring_alpha) or 1.0
  local ring_stroke = px(tonumber(ap.ring_stroke) or 2)

  set_rgba(cr, ring_color, ring_alpha)
  cairo_set_line_width(cr, ring_stroke)
  for i = 1, rings do
    local r = outer * (i / rings)
    cairo_arc(cr, base_x, base_y, r, 0, 2 * math.pi)
    cairo_stroke(cr)
  end

  local sun_r = px(tonumber(ap.sun_radius) or 10)
  local sun_color = ap.sun_color or (t.semantic and t.semantic.active) or { 1.00, 0.50, 0.00 }
  local sun_alpha = tonumber(ap.sun_alpha) or 1.0
  set_rgba(cr, sun_color, sun_alpha)
  cairo_arc(cr, base_x, base_y, sun_r, 0, 2 * math.pi)
  cairo_fill(cr)

  local planet_r = px(tonumber(ap.planet_radius) or 4)
  local planet_alpha = tonumber(ap.planet_alpha) or 1.0
  local planet_colors = ap.planet_colors or {
    (t.tones and t.tones.tone4) or { 1, 1, 1 },
    (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
  }
  local periods = ap.periods_days or {
    87.9691,
    224.70069,
    365.25636,
    686.97959,
    4332.589,
    10759.22,
    30685.4,
    60190.03
  }
  local phase0 = ap.phase0_deg or {}
  local neptune_real = tonumber(periods[8]) or 60190.03
  local neptune_scaled = tonumber(ap.neptune_period_days) or 0.5
  local period_scale = (neptune_real > 0) and (neptune_scaled / neptune_real) or 1
  local color_count = #planet_colors
  if color_count < 1 then
    planet_colors = { { 1, 1, 1 }, { 0.40, 0.08, 0.12 } }
    color_count = #planet_colors
  end

  for i = 1, rings do
    local r = outer * (i / rings)
    local period = tonumber(periods[i]) or tonumber(periods[#periods]) or 1
    if period == 0 then period = 1 end
    period = period * period_scale
    local phase_deg = tonumber(phase0[i]) or 0
    local angle_deg = (phase_deg + (360 * (t_days / period))) % 360
    local screen_deg = angle_deg - 90
    local ang = math.rad(screen_deg)
    local px1 = base_x + (r * math.cos(ang))
    local py1 = base_y + (r * math.sin(ang))
    local col = planet_colors[((i - 1) % color_count) + 1]
    set_rgba(cr, col, planet_alpha)
    cairo_arc(cr, px1, py1, planet_r, 0, 2 * math.pi)
    cairo_fill(cr)
  end

  local grid = ap.grid or {}
  if grid.enabled == false then return end

  local cols = tonumber(grid.cols) or 5
  local rows = tonumber(grid.rows) or 8
  if cols < 1 then cols = 1 end
  if rows < 1 then rows = 1 end
  local cell = px(tonumber(grid.cell_size) or 20)
  local gap = px(tonumber(grid.gap) or 6)
  local grid_h = (rows * cell) + ((rows - 1) * gap)
  local gap_from_helio = px(tonumber(grid.gap_from_helio) or 0)
  local origin_x = base_x + outer + gap_from_helio + px(tonumber(grid.offset_x) or 0)
  local origin_y = base_y - (grid_h / 2) + px(tonumber(grid.offset_y) or 0)
  local colors = grid.colors or {}
  local color_count_grid = #colors
  local alpha = tonumber(grid.alpha) or 1.0
  local radius = tonumber(grid.radius) and px(tonumber(grid.radius)) or (cell / 2)
  local stroke_w = px(tonumber(grid.stroke_width) or 0)
  local stroke_color = grid.stroke_color or (t.tones and t.tones.tone4) or { 1, 1, 1 }
  local stroke_alpha = tonumber(grid.stroke_alpha) or 1.0
  local intervals = grid.intervals or { 1, 2, 5, 10 }
  local weights = grid.interval_weights or { 1, 2, 3, 6 }
  local rotations = grid.rotation_choices or { 0, 45 }
  local masks = grid.masks or {
    1, 2, 4, 8,
    5, 10,
    7, 11, 13, 14,
    15,
  }
  local mask_count = #masks

  if color_count_grid < 1 or mask_count < 1 then return end

  local function pick(seed, total)
    return (seed % total) + 1
  end

  local function pick_weighted(seed, values, wts)
    local total = 0
    for i = 1, #values do
      local w = tonumber(wts and wts[i]) or 1
      if w < 0 then w = 0 end
      total = total + w
    end
    if total <= 0 then
      return values[pick(seed, #values)]
    end
    local roll = (seed % total)
    local acc = 0
    for i = 1, #values do
      local w = tonumber(wts and wts[i]) or 1
      if w < 0 then w = 0 end
      acc = acc + w
      if roll < acc then
        return values[i]
      end
    end
    return values[#values]
  end

  local function draw_wedge(cx, cy, r, q, rot)
    local start_deg = (q * 90) + (rot or 0)
    local end_deg = start_deg + 90
    cairo_move_to(cr, cx, cy)
    cairo_arc(cr, cx, cy, r, math.rad(start_deg), math.rad(end_deg))
    cairo_close_path(cr)
    cairo_fill(cr)
  end

  for row = 0, rows - 1 do
    for col = 0, cols - 1 do
      local idx = (row * cols) + col + 1
      local base_seed = (idx * 1103515245 + 12345) % 2147483647
      local interval = tonumber(pick_weighted(base_seed, intervals, weights)) or 1
      if interval < 1 then interval = 1 end
      local phase = base_seed % interval
      local bucket = math.floor((os.time() + phase) / interval)
      local seed1 = (bucket * 1103515245 + idx * 12345) % 2147483647
      local seed2 = (bucket * 214013 + idx * 2531011) % 2147483647
      local seed3 = (bucket * 1664525 + idx * 1013904223) % 2147483647
      local color = colors[pick(seed1, color_count_grid)]
      local mask = masks[pick(seed2, mask_count)]
      local rot = rotations[pick(seed3, #rotations)]
      local cx_cell = origin_x + (col * (cell + gap)) + (cell / 2)
      local cy_cell = origin_y + (row * (cell + gap)) + (cell / 2)
      set_rgba(cr, color, alpha)
      for q = 0, 3 do
        local bit = math.floor(mask / (2 ^ q)) % 2
        if bit == 1 then
          draw_wedge(cx_cell, cy_cell, radius, q, rot)
        end
      end

      if stroke_w > 0 then
        set_rgba(cr, stroke_color, stroke_alpha)
        cairo_set_line_width(cr, stroke_w)
        cairo_arc(cr, cx_cell, cy_cell, radius, 0, 2 * math.pi)
        cairo_stroke(cr)
      end
    end
  end
end

return M
