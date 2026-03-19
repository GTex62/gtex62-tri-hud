-- gtex62-tri-hud chassis scaffold (previz 07 baseline)

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local set_rgba = util.set_rgba
local draw_text_center_mid = util.draw_text_center_mid
local draw_text_left = util.draw_text_left
local draw_text_right = util.draw_text_right
local volvelle_line = dofile(SUITE_DIR .. "/lua/widgets/volvelle.lua")
local ap_pulse_nodes = dofile(SUITE_DIR .. "/lua/widgets/ap_pulse_nodes.lua")
local atmos_array = dofile(SUITE_DIR .. "/lua/widgets/atmos_array.lua")
local biome_array = dofile(SUITE_DIR .. "/lua/widgets/biome_array.lua")
local network_meters = dofile(SUITE_DIR .. "/lua/widgets/network_meters.lua")
local nexus_array_pfsense = dofile(SUITE_DIR .. "/lua/widgets/nexus_array_pfsense.lua")
local system_meters = dofile(SUITE_DIR .. "/lua/widgets/system_meters.lua")
local nexus_array = dofile(SUITE_DIR .. "/lua/widgets/nexus_array.lua")
---@diagnostic disable-next-line: undefined-global
local cairo_stroke_preserve = cairo_stroke_preserve

local M = {}
local cpu_temp_hist = { last_sample = 0, samples = {} }
local cpu_temp_hist_cache = (os.getenv("CONKY_CACHE_DIR") or (HOME .. "/.cache/conky")) .. "/tri-hud-cpu-temp.log"
local cpu_temp_hist_loaded = false

local function pick_chassis_colors(t)
  local tones = t.tones or {}
  local semantic = t.semantic or {}
  local fill = tones.tone1 or { 0.20, 0.20, 0.20 }
  local stroke = tones.tone2 or { 0.65, 0.65, 0.65 }
  local accent = semantic.ramp or { 0.40, 0.08, 0.12 }
  return fill, stroke, accent
end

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

local function draw_panel(cr, x, y, w, h, fill, fill_a, stroke, stroke_a, stroke_w)
  cairo_rectangle(cr, x, y, w, h)
  if fill then
    set_rgba(cr, fill, fill_a)
    cairo_fill_preserve(cr)
  end
  if stroke and stroke_w and stroke_w > 0 then
    set_rgba(cr, stroke, stroke_a)
    cairo_set_line_width(cr, stroke_w)
    cairo_stroke(cr)
  else
    cairo_new_path(cr)
  end
end

local function draw_round_rect(cr, x, y, w, h, r)
  local radius = math.max(0, math.min(r, math.min(w, h) / 2))
  if radius == 0 then
    cairo_rectangle(cr, x, y, w, h)
    return
  end
  cairo_new_sub_path(cr)
  cairo_arc(cr, x + w - radius, y + radius, radius, -math.pi / 2, 0)
  cairo_arc(cr, x + w - radius, y + h - radius, radius, 0, math.pi / 2)
  cairo_arc(cr, x + radius, y + h - radius, radius, math.pi / 2, math.pi)
  cairo_arc(cr, x + radius, y + radius, radius, math.pi, 1.5 * math.pi)
  cairo_close_path(cr)
end

local function draw_ellipse_arc(cr, cx, cy, rx, ry, a1, a2)
  cairo_save(cr)
  cairo_translate(cr, cx, cy)
  cairo_scale(cr, rx, ry)
  cairo_arc(cr, 0, 0, 1, a1, a2)
  cairo_restore(cr)
end

local function trim(s)
  return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function to_num(v)
  local n = tonumber(v or "") or 0
  if n ~= n then return 0 end
  return n
end

local function cparse(s)
  if type(conky_parse) == "function" then
    return conky_parse(s) or ""
  end
  return ""
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function parse_number(s)
  if s == nil then return nil end
  local n = tonumber(s)
  if n then return n end
  local m = tostring(s):match("(-?%d+%.?%d*)")
  return m and tonumber(m) or nil
end

local function load_cpu_temp_history()
  if cpu_temp_hist_loaded then return end
  cpu_temp_hist_loaded = true
  local f = io.open(cpu_temp_hist_cache, "r")
  if not f then return end
  local samples = {}
  for line in f:lines() do
    local t, v = line:match("^(%d+)%s+([%d%.]+)")
    local tn = tonumber(t)
    local vn = tonumber(v)
    if tn and vn then
      samples[#samples + 1] = { t = tn, v = vn }
    end
  end
  f:close()
  cpu_temp_hist.samples = samples
  if samples[#samples] and samples[#samples].t then
    cpu_temp_hist.last_sample = samples[#samples].t
  end
end

local function save_cpu_temp_history()
  local f = io.open(cpu_temp_hist_cache, "w")
  if not f then return end
  for _, s in ipairs(cpu_temp_hist.samples) do
    if s.t and s.v then
      f:write(string.format("%d %.2f\n", s.t, s.v))
    end
  end
  f:close()
end

-- Draw the chassis geometry (rails, brackets, panels)
function M.draw(cr, t, layout)
  if conky_window == nil then return end

  local w, h = conky_window.width, conky_window.height
  local cx, cy = w / 2, h / 2
  local s = scale_for(layout, w, h)
  local function px(v) return v * s end

  local fill, stroke, accent = pick_chassis_colors(t)
  local fill_a = 0.22
  local stroke_a = 0.85
  local stroke_w = px(2.0)
  local accent_a = 0.85

  -- Background panel (rounded)
  do
    local bg = t.background or {}
    if bg.enabled ~= false then
      local radius = px(tonumber(bg.radius) or 0)
      draw_round_rect(cr, 0, 0, w, h, radius)
      set_rgba(cr, bg.fill_color or (t.tones and t.tones.tone0) or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 0.85)
      cairo_fill_preserve(cr)
      local sw = px(tonumber(bg.stroke_width) or 0)
      if sw > 0 then
        set_rgba(cr, bg.stroke_color or stroke, tonumber(bg.stroke_alpha) or 0.90)
        cairo_set_line_width(cr, sw)
        cairo_stroke(cr)
      else
        cairo_new_path(cr)
      end
    end
  end

  -- Base geometry (previz 07 inspired, base coords in 3840x2160 space)
  local width_scale = 1.20

  local cal = t.calendar or {}
  local cal_w = px(tonumber(cal.width) or (1500 * width_scale * 1.26))
  local cal_h = px(tonumber(cal.height) or 105)
  local cal_y = cy + px(tonumber(cal.y_offset) or -890)
  local cal_x = cx - (cal_w / 2)
  local chassis = t.chassis or {}
  local cal_stroke_size = tostring(cal.stroke_size or "thicker")
  local cal_stroke_raw = chassis.stroke_thicker
  if cal_stroke_size == "thick" then
    cal_stroke_raw = chassis.stroke_thick
  end
  local cal_stroke = px(tonumber(cal_stroke_raw) or 28)
  local cal_stroke_col = chassis.stroke_color or accent
  local cal_stroke_alpha = tonumber(chassis.stroke_alpha) or 0.95
  local cal_fill_col = cal.fill_color or fill
  local cal_fill_alpha = tonumber(cal.fill_alpha) or 0.10
  local gap_w = px(tonumber(cal.top_gap_width) or 600)
  local gap_offset = px(tonumber(cal.top_gap_offset) or 0)
  local gap_left = cx - (gap_w / 2)
  local gap_right = cx + (gap_w / 2)
  local accent_line_h = px(tonumber(chassis.accent_line_thickness) or 2.0)
  local accent_line_gap = px(tonumber(chassis.accent_line_gap) or 4.0)
  local top_rail_h = px(tonumber(chassis.stroke_thick) or 18)
  local top_rail_w = px(2075)
  local top_rail_x = cx - (top_rail_w / 2)
  local top_rail_y = cal_y + cal_h

  local center_w = px(1750 * width_scale)
  local center_h = px(360)
  local center_y = cy - px(250)

  local left_w = px(1180 * width_scale)
  local left_h = px(430)
  local left_x = cx - (center_w / 2) - left_w + px(40)
  local left_y = cy + px(20)

  local right_w = px(1180 * width_scale)
  local right_h = px(430)
  local right_x = cx + (center_w / 2) - px(40)
  local right_y = cy + px(20)

  local bottom_w = px(2300 * width_scale)
  local bottom_h = px(320)
  local bottom_y = cy + px(520)

  -- Calendar block (open bottom)
  do
    -- Fill
    if cal_fill_alpha > 0 then
      draw_panel(cr, cal_x, cal_y, cal_w, cal_h, cal_fill_col, cal_fill_alpha, nil, nil, 0)
    end

    -- Vertical rails (left/right)
    set_rgba(cr, cal_stroke_col, cal_stroke_alpha)
    cairo_rectangle(cr, cal_x, cal_y, cal_stroke, cal_h)
    cairo_rectangle(cr, cal_x + cal_w - cal_stroke, cal_y, cal_stroke, cal_h)
    cairo_fill(cr)

    -- Top rail with centered gap
    local max_gap = cal_w - (2 * cal_stroke)
    if gap_w > max_gap then gap_w = max_gap end
    if gap_w < 0 then gap_w = 0 end

    local gap_center = cal_x + (cal_w / 2) + gap_offset
    gap_left = gap_center - (gap_w / 2)
    gap_right = gap_center + (gap_w / 2)

    local left_w = gap_left - cal_x
    local right_w = (cal_x + cal_w) - gap_right

    if left_w > 0 then
      cairo_rectangle(cr, cal_x, cal_y, left_w, cal_stroke)
    end
    if right_w > 0 then
      cairo_rectangle(cr, gap_right, cal_y, right_w, cal_stroke)
    end
    cairo_fill(cr)
  end

  -- Upper accent outline echoing the calendar + first rail silhouette.
  do
    local top_y = cal_y - accent_line_gap - accent_line_h
    local top_x = cal_x - accent_line_gap - accent_line_h
    local top_w = cal_w + (2 * (accent_line_gap + accent_line_h))
    local left_leg_x = cal_x - accent_line_gap - accent_line_h
    local right_leg_x = cal_x + cal_w + accent_line_gap
    local leg_y = top_y + accent_line_h
    local leg_h = (top_rail_y - accent_line_gap) - leg_y
    local lower_y = top_rail_y - accent_line_gap - accent_line_h
    local left_lower_w = (cal_x - accent_line_gap) - top_rail_x
    local right_lower_x = cal_x + cal_w + accent_line_gap
    local right_lower_w = (top_rail_x + top_rail_w) - right_lower_x

    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    cairo_rectangle(cr, top_x, top_y, top_w, accent_line_h)
    if leg_h > 0 then
      cairo_rectangle(cr, left_leg_x, leg_y, accent_line_h, leg_h)
      cairo_rectangle(cr, right_leg_x, leg_y, accent_line_h, leg_h)
    end
    if left_lower_w > 0 then
      cairo_rectangle(cr, top_rail_x, lower_y, left_lower_w, accent_line_h)
    end
    if right_lower_w > 0 then
      cairo_rectangle(cr, right_lower_x, lower_y, right_lower_w, accent_line_h)
    end
    cairo_fill(cr)
  end

  local rail2_y = nil
  local rail2_h = nil

  -- Primary horizontal rail under calendar (thick stroke, rounded ends)
  do
    local chassis = t.chassis or {}
    local rail_w = top_rail_w
    local rail_h = top_rail_h
    local rail_x = top_rail_x
    local rail_y = top_rail_y
    local radius = rail_h / 2

    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    draw_round_rect(cr, rail_x, rail_y, rail_w, rail_h, radius)
    cairo_fill(cr)

    -- Cutouts + labels (NETWORK / SYSTEM)
    local top_labels = (t.rails and t.rails.top) or {}
    local function draw_label(label)
      if not label or not label.text or label.text == "" then return end
      local gap_w = px(tonumber(label.gap_width) or 0)
      local gap_offset = px(tonumber(label.gap_offset) or 0)
      local gap_center = cx + gap_offset
      local gap_x = gap_center - (gap_w / 2)
      if gap_w > 0 then
        local bg = t.background or {}
        set_rgba(cr, bg.fill_color or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 1.0)
        cairo_rectangle(cr, gap_x, rail_y, gap_w, rail_h)
        cairo_fill(cr)
      end

      local font = label.font or "Orbitron Black"
      local size = tonumber(label.size) or 21
      local color = label.color or { 1, 1, 1 }
      local alpha = tonumber(label.alpha) or 1.0
      local y = rail_y + (rail_h / 2) + px(tonumber(label.y_offset) or 0)
      draw_text_center_mid(cr, gap_center, y, label.text, font, size, color, alpha)
    end

    draw_label(top_labels.network)
    draw_label(top_labels.system)

    -- Thick connectors under rail (aligned to calendar gap inner edges)
    local conn_w = px(162)
    local conn_h = px(260)
    local conn_y = rail_y + rail_h
    local left_x = gap_left - conn_w
    local right_x = gap_right

    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    cairo_rectangle(cr, left_x, conn_y, conn_w, conn_h)
    cairo_rectangle(cr, right_x, conn_y, conn_w, conn_h)
    cairo_fill(cr)

    -- 45-degree corner fills on connector edges (outer = small, inner = large)
    local corner_small = px(tonumber((t.chassis or {}).corner_small) or 12)
    local corner_large = px(tonumber((t.chassis or {}).corner_large) or 24)
    if corner_small > 0 or corner_large > 0 then
      set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)

      -- Left connector: top-left
      if corner_small > 0 then
        cairo_move_to(cr, left_x, conn_y)
        cairo_line_to(cr, left_x - corner_small, conn_y)
        cairo_line_to(cr, left_x, conn_y + corner_small)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Left connector: bottom-left
      if corner_small > 0 then
        cairo_move_to(cr, left_x, conn_y + conn_h)
        cairo_line_to(cr, left_x - corner_small, conn_y + conn_h)
        cairo_line_to(cr, left_x, conn_y + conn_h - corner_small)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Right connector: top-right
      local rx = right_x + conn_w
      if corner_small > 0 then
        cairo_move_to(cr, rx, conn_y)
        cairo_line_to(cr, rx + corner_small, conn_y)
        cairo_line_to(cr, rx, conn_y + corner_small)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Right connector: bottom-right
      if corner_small > 0 then
        cairo_move_to(cr, rx, conn_y + conn_h)
        cairo_line_to(cr, rx + corner_small, conn_y + conn_h)
        cairo_line_to(cr, rx, conn_y + conn_h - corner_small)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Left connector: top-right (inner, larger)
      if corner_large > 0 then
        local irx = left_x + conn_w
        cairo_move_to(cr, irx, conn_y)
        cairo_line_to(cr, irx + corner_large, conn_y)
        cairo_line_to(cr, irx, conn_y + corner_large)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Right connector: top-left (inner, larger)
      if corner_large > 0 then
        local ilx = right_x
        cairo_move_to(cr, ilx, conn_y)
        cairo_line_to(cr, ilx - corner_large, conn_y)
        cairo_line_to(cr, ilx, conn_y + corner_large)
        cairo_close_path(cr)
        cairo_fill(cr)
      end

      -- Right connector: bottom-left (inner, larger)
      if corner_large > 0 then
        local ilx = right_x
        cairo_move_to(cr, ilx, conn_y + conn_h)
        cairo_line_to(cr, ilx - corner_large, conn_y + conn_h)
        cairo_line_to(cr, ilx, conn_y + conn_h - corner_large)
        cairo_close_path(cr)
        cairo_fill(cr)
      end
    end

    -- Top-row containers (text rectangles)
    do
      local top_row = t.top_row or {}
      local containers = top_row.containers or {}
      if containers.enabled ~= false then
        local rect_h = px(tonumber(containers.rect_h) or 24)
        local rect_gap = px(tonumber(containers.rect_gap) or 6)
        local rect_color = containers.rect_color
            or (t.tones and t.tones.tone4) or { 1.00, 1.00, 1.00 }
        local rect_alpha = tonumber(containers.rect_alpha) or 1.0
        local rect_stroke_color = containers.rect_stroke_color
            or (t.tones and t.tones.tone0) or { 0, 0, 0 }
        local rect_stroke_alpha = tonumber(containers.rect_stroke_alpha) or 1.0
        local rect_stroke_width = px(tonumber(containers.rect_stroke_width) or 0)

        local text_font = containers.text_font or "Orbitron Black"
        local text_size = tonumber(containers.text_size) or 13
        local text_color = containers.text_color or { 0, 0, 0 }
        local text_alpha = tonumber(containers.text_alpha) or 1.0

        local value_font = containers.value_text_font or text_font
        local value_size = tonumber(containers.value_text_size) or text_size
        local value_color = containers.value_text_color or text_color
        local value_alpha = tonumber(containers.value_text_alpha) or text_alpha
        local value_offset_x = px(tonumber(containers.value_offset_x) or 0)
        local value_align_left = tostring(containers.value_align_left or "center")
        local value_align_right = tostring(containers.value_align_right or "center")

        local cap_enabled = containers.cap_enabled ~= false
        local cap_w = px(tonumber(containers.cap_width) or 0)
        local cap_gap = px(tonumber(containers.cap_gap) or 0)
        local cap_color = containers.cap_color
            or (t.chassis and t.chassis.stroke_color)
            or (t.semantic and t.semantic.ramp)
            or { 0.40, 0.08, 0.12 }
        local cap_alpha = tonumber(containers.cap_alpha)
            or (t.chassis and t.chassis.stroke_alpha)
            or 0.95

        local inner_pad = px(tonumber(containers.inner_pad) or 0)
        local label_offset_y = px(tonumber(containers.label_offset_y) or 0)
        local value_offset_y = px(tonumber(containers.value_offset_y) or 0)

        local function line_text(line)
          if not line then return "" end
          if line.text and line.text ~= "" then return tostring(line.text) end
          if line.screenshot_key then
            local override = util.screenshot_override(line.screenshot_key)
            if override then return tostring(override) end
          end
          local src = line.source or line.value or ""
          if src == "" then return "" end
          return trim(cparse(src))
        end

        local function draw_container(side, align)
          if not side or side.enabled == false then return end
          local width = px(tonumber(side.width) or 0)
          if width <= 0 then return end
          local value_lines = side.lines or {}
          local label_lines = side.label_lines or {}
          local count = math.max(#value_lines, #label_lines)
          if count == 0 then return end

          local total_h = (rect_h * count) + (rect_gap * (count - 1))
          local y = conn_y + ((conn_h - total_h) / 2) + px(tonumber(side.offset_y) or 0)
          local x = 0
          if align == "left" then
            x = gap_left + inner_pad + px(tonumber(side.offset_x) or 0)
          else
            x = gap_right - inner_pad - width + px(tonumber(side.offset_x) or 0)
          end

          local function draw_cap(cx, cy, w, h, round_side)
            if not cap_enabled or w <= 0 or h <= 0 then return end
            local r = math.min(h / 2, w)
            set_rgba(cr, cap_color, cap_alpha)
            cairo_new_path(cr)
            if round_side == "right" then
              if w > r then
                cairo_rectangle(cr, cx, cy, w - r, h)
              end
              cairo_arc(cr, cx + w - r, cy + r, r, -math.pi / 2, math.pi / 2)
            else
              if w > r then
                cairo_rectangle(cr, cx + r, cy, w - r, h)
              end
              cairo_arc(cr, cx + r, cy + r, r, math.pi / 2, 1.5 * math.pi)
            end
            cairo_close_path(cr)
            cairo_fill(cr)
          end

          for i = 1, count do
            local row_y = y + ((i - 1) * (rect_h + rect_gap))
            local label_line = label_lines[i]
            local label_txt = line_text(label_line)
            if label_txt ~= "" then
              if rect_stroke_width > 0 then
                set_rgba(cr, rect_stroke_color, rect_stroke_alpha)
                cairo_set_line_width(cr, rect_stroke_width)
                cairo_rectangle(cr, x, row_y + label_offset_y, width, rect_h)
                cairo_stroke_preserve(cr)
              end
              set_rgba(cr, rect_color, rect_alpha)
              cairo_rectangle(cr, x, row_y + label_offset_y, width, rect_h)
              cairo_fill(cr)
              draw_text_center_mid(cr, x + (width / 2), row_y + label_offset_y + (rect_h / 2),
                label_txt, text_font, text_size, text_color, text_alpha)
            end

            local value_line = value_lines[i]
            local value_txt = line_text(value_line)
            if value_txt ~= "" then
              local use_align = value_align_left
              local offset_x = value_offset_x
              if align == "right" then
                use_align = value_align_right
                offset_x = -value_offset_x
              end
              local vy = row_y + value_offset_y + (rect_h / 2)
              if cap_enabled and cap_w > 0 then
                if align == "left" then
                  draw_cap(x + width + cap_gap, row_y, cap_w, rect_h, "right")
                else
                  draw_cap(x - cap_gap - cap_w, row_y, cap_w, rect_h, "left")
                end
              end
              if use_align == "left" then
                draw_text_left(cr, x + offset_x, vy, value_txt, value_font, value_size, value_color, value_alpha)
              elseif use_align == "right" then
                draw_text_right(cr, x + width + offset_x, vy, value_txt, value_font, value_size, value_color, value_alpha)
              else
                draw_text_center_mid(cr, x + (width / 2) + offset_x, vy, value_txt,
                  value_font, value_size, value_color, value_alpha)
              end
            end
          end
        end

        draw_container(containers.left, "left")
        draw_container(containers.right, "right")
      end
    end

    -- Top row title (centered under the full-length rail)
    do
      local top_row = t.top_row or {}
      local title = top_row.title or {}
      local title_y = nil
      if title.enabled ~= false then
        local src = title.source or ""
        local txt = ""
        if src ~= "" then
          txt = trim(cparse(src))
        else
          txt = tostring(title.text or "")
        end
        if txt ~= "" then
          local font = title.font or "Orbitron Black"
          local size = tonumber(title.size) or 24
          local color = title.color or { 1, 1, 1 }
          local alpha = tonumber(title.alpha) or 1.0
          local tx = cx + px(tonumber(title.offset_x) or 0)
          local ty = rail_y + rail_h + px(tonumber(title.offset_y) or 0)
          title_y = ty
          draw_text_center_mid(cr, tx, ty, txt, font, size, color, alpha)
        end
      end

      local line_cfg = top_row.celestial_line or {}
      if line_cfg.enabled ~= false and volvelle_line and type(volvelle_line.draw_line) == "function" then
        local base_y = title_y or (rail_y + rail_h)
        local line_x = cx + px(tonumber(line_cfg.offset_x) or 0)
        local line_y = base_y + px(tonumber(line_cfg.offset_y) or 0)
        volvelle_line.draw_line(cr, t, layout, line_x, line_y)
      end
      local time_group = top_row.time or {}
      if time_group.enabled ~= false then
        local font_time = time_group.font or "Orbitron Black"
        local font_utc = time_group.font_utc or font_time
        local font_date = time_group.font_date or font_time
        local color_time = time_group.color or { 1, 1, 1 }
        local color_utc = time_group.color_utc or color_time
        local color_date = time_group.color_date or color_time
        local alpha = tonumber(time_group.alpha) or 1.0
        local alpha_utc = tonumber(time_group.alpha_utc) or alpha
        local alpha_date = tonumber(time_group.alpha_date) or alpha
        local size_time = tonumber(time_group.size_time) or 22
        local size_utc = tonumber(time_group.size_utc) or 12
        local size_date = tonumber(time_group.size_date) or 12
        local gap = px(tonumber(time_group.line_gap) or 6)
        local gap_time_utc = px(tonumber(time_group.gap_time_utc) or gap)
        local gap_utc_date = px(tonumber(time_group.gap_utc_date) or gap)
        local base_y = (title_y or (rail_y + rail_h)) + px(tonumber(time_group.offset_y) or 0)
        local tx = cx + px(tonumber(time_group.offset_x) or 0)

        local time_txt = trim(cparse(time_group.source_time or ""))
        local utc_txt = trim(cparse(time_group.source_utc or ""))
        local date_txt = trim(cparse(time_group.source_date or ""))
        local utc_prefix = tostring(time_group.utc_prefix or "")
        if utc_txt ~= "" and utc_prefix ~= "" then
          utc_txt = utc_prefix .. utc_txt
        end

        local y1 = base_y
        local y2 = y1 + px(size_time) + gap_time_utc
        local y3 = y2 + px(size_utc) + gap_utc_date

        if time_txt ~= "" then
          draw_text_center_mid(cr, tx, y1, time_txt, font_time, size_time, color_time, alpha)
        end
        if utc_txt ~= "" then
          draw_text_center_mid(cr, tx, y2, utc_txt, font_utc, size_utc, color_utc, alpha_utc)
        end
        if date_txt ~= "" then
          draw_text_center_mid(cr, tx, y3, date_txt, font_date, size_date, color_date, alpha_date)
        end
      end

      local cpu_temp = top_row.cpu_temp or {}
      if cpu_temp.enabled ~= false then
        local src = cpu_temp.source or ""
        local txt = ""
        local value = nil
        if src ~= "" then
          txt = trim(cparse(src))
          value = parse_number(txt)
        else
          txt = tostring(cpu_temp.text or "")
          value = parse_number(txt)
        end
        if txt ~= "" then
          local font = cpu_temp.font or "Orbitron Black"
          local size = tonumber(cpu_temp.size) or 40
          local color = cpu_temp.color or { 0.80, 0.80, 0.80 }
          local alpha = tonumber(cpu_temp.alpha) or 1.0
          local tx = cx + px(tonumber(cpu_temp.offset_x) or 0)
          local ty = rail_y + rail_h + px(tonumber(cpu_temp.offset_y) or 0)
          draw_text_center_mid(cr, tx, ty, txt, font, size, color, alpha)

          if cpu_temp.history_enabled ~= false and value then
            load_cpu_temp_history()
            local now = os.time()
            local window = tonumber(cpu_temp.history_window) or 3600
            local interval = tonumber(cpu_temp.history_interval) or 60
            if now - (cpu_temp_hist.last_sample or 0) >= interval then
              table.insert(cpu_temp_hist.samples, { t = now, v = value })
              cpu_temp_hist.last_sample = now
              save_cpu_temp_history()
            end
            local samples = cpu_temp_hist.samples
            while samples[1] and now - samples[1].t > window do
              table.remove(samples, 1)
            end

            local hi = nil
            local lo = nil
            for _, s in ipairs(samples) do
              if s.v then
                if not hi or s.v > hi then hi = s.v end
                if not lo or s.v < lo then lo = s.v end
              end
            end

            local history_txt = "--- ---"
            if hi and lo then
              history_txt = string.format("%03d %03d", math.floor(hi + 0.5), math.floor(lo + 0.5))
            end

            local hfont = cpu_temp.history_font or font
            local hsize = tonumber(cpu_temp.history_size) or 14
            local hcolor = cpu_temp.history_color or color
            local halpha = tonumber(cpu_temp.history_alpha) or alpha
            local hx = tx
            local hy = ty + px(tonumber(cpu_temp.history_offset_y) or 0)
            local hoff = px(tonumber(cpu_temp.history_offset_x) or 0)

            local ext = cairo_text_extents_t:create()
            cairo_select_font_face(cr, font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
            cairo_set_font_size(cr, tonumber(size) or 0)
            cairo_text_extents(cr, txt, ext)
            local left_edge = tx - (ext.width / 2 + ext.x_bearing)
            draw_text_left(cr, left_edge + hoff, hy, history_txt, hfont, hsize, hcolor, halpha)
          end
        end
      end

      local speedtest = top_row.speedtest or {}
      if speedtest.enabled ~= false then
        local script = speedtest.script or (SUITE_DIR .. "/scripts/speedtest_snapshot.sh")
        local refresh = tonumber(speedtest.refresh_interval) or 300
        local baseline_down = tonumber(speedtest.baseline_down_mbps) or 500
        local fallback_down = tonumber(speedtest.fallback_down_mbps) or baseline_down or 500
        local max_days = tonumber(speedtest.max_age_days) or 7
        local server_id = tonumber(speedtest.server_id) or 0
        local cmd = "${execi " .. refresh .. " " .. script ..
            " read " .. baseline_down .. " " .. fallback_down .. " " .. max_days .. " " .. server_id .. "}"
        local raw = trim(cparse(cmd))
        local down, days, delta = raw:match("^([^|]*)|([^|]*)|([^|]*)$")
        if not down or down == "" then
          down = tostring(fallback_down)
        end
        if not days or days == "" then
          days = "--"
        end
        if not delta or delta == "" then
          delta = "---"
        end

        local font_big = speedtest.font_big or "Orbitron Black"
        local font_small = speedtest.font_small or font_big
        local size_big = tonumber(speedtest.size_big) or 60
        local size_small = tonumber(speedtest.size_small) or 14
        local color_big = speedtest.color_big or { 0.80, 0.80, 0.80 }
        local color_small = speedtest.color_small or color_big
        local alpha = tonumber(speedtest.alpha) or 1.0
        local gap = px(tonumber(speedtest.line_gap) or 6)
        local small_align = tostring(speedtest.small_align or "center")
        local small_offset_x = px(tonumber(speedtest.small_offset_x) or 0)
        local tx = cx + px(tonumber(speedtest.offset_x) or 0)
        local ty = rail_y + rail_h + px(tonumber(speedtest.offset_y) or 0)
        local small_txt = tostring(days) .. "  " .. tostring(delta)

        draw_text_center_mid(cr, tx, ty, tostring(down), font_big, size_big, color_big, alpha)
        local small_y = ty + (px(size_big) / 2) + gap + (px(size_small) / 2)
        if small_align == "right" or small_align == "left" then
          local ext = cairo_text_extents_t:create()
          cairo_select_font_face(cr, font_big, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
          cairo_set_font_size(cr, tonumber(size_big) or 0)
          cairo_text_extents(cr, tostring(down), ext)
          local left_edge = tx - (ext.width / 2 + ext.x_bearing)
          local right_edge = left_edge + ext.width
          if small_align == "right" then
            draw_text_right(cr, right_edge + small_offset_x, small_y, small_txt,
              font_small, size_small, color_small, alpha)
          else
            draw_text_left(cr, left_edge + small_offset_x, small_y, small_txt,
              font_small, size_small, color_small, alpha)
          end
        else
          draw_text_center_mid(cr, tx + small_offset_x, small_y, small_txt, font_small, size_small, color_small, alpha)
        end
      end
    end

    -- Network meters (left of top connector) (first meter: LIVE)
    do
      network_meters.draw({
        cr = cr,
        theme = t,
        px = px,
        set_rgba = set_rgba,
        draw_text_center_mid = draw_text_center_mid,
        draw_text_left = draw_text_left,
        draw_text_right = draw_text_right,
        left_x = left_x,
        conn_y = conn_y,
        conn_h = conn_h,
        clamp = clamp,
        trim = trim,
        to_num = to_num,
        cparse = cparse,
      })
    end

    -- System meters (right of top connector) (first meter: CONTAINMENT)
    do
      system_meters.draw({
        cr = cr,
        theme = t,
        px = px,
        set_rgba = set_rgba,
        draw_text_center_mid = draw_text_center_mid,
        draw_text_left = draw_text_left,
        draw_text_right = draw_text_right,
        right_x = right_x,
        conn_w = conn_w,
        conn_y = conn_y,
        conn_h = conn_h,
        clamp = clamp,
        trim = trim,
        to_num = to_num,
        cparse = cparse,
      })
    end

    -- Thicker rail under connectors (full width)
    local thicker = px(tonumber(chassis.stroke_thicker) or 28)
    local rail2_w = px(2075)
    rail2_h = thicker
    local rail2_x = cx - (rail2_w / 2)
    rail2_y = conn_y + conn_h
    local rail2_r = rail2_h / 2

    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    draw_round_rect(cr, rail2_x, rail2_y, rail2_w, rail2_h, rail2_r)
    cairo_fill(cr)

    -- Cutout + label (ENVIRONMENTAL) on the lower rail
    local label = (t.rails and t.rails.top and t.rails.top.environmental) or nil
    if label and label.text and label.text ~= "" then
      local gap_w = px(tonumber(label.gap_width) or 0)
      local gap_offset = px(tonumber(label.gap_offset) or 0)
      local gap_center = cx + gap_offset
      local gap_x = gap_center - (gap_w / 2)
      if gap_w > 0 then
        local bg = t.background or {}
        set_rgba(cr, bg.fill_color or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 1.0)
        cairo_rectangle(cr, gap_x, rail2_y, gap_w, rail2_h)
        cairo_fill(cr)
      end

      local font = label.font or "Orbitron Black"
      local size = tonumber(label.size) or 21
      local color = label.color or { 1, 1, 1 }
      local alpha = tonumber(label.alpha) or 1.0
      local y = rail2_y + (rail2_h / 2) + px(tonumber(label.y_offset) or 0)
      draw_text_center_mid(cr, gap_center, y, label.text, font, size, color, alpha)
    end

    -- Middle partial rails (METAR / TAF), thick stroke
    local middle_labels = (t.rails and t.rails.middle) or {}
    local function draw_partial(label)
      if not label or not label.text or label.text == "" then return end
      local rail_w = px(tonumber(label.rail_width) or 745)
      local rail_h = px(tonumber((t.chassis or {}).stroke_thick) or 18)
      local rail_cx = cx + px(tonumber(label.rail_offset_x) or 0)
      local rail_y = rail2_y + rail2_h + px(tonumber(label.rail_offset_y) or 0)
      local rail_x = rail_cx - (rail_w / 2)

      set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
      draw_round_rect(cr, rail_x, rail_y, rail_w, rail_h, rail_h / 2)
      cairo_fill(cr)

      local gap_w = px(tonumber(label.gap_width) or 0)
      local gap_offset = px(tonumber(label.gap_offset) or 0)
      local gap_center = rail_cx + gap_offset
      local gap_x = gap_center - (gap_w / 2)
      if gap_w > 0 then
        local bg = t.background or {}
        set_rgba(cr, bg.fill_color or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 1.0)
        cairo_rectangle(cr, gap_x, rail_y, gap_w, rail_h)
        cairo_fill(cr)
      end

      local font = label.font or "Orbitron Black"
      local size = tonumber(label.size) or 21
      local color = label.color or { 1, 1, 1 }
      local alpha = tonumber(label.alpha) or 1.0
      local y = rail_y + (rail_h / 2) + px(tonumber(label.y_offset) or 0)
      draw_text_center_mid(cr, gap_center, y, label.text, font, size, color, alpha)
    end

    draw_partial(middle_labels.metar)
    draw_partial(middle_labels.taf)
  end

  local middle_bottom_y = nil

  -- Middle section (left connector only)
  if rail2_y and rail2_h then
    local chassis = t.chassis or {}
    local top_h = px(tonumber(chassis.stroke_thicker) or 28)
    local bottom_h = px(tonumber(chassis.stroke_thick) or 18)
    local rail_w = px(2075)
    local rail_right = cx + (rail_w / 2)
    local conn_w = px(162)
    local conn_h = px(260)
    local conn_x = gap_left - conn_w
    -- Top rail (thicker), ends at connector right edge
    local top_y = rail2_y + rail2_h + px(20)
    local top_x = rail_right - rail_w
    local top_w = (conn_x + conn_w) - top_x
    if top_w > 0 then
      draw_round_rect(cr, top_x, top_y, top_w, top_h, top_h / 2)
      set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
      cairo_fill(cr)
      cairo_rectangle(cr, top_x + top_w - (top_h / 2), top_y, top_h / 2, top_h)
      cairo_fill(cr)
    end

    -- Connector starts below the top rail
    local conn_y = top_y + top_h + px(0)

    -- Left connector block
    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    cairo_rectangle(cr, conn_x, conn_y, conn_w, conn_h)
    cairo_fill(cr)

    -- Bottom rail (thick), top edge aligns with connector bottom
    local bot_y = conn_y + conn_h
    local bot_x = rail_right - rail_w
    local bot_w = (conn_x + conn_w) - bot_x
    if bot_w > 0 then
      draw_round_rect(cr, bot_x, bot_y, bot_w, bottom_h, bottom_h / 2)
      set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
      cairo_fill(cr)
      cairo_rectangle(cr, bot_x + bot_w - (bottom_h / 2), bot_y, bottom_h / 2, bottom_h)
      cairo_fill(cr)
    end

    middle_bottom_y = bot_y + bottom_h

    -- Cutout + label (STATION MODEL) on middle bottom rail
    local label = (t.rails and t.rails.middle and t.rails.middle.station) or nil
    if label and label.text and label.text ~= "" then
      local gap_w = px(tonumber(label.gap_width) or 0)
      local gap_offset = px(tonumber(label.gap_offset) or 0)
      local gap_center = cx + gap_offset
      local gap_x = gap_center - (gap_w / 2)
      if gap_w > 0 then
        local bg = t.background or {}
        set_rgba(cr, bg.fill_color or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 1.0)
        cairo_rectangle(cr, gap_x, bot_y, gap_w, bottom_h)
        cairo_fill(cr)
      end

      local font = label.font or "Orbitron Black"
      local size = tonumber(label.size) or 21
      local color = label.color or { 1, 1, 1 }
      local alpha = tonumber(label.alpha) or 1.0
      local y = bot_y + (bottom_h / 2) + px(tonumber(label.y_offset) or 0)
      draw_text_center_mid(cr, gap_center, y, label.text, font, size, color, alpha)
    end

    -- Two small 45-degree corner fills (outer left edge)
    local corner = px(tonumber((t.chassis or {}).corner_small) or 12)
    if corner > 0 then
      set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
      cairo_move_to(cr, conn_x, conn_y)
      cairo_line_to(cr, conn_x - corner, conn_y)
      cairo_line_to(cr, conn_x, conn_y + corner)
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, conn_x, conn_y + conn_h)
      cairo_line_to(cr, conn_x - corner, conn_y + conn_h)
      cairo_line_to(cr, conn_x, conn_y + conn_h - corner)
      cairo_close_path(cr)
      cairo_fill(cr)
    end
  end

  -- Station model meter group (SLP) (layout matches LIVE meters)
  do
    if type(conky_draw_station_model_slp_chassis) == "function" then
      conky_draw_station_model_slp_chassis({
        cr = cr,
        theme = t,
        px = px,
        set_rgba = set_rgba,
        draw_text_center_mid = draw_text_center_mid,
        draw_text_left = draw_text_left,
        draw_text_right = draw_text_right,
        clamp = clamp,
        cx = cx,
        cy = cy,
      })
    end
  end

  -- Bottom section (full width, dual connectors)
  if middle_bottom_y then
    local chassis = t.chassis or {}
    local top_h = px(tonumber(chassis.stroke_thick) or 18)
    local bottom_h = px(tonumber(chassis.stroke_thicker) or 28)
    local rail_w = px(2075)
    local rail_left = cx - (rail_w / 2)
    local rail_right = cx + (rail_w / 2)
    local conn_w = px(162)
    local conn_h = px(260)
    local gap_y = px(20)

    local top_y = middle_bottom_y + gap_y
    local bot_y = top_y + top_h + conn_h
    local left_x = gap_left - conn_w
    local right_x = (rail_right - px(25)) - conn_w
    local conn_y = top_y + top_h

    -- Rails (full width)
    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    draw_round_rect(cr, rail_left, top_y, rail_w, top_h, top_h / 2)
    cairo_fill(cr)
    cairo_rectangle(cr, rail_left + rail_w - (top_h / 2), top_y, top_h / 2, top_h)
    cairo_fill(cr)

    -- Cutouts + labels (ACCESS / NEXUS ARRAY) on bottom top rail
    local bottom_labels = (t.rails and t.rails.bottom) or {}
    local ap_mode = tostring(t.ap_section_mode or "ap"):lower()
    if ap_mode == "" then ap_mode = "ap" end
    local atmos = t.atmos_array or {}
    local biome = t.biome_array or {}
    if ap_mode == "atmos" then
      right_x = gap_right
    end
    local function draw_label(label, override)
      local l = label or {}
      local o = override or {}
      local text = o.text or l.text
      if not text or text == "" then return end
      local gap_w = px(tonumber(o.gap_width or l.gap_width) or 0)
      local gap_offset = px(tonumber(o.gap_offset or l.gap_offset) or 0)
      local gap_center = cx + gap_offset
      local gap_x = gap_center - (gap_w / 2)
      if gap_w > 0 then
        local bg = t.background or {}
        set_rgba(cr, bg.fill_color or { 0, 0, 0 }, tonumber(bg.fill_alpha) or 1.0)
        cairo_rectangle(cr, gap_x, top_y, gap_w, top_h)
        cairo_fill(cr)
      end

      local font = o.font or l.font or "Orbitron Black"
      local size = tonumber(o.size or l.size) or 21
      local color = o.color or l.color or { 1, 1, 1 }
      local alpha = tonumber(o.alpha or l.alpha) or 1.0
      local y = top_y + (top_h / 2) + px(tonumber(o.y_offset or l.y_offset) or 0)
      draw_text_center_mid(cr, gap_center, y, text, font, size, color, alpha)
    end

    local access_override = nil
    local nexus_override = nil
    if ap_mode == "atmos" then
      access_override = atmos.label or { text = "ATMOS ARRAY" }
      if (bottom_labels.nexus or {}).gap_offset == nil then
        local right_section_left = right_x + conn_w
        local right_section_center = (right_section_left + rail_right) / 2
        nexus_override = {
          gap_offset = right_section_center - cx,
        }
      end
    end
    draw_label(bottom_labels.access, access_override)
    if ap_mode == "atmos" then
      draw_label(bottom_labels.nexus, nexus_override)
      draw_label(bottom_labels.envir)
    else
      draw_label(bottom_labels.nexus)
    end

    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    draw_round_rect(cr, rail_left, bot_y, rail_w, bottom_h, bottom_h / 2)
    cairo_fill(cr)
    cairo_rectangle(cr, rail_left + rail_w - (bottom_h / 2), bot_y, bottom_h / 2, bottom_h)
    cairo_fill(cr)
    cairo_rectangle(cr, rail_left, bot_y + bottom_h + accent_line_gap, rail_w, accent_line_h)
    cairo_fill(cr)

    -- AP Pulse Nodes (heliocentric illustration)
    do
      local ap = t.ap_pulse_nodes or {}
      if ap_mode ~= "atmos" and ap.enabled ~= false then
        local access_label = bottom_labels.access or {}
        local base_x = cx + px(tonumber(ap.center_offset_x) or tonumber(access_label.gap_offset) or -840)
        local base_y = top_y + top_h + (conn_h / 2) + px(tonumber(ap.center_offset_y) or 0)
        ap_pulse_nodes.draw({
          cr = cr,
          theme = t,
          ap = ap,
          px = px,
          set_rgba = set_rgba,
          base_x = base_x,
          base_y = base_y,
        })
      end
    end

    -- Atmos Array (air quality meters)
    do
      if ap_mode == "atmos" and atmos.enabled ~= false then
        atmos_array.draw({
          cr = cr,
          theme = t,
          atmos = atmos,
          px = px,
          set_rgba = set_rgba,
          draw_text_center_mid = draw_text_center_mid,
          draw_text_left = draw_text_left,
          draw_text_right = draw_text_right,
          rail_left = rail_left,
          top_y = top_y,
          top_h = top_h,
          left_x = left_x,
          conn_y = conn_y,
          conn_h = conn_h,
        })
      end
    end

    -- Biome Array (solar meters)
    do
      if ap_mode == "atmos" and biome.enabled ~= false then
        biome_array.draw({
          cr = cr,
          theme = t,
          biome = biome,
          px = px,
          set_rgba = set_rgba,
          draw_text_center_mid = draw_text_center_mid,
          draw_text_left = draw_text_left,
          draw_text_right = draw_text_right,
          right_x = right_x,
          conn_w = conn_w,
          conn_y = conn_y,
          conn_h = conn_h,
        })
      end
    end

    -- Connectors
    set_rgba(cr, chassis.stroke_color or accent, tonumber(chassis.stroke_alpha) or 0.95)
    cairo_rectangle(cr, left_x, conn_y, conn_w, conn_h)
    cairo_rectangle(cr, right_x, conn_y, conn_w, conn_h)
    cairo_fill(cr)

    -- Large inner corner fills (4)
    local corner_large = px(tonumber((t.chassis or {}).corner_large) or 24)
    if corner_large > 0 then
      -- Left connector inner (top-right, bottom-right)
      local lx = left_x + conn_w
      --[[ cairo_move_to(cr, lx, conn_y)
      cairo_line_to(cr, lx + corner_large, conn_y)
      cairo_line_to(cr, lx, conn_y + corner_large)
      cairo_close_path(cr)
      cairo_fill(cr) ]]

      cairo_move_to(cr, lx, conn_y + conn_h)
      cairo_line_to(cr, lx + corner_large, conn_y + conn_h)
      cairo_line_to(cr, lx, conn_y + conn_h - corner_large)
      cairo_close_path(cr)
      cairo_fill(cr)

      -- Right connector inner (top-left, bottom-left)
      local rx = right_x
      cairo_move_to(cr, rx, conn_y)
      cairo_line_to(cr, rx - corner_large, conn_y)
      cairo_line_to(cr, rx, conn_y + corner_large)
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, rx, conn_y + conn_h)
      cairo_line_to(cr, rx - corner_large, conn_y + conn_h)
      cairo_line_to(cr, rx, conn_y + conn_h - corner_large)
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    -- Left connector outer corner fills (left edge)
    local corner_small = px(tonumber((t.chassis or {}).corner_small) or 12)
    if corner_small > 0 then
      local lx = left_x
      cairo_move_to(cr, lx, conn_y)
      cairo_line_to(cr, lx - corner_small, conn_y)
      cairo_line_to(cr, lx, conn_y + corner_small)
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, lx, conn_y + conn_h)
      cairo_line_to(cr, lx - corner_small, conn_y + conn_h)
      cairo_line_to(cr, lx, conn_y + conn_h - corner_small)
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    -- Right connector outer corner fills (right edge)
    if corner_small > 0 then
      local rx = right_x + conn_w
      cairo_move_to(cr, rx, conn_y)
      cairo_line_to(cr, rx + corner_small, conn_y)
      cairo_line_to(cr, rx, conn_y + corner_small)
      cairo_close_path(cr)
      cairo_fill(cr)

      cairo_move_to(cr, rx, conn_y + conn_h)
      cairo_line_to(cr, rx + corner_small, conn_y + conn_h)
      cairo_line_to(cr, rx, conn_y + conn_h - corner_small)
      cairo_close_path(cr)
      cairo_fill(cr)
    end
  end

  -- Center core (disabled for now)
  -- draw_panel(cr, cx - (center_w / 2), center_y, center_w, center_h, fill, fill_a, stroke, stroke_a, stroke_w)

  -- Left dock (network + station model) (disabled for now)
  -- draw_panel(cr, left_x, left_y, left_w, left_h, fill, fill_a, stroke, stroke_a, stroke_w)

  -- Right dock (system + METAR/TAF) (disabled for now)
  -- draw_panel(cr, right_x, right_y, right_w, right_h, fill, fill_a, stroke, stroke_a, stroke_w)

  -- Bottom dock (pfSense / advanced) (disabled for now)
  -- draw_panel(cr, cx - (bottom_w / 2), bottom_y, bottom_w, bottom_h, fill, fill_a, stroke, stroke_a, stroke_w)

  -- Nexus Array (wireframe hemisphere)
  do
    local na = t.nexus_array or {}
    local pf = t.nexus_array_pfsense or {}
    local nexus_mode = tostring(t.ap_section_mode or "ap"):lower()
    if nexus_mode == "" then nexus_mode = "ap" end
    if nexus_mode == "atmos" and pf.enabled ~= false then
      nexus_array_pfsense.draw({
        cr = cr,
        theme = t,
        nexus_pfsense = pf,
        px = px,
        set_rgba = set_rgba,
        draw_text_center_mid = draw_text_center_mid,
        draw_text_left = draw_text_left,
        draw_text_right = draw_text_right,
        cx = cx,
        cy = cy,
      })
    elseif nexus_mode == "ap" and na.enabled ~= false then
      nexus_array.draw({
        cr = cr,
        theme = t,
        nexus = na,
        px = px,
        set_rgba = set_rgba,
        draw_text_left = draw_text_left,
        draw_ellipse_arc = draw_ellipse_arc,
        cx = cx,
        cy = cy,
      })
    end
  end
end

return M
