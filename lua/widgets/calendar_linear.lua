--[[
  ${CONKY_SUITE_DIR}/lua/widgets/calendar_linear.lua
  Linear calendar strip (days + months + seasons) centered on today.
]]

require "cairo"

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local CACHE_DIR = os.getenv("CONKY_CACHE_DIR") or ((os.getenv("XDG_CACHE_HOME") or (HOME .. "/.cache")) .. "/conky")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local get_theme = util.get_theme
local set_rgba = util.set_rgba
local draw_text_center_mid = util.draw_text_center_mid
local draw_text_left = util.draw_text_left
local draw_text_right = util.draw_text_right
local read_file = util.read_file
local parse_vars_file = util.parse_vars_file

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

local function days_in_year(year)
  local t0 = os.time({ year = year, month = 1, day = 1, hour = 12 })
  local t1 = os.time({ year = year + 1, month = 1, day = 1, hour = 12 })
  return math.floor((t1 - t0) / 86400)
end

local function day_of_year_for_date(ymd, year)
  if not ymd then return nil end
  local y, m, d = ymd:match("^(%d+)%-(%d+)%-(%d+)$")
  if not y then return nil end
  local y_num = tonumber(y)
  local m_num = tonumber(m)
  local d_num = tonumber(d)
  if not y_num or not m_num or not d_num then return nil end
  if year and y_num ~= year then return nil end
  local t0 = os.time({ year = y_num, month = 1, day = 1, hour = 12 })
  local t = os.time({ year = y_num, month = m_num, day = d_num, hour = 12 })
  return math.floor((t - t0) / 86400) + 1
end

local function seasonal_cache_path()
  local vars_path = SUITE_DIR .. "/config/owm.vars"
  local v = parse_vars_file(vars_path)
  local cache = v.SEASONAL_CACHE
  if not cache or cache == "" then
    cache = CACHE_DIR .. "/seasonal.vars"
  end
  return cache
end

local function event_cache_path(cal)
  local en = (type(cal) == "table") and cal.event_notes or nil
  local cache = en and en.cache_path or nil
  if cache and cache ~= "" then
    return cache
  end
  local vars_path = SUITE_DIR .. "/config/owm.vars"
  local v = parse_vars_file(vars_path)
  cache = v.EVENT_CACHE or v.EVENTS_CACHE
  if not cache or cache == "" then
    cache = CACHE_DIR .. "/events_cache.txt"
  end
  return cache
end

local function read_event_cache(cal)
  local s = read_file(event_cache_path(cal))
  local out = {}
  if not s then return out end
  for line in s:gmatch("[^\r\n]+") do
    line = line:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" then
      local date_str, name, etype = line:match("^(%d%d%d%d%-%d%d%-%d%d)|([^|]+)|?(.*)$")
      if date_str and name then
        local y, m, d = date_str:match("^(%d+)%-(%d+)%-(%d+)$")
        out[#out + 1] = {
          date = date_str,
          y = tonumber(y),
          m = tonumber(m),
          d = tonumber(d),
          name = name,
          etype = (etype ~= "" and etype) or nil,
        }
      end
    end
  end
  return out
end

local function read_seasonal_vars()
  local out = {}
  local s = read_file(seasonal_cache_path())
  if not s then return out end
  for line in s:gmatch("[^\r\n]+") do
    line = line:gsub("#.*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" then
      local k, v = line:match("^([A-Za-z_][A-Za-z0-9_]*)%s*=%s*(.-)%s*$")
      if k and v then out[k] = v end
    end
  end
  return out
end

local function seasonal_boundaries(year)
  local seasonal = read_seasonal_vars()
  if seasonal.YEAR and tonumber(seasonal.YEAR) ~= year then
    seasonal = {}
  end

  local spring_doy = day_of_year_for_date(seasonal.SPRING_EQ_DATE, year)
  local summer_doy = day_of_year_for_date(seasonal.SUMMER_SOL_DATE, year)
  local autumn_doy = day_of_year_for_date(seasonal.AUTUMN_EQ_DATE, year)
  local winter_doy = day_of_year_for_date(seasonal.WINTER_SOL_DATE, year)

  if not spring_doy then spring_doy = day_of_year_for_date(string.format("%d-03-20", year), year) end
  if not summer_doy then summer_doy = day_of_year_for_date(string.format("%d-06-21", year), year) end
  if not autumn_doy then autumn_doy = day_of_year_for_date(string.format("%d-09-22", year), year) end
  if not winter_doy then winter_doy = day_of_year_for_date(string.format("%d-12-21", year), year) end

  return spring_doy, summer_doy, autumn_doy, winter_doy
end

local function ymd_string(t)
  if not t then return nil end
  return string.format("%04d-%02d-%02d", t.year, t.month, t.day)
end

local function dst_dates_local(year)
  local dst_start = nil
  local dst_end = nil
  local prev = nil
  for day = 0, 366 do
    local ts = os.time({ year = year, month = 1, day = 1, hour = 12 }) + (day * 86400)
    local dt = os.date("*t", ts)
    if dt.year ~= year then break end
    local cur = (dt.isdst == true)
    if prev == nil then
      prev = cur
    else
      if (not prev) and cur and dst_start == nil then
        dst_start = { year = dt.year, month = dt.month, day = dt.day }
      end
      if prev and (not cur) and dst_end == nil then
        dst_end = { year = dt.year, month = dt.month, day = dt.day }
      end
      prev = cur
    end
  end
  return dst_start, dst_end
end

local function in_range(doy, start_doy, end_doy)
  if not doy or not start_doy or not end_doy then return false end
  if start_doy <= end_doy then
    return doy >= start_doy and doy < end_doy
  end
  return doy >= start_doy or doy < end_doy
end

local function season_mid_doy(start_doy, end_doy, year_days)
  if not start_doy or not end_doy or not year_days then return nil end
  if start_doy <= end_doy then
    return math.floor((start_doy + end_doy) / 2 + 0.5)
  end
  local length = (year_days - start_doy + 1) + end_doy
  local mid = start_doy + math.floor(length / 2 + 0.5)
  if mid > year_days then mid = mid - year_days end
  return mid
end

---@diagnostic disable-next-line: lowercase-global
function conky_draw_calendar_linear()
  if conky_window == nil then return end

  local w, h = conky_window.width, conky_window.height
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable, conky_window.visual, w, h)
  local cr = cairo_create(cs)

  local t = get_theme()
  local cal = (type(t.calendar) == "table") and t.calendar or {}
  if cal.enabled == false then
    cairo_destroy(cr)
    cairo_surface_destroy(cs)
    return
  end

  local layout = t.layout or {}
  local s = scale_for(layout, w, h)
  local function px(v) return v * s end

  local cx, cy = w / 2, h / 2
  local width_scale = 1.20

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
  local accent_line_h = px(tonumber(chassis.accent_line_thickness) or 2.0)
  local accent_line_gap = px(tonumber(chassis.accent_line_gap) or 4.0)
  local accent_top_y = cal_y - accent_line_gap - accent_line_h
  local left_leg_x = cal_x - accent_line_gap - accent_line_h
  local right_leg_x = cal_x + cal_w + accent_line_gap

  local gap_w = px(tonumber(cal.top_gap_width) or 600)
  local gap_offset = px(tonumber(cal.top_gap_offset) or 0)
  local max_gap = cal_w - (2 * cal_stroke)
  if gap_w > max_gap then gap_w = max_gap end
  if gap_w < 0 then gap_w = 0 end

  local gap_center = cal_x + (cal_w / 2) + gap_offset
  local gap_left = gap_center - (gap_w / 2)
  local gap_right = gap_center + (gap_w / 2)

  local day_size = px(tonumber(cal.day_size) or 14)
  local date_size = px(tonumber(cal.date_size) or 16)
  local month_size = px(tonumber(cal.month_size) or 12)
  local season_size = px(tonumber(cal.season_size) or 12)

  local day_row_h = day_size + px(4)
  local date_row_h = date_size + px(4)
  local month_row_h = month_size + px(4)
  local season_row_h = season_size + px(4)
  local day_strip_y_offset = px(tonumber(cal.day_strip_y_offset) or -30)
  local day_date_gap = px(tonumber(cal.day_date_gap) or 0)
  local strip_pad_x = px(12)
  local strip_pad_y = px(0)

  local month_y_offset = px(tonumber(cal.month_y_offset) or 0)
  local season_y_offset = px(tonumber(cal.season_y_offset) or 0)

  local y = cal_y + cal_stroke + day_strip_y_offset + strip_pad_y
  local day_y = y + (day_row_h / 2)
  y = y + day_row_h + day_date_gap
  local date_y = y + (date_row_h / 2)
  y = y + date_row_h + strip_pad_y + px(tonumber(cal.month_gap) or 5)
  local month_y = y + (month_row_h / 2) + month_y_offset
  y = y + month_row_h + px(tonumber(cal.month_season_gap) or 5)
  local season_y = y + (season_row_h / 2) + season_y_offset

  local tones = (type(t.tones) == "table") and t.tones or {}
  local semantic = (type(t.semantic) == "table") and t.semantic or {}
  local event_notes = (type(cal.event_notes) == "table") and cal.event_notes or {}
  local event_left_lines = {}
  local event_right_lines = {}
  local event_dates = {}

  do
    if event_notes.enabled ~= false then
      local window_days = tonumber(event_notes.window_days) or 10
      if window_days < 0 then window_days = -window_days end
      local switch_hour = tonumber(event_notes.switch_hour) or 12
      local max_left = tonumber(event_notes.max_lines_left) or 0
      local max_right = tonumber(event_notes.max_lines_right) or 0
      local now = os.time()
      local window_sec = window_days * 86400
      local left = {}
      local right = {}
      local events = read_event_cache(cal)
      for _, e in ipairs(events) do
        if e.y and e.m and e.d then
          local ts = os.time({ year = e.y, month = e.m, day = e.d, hour = switch_hour })
          if ts and now >= (ts - window_sec) and now <= (ts + window_sec) then
            event_dates[e.date] = true
            if now < ts then
              right[#right + 1] = { ts = ts, name = e.name }
            else
              left[#left + 1] = { ts = ts, name = e.name }
            end
          end
        end
      end
      table.sort(right, function(a, b) return a.ts < b.ts end)
      table.sort(left, function(a, b) return a.ts > b.ts end)
      for _, e in ipairs(left) do
        event_left_lines[#event_left_lines + 1] = e.name
      end
      for _, e in ipairs(right) do
        event_right_lines[#event_right_lines + 1] = e.name
      end
      if max_left > 0 and #event_left_lines > max_left then
        while #event_left_lines > max_left do
          table.remove(event_left_lines)
        end
      end
      if max_right > 0 and #event_right_lines > max_right then
        while #event_right_lines > max_right do
          table.remove(event_right_lines)
        end
      end
    end
  end

  -- Day + date strip (31 days, centered on today)
  do
    local strip_w = gap_right - gap_left - (2 * strip_pad_x)
    if strip_w > 0 then
      local cell_w = strip_w / 31
      local strip_left = gap_left + strip_pad_x
      local now_t = os.date("*t")
      local base = os.time({ year = now_t.year, month = now_t.month, day = now_t.day, hour = 12 })
      local weekday_letters = { "S", "M", "T", "W", "T", "F", "S" }

      local marker = (type(cal.day_marker) == "table") and cal.day_marker or {}
      if marker.enabled ~= false then
        local mark_w = px(tonumber(marker.width) or 14)
        local mark_h = px(tonumber(marker.height) or 8)
        local mark_y_offset = px(tonumber(marker.y_offset) or -6)
        local mark_col = marker.color or semantic.ramp or { 0.39, 0.00, 0.00 }
        local mark_alpha = tonumber(marker.alpha) or 0.90
        local mark_x = strip_left + cell_w * (15 + 0.5)
        local mark_y = (day_y - (day_row_h / 2)) + mark_y_offset

        if mark_w > 0 and mark_h > 0 then
          set_rgba(cr, mark_col, mark_alpha)
          cairo_move_to(cr, mark_x, mark_y + mark_h)
          cairo_line_to(cr, mark_x - (mark_w / 2), mark_y)
          cairo_line_to(cr, mark_x + (mark_w / 2), mark_y)
          cairo_close_path(cr)
          cairo_fill(cr)
        end
      end

      local day_font = cal.day_font or (t.fonts and t.fonts.accent_black) or "Sans"
      local day_col = cal.day_color or tones.tone4 or { 1, 1, 1 }
      local day_alpha = tonumber(cal.day_alpha) or 1.0
      local day_weekend_col = cal.day_weekend_color or tones.tone3 or day_col
      local day_weekend_alpha = tonumber(cal.day_weekend_alpha) or day_alpha

      local date_font = cal.date_font or (t.fonts and t.fonts.accent_black) or "Sans"
      local date_col = cal.date_color or tones.tone4 or { 1, 1, 1 }
      local date_alpha = tonumber(cal.date_alpha) or 1.0
      local date_weekend_col = cal.date_weekend_color or day_weekend_col
      local date_weekend_alpha = tonumber(cal.date_weekend_alpha) or date_alpha
      local event_bullet_r = px(tonumber(event_notes.day_bullet_radius) or tonumber(event_notes.bullet_radius) or 0)
      local event_bullet_gap = px(tonumber(event_notes.day_bullet_gap) or 0)
      local event_bullet_col = event_notes.bullet_color or chassis.stroke_color or semantic.ramp or { 0.39, 0.00, 0.00 }
      local event_bullet_alpha = tonumber(event_notes.bullet_alpha) or 0.90
      local event_bullet_y = accent_top_y - event_bullet_gap - event_bullet_r

      for i = 0, 30 do
        local offset = i - 15
        local ts = base + (offset * 86400)
        local dt = os.date("*t", ts)
        local x = strip_left + cell_w * (i + 0.5)
        local wday = dt.wday or 1
        local letter = weekday_letters[wday] or "?"
        local is_weekend = (wday == 1 or wday == 7)
        local date_key = string.format("%04d-%02d-%02d", dt.year, dt.month, dt.day)

        local dcol = is_weekend and day_weekend_col or day_col
        local dalpha = is_weekend and day_weekend_alpha or day_alpha
        local ncol = is_weekend and date_weekend_col or date_col
        local nalpha = is_weekend and date_weekend_alpha or date_alpha

        draw_text_center_mid(cr, x, day_y, letter, day_font, day_size, dcol, dalpha)
        draw_text_center_mid(cr, x, date_y, string.format("%02d", dt.day), date_font, date_size, ncol, nalpha)
        if event_dates[date_key] == true and event_bullet_r > 0 then
          set_rgba(cr, event_bullet_col, event_bullet_alpha)
          cairo_arc(cr, x, event_bullet_y, event_bullet_r, 0, math.pi * 2)
          cairo_fill(cr)
        end
      end

      if event_notes.enabled ~= false then
        local en_font = event_notes.font or (t.fonts and t.fonts.value_c) or "Sans"
        local en_size = px(tonumber(event_notes.text_size) or 16)
        local en_col = event_notes.color or tones.tone2 or { 0.60, 0.60, 0.60 }
        local en_alpha = tonumber(event_notes.alpha) or 0.85
        local en_gap = px(tonumber(event_notes.line_gap) or 0)
        local en_x_pad = px(tonumber(event_notes.x_pad) or 0)
        local bullet_r = px(tonumber(event_notes.bullet_radius) or 0)
        local bullet_gap = px(tonumber(event_notes.bullet_gap) or 0)
        local bullet_col = event_notes.bullet_color or chassis.stroke_color or semantic.ramp or { 0.39, 0.00, 0.00 }
        local bullet_alpha = tonumber(event_notes.bullet_alpha) or en_alpha
        local bottom_y = accent_top_y - px(tonumber(event_notes.y_offset) or 12)
        local en_y_offset = 0
        do
          if type(en_font) == "string" then
            local family = en_font
            local colon = family:find(":")
            if colon then family = family:sub(1, colon - 1) end
            family = family:gsub("^%s+", ""):gsub("%s+$", "")
            local profile = t.font_profiles and t.font_profiles[family]
            local offset = profile and tonumber(profile.y_offset)
            if offset and offset ~= 0 then
              en_y_offset = px(offset)
            end
          end
        end

        local function draw_bullet(x, y)
          if bullet_r <= 0 then return end
          set_rgba(cr, bullet_col, bullet_alpha)
          cairo_arc(cr, x, y, bullet_r, 0, math.pi * 2)
          cairo_fill(cr)
        end

        local en_step = en_size + en_gap
        local function stack_top(y0, lines)
          local count = #lines
          if count <= 1 then return y0 end
          return y0 - ((count - 1) * en_step)
        end

        local function draw_lines_left(x0, y0, lines)
          cairo_select_font_face(cr, en_font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
          cairo_set_font_size(cr, en_size)
          for i, line in ipairs(lines) do
            if line ~= "" then
              local y_line = y0 + ((i - 1) * en_step)
              local ext = cairo_text_extents_t:create()
              cairo_text_extents(cr, line, ext)
              if bullet_r > 0 then
                local bullet_y = y_line + en_y_offset + ext.y_bearing + (ext.height / 2)
                local bullet_x = x0 - bullet_gap - bullet_r
                draw_bullet(bullet_x, bullet_y)
              end
              draw_text_left(cr, x0, y_line, line, en_font, en_size, en_col, en_alpha)
            end
          end
        end

        local function draw_lines_right(x_right, y0, lines)
          cairo_select_font_face(cr, en_font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
          cairo_set_font_size(cr, en_size)
          for i, line in ipairs(lines) do
            if line ~= "" then
              local y_line = y0 + ((i - 1) * en_step)
              local ext = cairo_text_extents_t:create()
              cairo_text_extents(cr, line, ext)
              if bullet_r > 0 then
                local bullet_y = y_line + en_y_offset + ext.y_bearing + (ext.height / 2)
                local bullet_x = x_right + bullet_gap + bullet_r
                draw_bullet(bullet_x, bullet_y)
              end
              draw_text_right(cr, x_right, y_line, line, en_font, en_size, en_col, en_alpha)
            end
          end
        end

        if #event_left_lines > 0 then
          draw_lines_right(left_leg_x - en_x_pad, stack_top(bottom_y, event_left_lines), event_left_lines)
        end
        if #event_right_lines > 0 then
          draw_lines_left(right_leg_x + en_x_pad, stack_top(bottom_y, event_right_lines), event_right_lines)
        end
      end
    end
  end

  -- Months + seasons (moving, centered on today)
  do
    local inner_x = cal_x + cal_stroke
    local inner_w = cal_w - (2 * cal_stroke)
    if inner_w > 0 then
      local month_row_pad = px(tonumber(cal.month_row_padding) or 0)
      local season_row_pad = px(tonumber(cal.season_row_padding) or 0)
      local month_row_w = px(tonumber(cal.month_row_width) or 0)
      local season_row_w = px(tonumber(cal.season_row_width) or 0)
      local dst = (type(cal.dst) == "table") and cal.dst or {}
      local dst_row_pad = px(tonumber(dst.row_padding) or tonumber(cal.season_row_padding) or 0)
      local dst_row_w = px(tonumber(dst.row_width) or 0)

      local month_row_max = inner_w - (2 * month_row_pad)
      if month_row_max < 0 then month_row_max = 0 end
      if not month_row_w or month_row_w <= 0 then month_row_w = month_row_max end
      if month_row_w > month_row_max then month_row_w = month_row_max end

      local season_row_max = inner_w - (2 * season_row_pad)
      if season_row_max < 0 then season_row_max = 0 end
      if not season_row_w or season_row_w <= 0 then season_row_w = season_row_max end
      if season_row_w > season_row_max then season_row_w = season_row_max end

      local dst_row_max = inner_w - (2 * dst_row_pad)
      if dst_row_max < 0 then dst_row_max = 0 end
      if not dst_row_w or dst_row_w <= 0 then dst_row_w = dst_row_max end
      if dst_row_w > dst_row_max then dst_row_w = dst_row_max end

      local now = os.date("*t")
      local year = now.year
      local year_days = days_in_year(year)
      local today_doy = day_of_year_for_date(string.format("%04d-%02d-%02d", year, now.month, now.day), year)
      if today_doy and year_days then
        local half_year = year_days / 2
        local function wrap_delta(doy)
          local delta = doy - today_doy
          if delta > half_year then
            delta = delta - year_days
          elseif delta <= -half_year then
            delta = delta + year_days
          end
          return delta
        end
        local px_per_day_month = month_row_w / year_days
        local px_per_day_season = season_row_w / year_days
        local px_per_day_dst = dst_row_w / year_days
        local function day_to_x_month(doy)
          return cx + wrap_delta(doy) * px_per_day_month
        end
        local function day_to_x_season(doy)
          return cx + wrap_delta(doy) * px_per_day_season
        end
        local function day_to_x_dst(doy)
          return cx + wrap_delta(doy) * px_per_day_dst
        end

        cairo_save(cr)
        cairo_rectangle(cr, inner_x, cal_y, inner_w, cal_h)
        cairo_clip(cr)

        local month_bg_col = cal.month_bg_color or tones.tone0 or { 0.18, 0.18, 0.18 }
        local month_bg_alpha = tonumber(cal.month_bg_alpha) or 0.85
        local month_bg_gap = px(tonumber(cal.month_bg_gap) or 6)
        local month_bg_pad = px(tonumber(cal.month_bg_pad) or 4)
        local month_band_h = month_row_h + (month_bg_pad * 2)
        local month_band_y = month_y - (month_band_h / 2)

        local season_tint_enabled = (cal.season_tint_enabled ~= false)
        local season_tint_alpha = tonumber(cal.season_tint_alpha) or 0.12
        local season_tint_colors = cal.season_tint_colors or {}
        local band_pad = px(tonumber(cal.season_gap) or 10)
        local band_gap = px(tonumber(cal.season_band_gap) or 12)
        local band_y_offset = px(tonumber(cal.season_band_y_offset) or 10)
        local band_h = month_band_h
        local band_y = season_y - (band_h / 2) + band_y_offset
        local season_label_y = band_y + (band_h / 2)
        local dst_y = ((month_y + season_label_y) / 2) + px(tonumber(dst.y_offset) or 0)

        local spring_doy, summer_doy, autumn_doy, winter_doy = seasonal_boundaries(year)
        local seasonal = read_seasonal_vars()
        if seasonal.YEAR and tonumber(seasonal.YEAR) ~= year then
          seasonal = {}
        end
        local vars_path = SUITE_DIR .. "/config/owm.vars"
        local owm = parse_vars_file(vars_path)
        local dst_start = day_of_year_for_date(seasonal.DST_START_DATE, year)
        local dst_end = day_of_year_for_date(seasonal.DST_END_DATE, year)
        if (dst_start == nil) or (dst_end == nil) then
          dst_start = dst_start or day_of_year_for_date(owm.DST_START_DATE, year)
          dst_end = dst_end or day_of_year_for_date(owm.DST_END_DATE, year)
        end
        if (dst_start == nil) or (dst_end == nil) then
          local ds, de = dst_dates_local(year)
          dst_start = dst_start or day_of_year_for_date(ymd_string(ds), year)
          dst_end = dst_end or day_of_year_for_date(ymd_string(de), year)
        end

        local function tint_for(label)
          return season_tint_colors[label] or season_tint_colors[label:lower()]
        end

        local function draw_season_band(start_doy, end_doy, label)
          if not start_doy or not end_doy then return end
          local len
          if start_doy <= end_doy then
            len = end_doy - start_doy
          else
            len = (year_days - start_doy + 1) + end_doy
          end
          if len <= 0 then return end
          local tint = tint_for(label)
          if season_tint_enabled and tint then
            set_rgba(cr, tint, season_tint_alpha)
            local start_delta = wrap_delta(start_doy)
            local end_delta = start_delta + len
            local gap_days = band_gap / px_per_day_season
            local adj_start = start_delta + (gap_days / 2)
            local adj_end = end_delta - (gap_days / 2)
            if adj_end <= adj_start then return end
            local function draw_segment(d1, d2)
              local x1 = cx + d1 * px_per_day_season
              local x2 = cx + d2 * px_per_day_season
              cairo_rectangle(cr, x1, band_y, x2 - x1, band_h)
            end
            if adj_end <= half_year then
              draw_segment(adj_start, adj_end)
              cairo_fill(cr)
            else
              draw_segment(adj_start, half_year)
              draw_segment(-half_year, adj_end - year_days)
              cairo_fill(cr)
            end
          end
        end

        draw_season_band(winter_doy, spring_doy, "winter")
        draw_season_band(spring_doy, summer_doy, "spring")
        draw_season_band(summer_doy, autumn_doy, "summer")
        draw_season_band(autumn_doy, winter_doy, "autumn")

        local function draw_month_band(start_doy, end_doy)
          if not start_doy or not end_doy then return end
          local len = end_doy - start_doy
          if len <= 0 then return end
          local gap_days = month_bg_gap / px_per_day_month
          local start_delta = wrap_delta(start_doy)
          local end_delta = start_delta + len
          local adj_start = start_delta + (gap_days / 2)
          local adj_end = end_delta - (gap_days / 2)
          if adj_end <= adj_start then return end

          set_rgba(cr, month_bg_col, month_bg_alpha)
          local function draw_segment(d1, d2)
            if d2 <= d1 then return end
            local x1 = cx + d1 * px_per_day_month
            local x2 = cx + d2 * px_per_day_month
            cairo_rectangle(cr, x1, month_band_y, x2 - x1, month_band_h)
          end

          if adj_end <= half_year then
            draw_segment(adj_start, adj_end)
            cairo_fill(cr)
          else
            draw_segment(adj_start, half_year)
            draw_segment(-half_year, adj_end - year_days)
            cairo_fill(cr)
          end
        end

        for m = 1, 12 do
          local start_doy = day_of_year_for_date(string.format("%04d-%02d-01", year, m), year)
          local end_doy = (m < 12)
            and day_of_year_for_date(string.format("%04d-%02d-01", year, m + 1), year)
            or (year_days + 1)
          if start_doy and end_doy then
            draw_month_band(start_doy, end_doy)
          end
        end

        local month_font = cal.month_font or (t.fonts and t.fonts.value_c) or "Sans"
        local month_col = cal.month_color or tones.tone3 or { 0.80, 0.80, 0.80 }
        local month_alpha = tonumber(cal.month_alpha) or 0.85
        local month_cur_col = cal.month_current_color or tones.tone4 or { 1.00, 1.00, 1.00 }
        local month_cur_alpha = tonumber(cal.month_current_alpha) or 1.0
        local months = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

        for m = 1, 12 do
          local start_doy = day_of_year_for_date(string.format("%04d-%02d-01", year, m), year)
          local end_doy = (m < 12)
            and day_of_year_for_date(string.format("%04d-%02d-01", year, m + 1), year)
            or (year_days + 1)
          if start_doy and end_doy then
            local len = end_doy - start_doy
            local mid = start_doy + (len / 2)
            if mid > year_days then mid = mid - year_days end
            local x = day_to_x_month(mid)
            local col = (m == now.month) and month_cur_col or month_col
            local alpha = (m == now.month) and month_cur_alpha or month_alpha
            draw_text_center_mid(cr, x, month_y, months[m], month_font, month_size, col, alpha)
          end
        end

        if dst.enabled ~= false and dst_start and dst_end and dst_row_w > 0 then
          local dst_stroke = px(tonumber(dst.stroke) or 3)
          local dst_col = dst.color or tones.tone4 or { 1, 1, 1 }
          local dst_alpha = tonumber(dst.alpha) or 0.40
          local dst_gap_days = (px(tonumber(dst.gap_px) or 0) / px_per_day_dst)
          local function draw_dst_segment(start_doy_seg, end_doy_seg)
            local len
            if start_doy_seg <= end_doy_seg then
              len = end_doy_seg - start_doy_seg
            else
              len = (year_days - start_doy_seg + 1) + end_doy_seg
            end
            if len <= 0 then return end
            local start_delta = wrap_delta(start_doy_seg)
            local end_delta = start_delta + len
            local adj_start = start_delta + (dst_gap_days / 2)
            local adj_end = end_delta - (dst_gap_days / 2)
            if adj_end <= adj_start then return end
            local function draw_segment(d1, d2)
              if d2 <= d1 then return end
              local x1 = cx + d1 * px_per_day_dst
              local x2 = cx + d2 * px_per_day_dst
              cairo_move_to(cr, x1, dst_y)
              cairo_line_to(cr, x2, dst_y)
            end
            if adj_end <= half_year then
              draw_segment(adj_start, adj_end)
            else
              draw_segment(adj_start, half_year)
              draw_segment(-half_year, adj_end - year_days)
            end
          end
          set_rgba(cr, dst_col, dst_alpha)
          cairo_set_line_width(cr, dst_stroke)
          draw_dst_segment(dst_start, dst_end)
          cairo_stroke(cr)
        end

        local season_font = cal.season_font or (t.fonts and t.fonts.value_c) or "Sans"
        local season_col = cal.season_color or tones.tone3 or { 0.70, 0.70, 0.70 }
        local season_alpha = tonumber(cal.season_alpha) or 0.85

        local label = nil
        local start_doy = nil
        local end_doy = nil
        if in_range(today_doy, winter_doy, spring_doy) then
          label = "WINTER"; start_doy = winter_doy; end_doy = spring_doy
        elseif in_range(today_doy, spring_doy, summer_doy) then
          label = "SPRING"; start_doy = spring_doy; end_doy = summer_doy
        elseif in_range(today_doy, summer_doy, autumn_doy) then
          label = "SUMMER"; start_doy = summer_doy; end_doy = autumn_doy
        elseif in_range(today_doy, autumn_doy, winter_doy) then
          label = "AUTUMN"; start_doy = autumn_doy; end_doy = winter_doy
        end

        if label and start_doy and end_doy then
          local mid = season_mid_doy(start_doy, end_doy, year_days)
          if mid then
            local x = day_to_x_season(mid)
            draw_text_center_mid(cr, x, season_label_y, label, season_font, season_size, season_col, season_alpha)
          end
        end

        cairo_restore(cr)
      end
    end
  end

  cairo_destroy(cr)
  cairo_surface_destroy(cs)
end
