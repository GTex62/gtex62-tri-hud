local M = {}

local mounted_paths = {}
local mounted_paths_checked_at = 0
local MOUNT_CACHE_TTL = 5

local function unescape_mount_path(path)
  return (path or "")
    :gsub("\\040", " ")
    :gsub("\\011", "\t")
    :gsub("\\012", "\n")
    :gsub("\\134", "\\")
end

local function refresh_mounted_paths()
  local now = os.time()
  if mounted_paths_checked_at ~= 0 and (now - mounted_paths_checked_at) < MOUNT_CACHE_TTL then
    return mounted_paths
  end

  mounted_paths_checked_at = now
  mounted_paths = {}

  local f = io.open("/proc/mounts", "r")
  if not f then return mounted_paths end

  for line in f:lines() do
    local _, mount_path = line:match("^(%S+)%s+(%S+)")
    if mount_path and mount_path ~= "" then
      mounted_paths[unescape_mount_path(mount_path)] = true
    end
  end

  f:close()
  return mounted_paths
end

local function is_mounted_path(path)
  if path == "/" then return true end
  if path == nil or path == "" then return false end
  return refresh_mounted_paths()[path] == true
end

function M.draw(ctx)
  local cr = ctx.cr
  local t = ctx.theme
  local px = ctx.px
  local set_rgba = ctx.set_rgba
  local draw_text_center_mid = ctx.draw_text_center_mid
  local draw_text_left = ctx.draw_text_left
  local draw_text_right = ctx.draw_text_right
  local right_x = ctx.right_x
  local conn_w = ctx.conn_w
  local conn_y = ctx.conn_y
  local conn_h = ctx.conn_h
  local clamp = ctx.clamp
  local trim = ctx.trim
  local to_num = ctx.to_num
  local cparse = ctx.cparse

  local sys = t.system or {}
  local meters = sys.meters or {}
  local containment = meters.containment or {}
  local gpu = meters.gpu or {}
  local cpu = meters.cpu or {}
  local containment_group = nil
  local gpu_group = nil

  if meters.enabled ~= false and containment.enabled ~= false then
    local label_w = px(tonumber(containment.label_box_w) or 188.8)
    local label_h = px(tonumber(containment.label_box_h) or 17.5)
    local bar_w = px(tonumber(containment.bar_w) or 40.2)
    local bar_h = px(tonumber(containment.bar_h) or 169.8)
    local bar_stroke = px(tonumber(containment.bar_stroke) or 1)
    local label_gap = px(tonumber(containment.label_gap) or 10)
    local text_gap = px(tonumber(containment.text_gap) or 10)

    local text_size = tonumber(containment.text_size) or 14
    local group_w = label_w
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local anchor_gap = px(tonumber(containment.anchor_gap) or 20)
    local x = right_x + conn_w + anchor_gap + px(tonumber(containment.offset_x) or 0)
    local y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(containment.offset_y) or 0)
    containment_group = { x = x, y = y, w = group_w, h = group_h }

    local label_x = x
    local label_y = y

    set_rgba(cr, containment.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(containment.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = containment.label_font or "Orbitron Black"
    local label_size = tonumber(containment.label_size) or 14
    local label_color = containment.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(containment.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2),
      tostring(containment.label_text or "CONTAINMENT"), label_font, label_size, label_color, label_alpha)

    local bars_y = label_y + label_h + label_gap
    local left_bar_x = x
    local right_bar_x = x + group_w - bar_w

    set_rgba(cr, containment.bar_color or { 0.60, 0.60, 0.60 }, tonumber(containment.bar_alpha) or 1.0)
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

    local inner_w = px(tonumber(containment.inner_group_w) or 94.1)
    local inner_x = x + (group_w - inner_w) / 2
    local line_alpha = tonumber(containment.line_alpha) or (tonumber(containment.bar_alpha) or 1.0)
    if inner_w > 0 then
      set_rgba(cr, containment.bar_color or { 0.60, 0.60, 0.60 }, line_alpha)
      cairo_set_line_width(cr, bar_stroke)
      cairo_move_to(cr, inner_x, bars_y)
      cairo_line_to(cr, inner_x + inner_w, bars_y)
      cairo_move_to(cr, inner_x, bars_y + bar_h)
      cairo_line_to(cr, inner_x + inner_w, bars_y + bar_h)
      cairo_stroke(cr)
    end

    local tick_w = px(tonumber(containment.tick_w) or 1)
    local tick_gap = px(tonumber(containment.tick_gap) or 2)
    local tick_len = px(tonumber(containment.tick_len) or 6)
    local tick_h = px(tonumber(containment.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = containment.tick_color or containment.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(containment.tick_alpha) or tonumber(containment.bar_alpha) or 1.0
    local ramp_enabled = (containment.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(containment.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(containment.tick_ramp_full_pct) or 0.95
    local ramp_col = containment.tick_ramp_color or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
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
    for _, cxv in ipairs(centers) do
      draw_dash_column(cxv)
    end

    if containment.triangle_enabled ~= false then
      local tri_w = px(tonumber(containment.triangle_w) or 10)
      local tri_h = px(tonumber(containment.triangle_h) or 12)
      local tri_oy = px(tonumber(containment.triangle_offset_y) or 0)
      local inset = px(tonumber(containment.triangle_inset) or 2)
      local tri_half = tri_h / 2
      local tick_top = tick_start_y + tri_half + tri_oy
      local tick_bot = tick_end_y - tri_half + tri_oy
      local min_pct = tonumber(containment.min_pct) or 0
      local max_pct = tonumber(containment.max_pct) or 100
      local paths = containment.paths or {}
      local types = containment.types or {}
      local dirs = containment.dirs or {}
      local tri_offsets = containment.triangle_offset_x or {}

      local function pct_used(i)
        local kind = tostring(types[i] or "fs")
        local path = tostring(paths[i] or "")
        if kind == "swap" or path == "swap" then
          return to_num(trim(cparse("${swapperc}")))
        end
        if path == "" then return 0 end
        if kind == "mount" and not is_mounted_path(path) then
          return 0
        end
        return to_num(trim(cparse("${fs_used_perc " .. path .. "}")))
      end

      local function tri_base_x(i)
        if i == 1 then return left_bar_x + bar_w - inset end
        if i == 5 then return right_bar_x + inset end
        return centers[i] or left_bar_x
      end

      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end

      set_rgba(cr, containment.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(containment.triangle_alpha) or 0.95)
      for i = 1, 5 do
        local dir = tostring(dirs[i] or "right")
        local value = pct_used(i)
        local pct = 0
        if max_pct > min_pct then
          pct = clamp((value - min_pct) / (max_pct - min_pct), 0, 1)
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

    local text_font = containment.text_font or label_font
    local text_color = containment.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(containment.text_alpha) or 1.0
    local text_y = bars_y + bar_h + text_gap
    local labels = containment.labels or {}
    for i, cxv in ipairs(centers) do
      draw_text_center_mid(cr, cxv, text_y, tostring(labels[i] or ""), text_font, text_size, text_color, text_alpha)
    end
  end

  if meters.enabled ~= false and gpu.enabled ~= false then
    local label_w = px(tonumber(gpu.label_box_w) or 97.4)
    local label_h = px(tonumber(gpu.label_box_h) or 17.5)
    local bar_w = px(tonumber(gpu.bar_w) or 40.2)
    local bar_h = px(tonumber(gpu.bar_h) or 169.8)
    local bar_gap = px(tonumber(gpu.bar_gap) or 10)
    local bar_stroke = px(tonumber(gpu.bar_stroke) or 2)
    local label_gap = px(tonumber(gpu.label_gap) or 10)
    local text_gap = px(tonumber(gpu.text_gap) or 10)

    local text_size = tonumber(gpu.text_size) or 14
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local gap_from_containment = px(tonumber(gpu.gap_from_containment) or 80)
    local x
    local y
    if containment_group then
      x = containment_group.x + containment_group.w + gap_from_containment + px(tonumber(gpu.offset_x) or 0)
      y = containment_group.y + px(tonumber(gpu.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(gpu.anchor_gap) or 20)
      x = right_x + conn_w + anchor_gap + px(tonumber(gpu.offset_x) or 0)
      y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(gpu.offset_y) or 0)
    end
    gpu_group = { x = x, y = y, w = group_w, h = group_h }

    local has_nvidia = false
    do
      local f = io.open("/proc/driver/nvidia/version", "r")
      if f then
        f:close()
        has_nvidia = true
      end
    end

    local function gpu_short_name()
      if not has_nvidia then return "" end
      local interval = tonumber(gpu.name_interval) or 30
      local cmd = "${execi " .. interval .. " nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -n1}"
      local name = trim(cparse(cmd))
      if name == "" then return "" end
      name = name:upper()
      name = name:gsub("NVIDIA", "")
      name = name:gsub("GEFORCE", "")
      name = name:gsub("RTX", "")
      name = name:gsub("GTX", "")
      name = name:gsub("%s+", "")
      return trim(name)
    end

    local label_text = gpu_short_name()
    if label_text == "" then label_text = tostring(gpu.label_text or "GPU") end

    local label_x = x + (group_w - label_w) / 2
    local label_y = y

    set_rgba(cr, gpu.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(gpu.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = gpu.label_font or "Orbitron Black"
    local label_size = tonumber(gpu.label_size) or 14
    local label_color = gpu.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(gpu.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2), label_text, label_font, label_size, label_color, label_alpha)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap

    set_rgba(cr, gpu.bar_color or { 0.60, 0.60, 0.60 }, tonumber(gpu.bar_alpha) or 1.0)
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

    local tick_w = px(tonumber(gpu.tick_w) or 1)
    local tick_gap = px(tonumber(gpu.tick_gap) or 2)
    local tick_len = px(tonumber(gpu.tick_len) or 6)
    local tick_h = px(tonumber(gpu.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h

    cairo_set_line_width(cr, tick_w)

    local base_tick = gpu.tick_color or gpu.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(gpu.tick_alpha) or tonumber(gpu.bar_alpha) or 1.0
    local ramp_enabled = (gpu.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(gpu.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(gpu.tick_ramp_full_pct) or 0.95
    local ramp_col = gpu.tick_ramp_color or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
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
    if gpu.tick_rect_enabled ~= false then
      local rect_w = px(tonumber(gpu.tick_rect_w) or 14)
      local rect_h = px(tonumber(gpu.tick_rect_h) or (tonumber(gpu.tick_h) or 143.5))
      local rect_ox = px(tonumber(gpu.tick_rect_offset_x) or 0)
      local rect_oy = px(tonumber(gpu.tick_rect_offset_y) or 0)
      local rect_stroke = px(tonumber(gpu.tick_rect_stroke) or 1)
      local rect_col = gpu.tick_rect_color or (t.semantic and t.semantic.good) or { 0.00, 0.39, 0.00 }
      local rect_alpha = tonumber(gpu.tick_rect_alpha) or tick_alpha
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

    local tri_w = px(tonumber(gpu.triangle_w) or 10)
    local tri_h = px(tonumber(gpu.triangle_h) or 12)
    local tri_oy = px(tonumber(gpu.triangle_offset_y) or 0)
    local inset = px(tonumber(gpu.triangle_inset) or 2)
    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local left_cy = center_cy
    local right_cy = center_cy
    local left_val = 0
    local right_val = 0

    local min_pct = tonumber(gpu.min_pct) or 0
    local max_pct = tonumber(gpu.max_pct) or 100
    local gpu_interval = tonumber(gpu.gpu_interval) or 10
    local vrm_interval = tonumber(gpu.vrm_interval) or 10

    local function gpu_util_pct()
      if not has_nvidia then return 0 end
      local cmd = "${execi " .. gpu_interval .. " nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1}"
      return to_num(trim(cparse(cmd)))
    end

    local function vrm_pct()
      if not has_nvidia then return 0 end
      local cmd = "${execi " .. vrm_interval .. " nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1}"
      local raw = trim(cparse(cmd))
      local used, total = raw:match("([%d%.]+)%s*,%s*([%d%.]+)")
      local u = tonumber(used) or 0
      local total_num = tonumber(total) or 0
      if total_num <= 0 then return 0 end
      return math.floor(((u / total_num) * 100) + 0.5)
    end

    left_val = gpu_util_pct()
    right_val = vrm_pct()
    if max_pct > min_pct then
      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end
      local pct_left = clamp((left_val - min_pct) / (max_pct - min_pct), 0, 1)
      local pct_right = clamp((right_val - min_pct) / (max_pct - min_pct), 0, 1)
      left_cy = tick_bot - (span_px * pct_left)
      right_cy = tick_bot - (span_px * pct_right)
    end

    local lx = bars_x + bar_w - inset
    local rx_edge = rx + inset

    if gpu.triangle_enabled ~= false then
      set_rgba(cr, gpu.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(gpu.triangle_alpha) or 0.95)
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

    local text_font = gpu.text_font or label_font
    local text_color = gpu.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(gpu.text_alpha) or 1.0

    do
      local value_font = gpu.value_font or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(gpu.value_size) or text_size
      local value_color = gpu.value_color or text_color
      local value_alpha = tonumber(gpu.value_alpha) or text_alpha
      local value_dx = px(tonumber(gpu.value_offset_x) or 0)
      local value_dy = px(tonumber(gpu.value_offset_y) or 0)
      local fmt = gpu.value_format or "%03.0f"
      draw_text_left(cr, lx + value_dx, left_cy + value_dy, string.format(fmt, left_val), value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, right_cy + value_dy, string.format(fmt, right_val), value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    local labels = gpu.labels or {}
    local left_label = labels.left or labels.down or labels[1] or "GPU"
    local right_label = labels.right or labels.up or labels[2] or "VRM"
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, tostring(left_label), text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y, tostring(right_label), text_font, text_size, text_color, text_alpha)
  end

  if meters.enabled ~= false and cpu.enabled ~= false then
    local label_w = px(tonumber(cpu.label_box_w) or 97.4)
    local label_h = px(tonumber(cpu.label_box_h) or 17.5)
    local bar_w = px(tonumber(cpu.bar_w) or 40.2)
    local bar_h = px(tonumber(cpu.bar_h) or 169.8)
    local bar_gap = px(tonumber(cpu.bar_gap) or 10)
    local bar_stroke = px(tonumber(cpu.bar_stroke) or 2)
    local label_gap = px(tonumber(cpu.label_gap) or 10)
    local text_gap = px(tonumber(cpu.text_gap) or 10)

    local text_size = tonumber(cpu.text_size) or 14
    local group_w = math.max(label_w, (bar_w * 2) + bar_gap)
    local group_h = label_h + label_gap + bar_h + text_gap + text_size

    local gap_from_gpu = px(tonumber(cpu.gap_from_gpu) or 80)
    local x
    local y
    if gpu_group then
      x = gpu_group.x + gpu_group.w + gap_from_gpu + px(tonumber(cpu.offset_x) or 0)
      y = gpu_group.y + px(tonumber(cpu.offset_y) or 0)
    else
      local anchor_gap = px(tonumber(cpu.anchor_gap) or 20)
      x = right_x + conn_w + anchor_gap + px(tonumber(cpu.offset_x) or 0)
      y = conn_y + ((conn_h - group_h) / 2) + px(tonumber(cpu.offset_y) or 0)
    end

    local function cpu_short_name()
      local interval = tonumber(cpu.name_interval) or 300
      local cmd = "${execi " .. interval .. " awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo}"
      local name = trim(cparse(cmd))
      if name == "" then return "" end
      local upper = name:upper()
      local token = upper:match("I%d%-([A-Z0-9]+)")
      if token and token ~= "" then return token end
      upper = upper:gsub("INTEL", "")
      upper = upper:gsub("CORE", "")
      upper = upper:gsub("%(TM%)", "")
      upper = upper:gsub("%(R%)", "")
      upper = upper:gsub("AMD", "")
      upper = upper:gsub("RYZEN", "")
      upper = upper:gsub("THREADRIPPER", "")
      upper = upper:gsub("PROCESSOR", "")
      upper = upper:gsub("CPU", "")
      upper = upper:gsub("@.*", "")
      upper = upper:gsub("%d+%-CORE", "")
      upper = upper:gsub("%d+CORE", "")
      upper = upper:gsub("[^A-Z0-9]", "")
      return trim(upper)
    end

    local label_text = cpu_short_name()
    if label_text == "" then label_text = tostring(cpu.label_text or "CPU") end

    local label_x = x + (group_w - label_w) / 2
    local label_y = y

    set_rgba(cr, cpu.label_box_color or { 0.75, 0.75, 0.75 }, tonumber(cpu.label_box_alpha) or 1.0)
    cairo_rectangle(cr, label_x, label_y, label_w, label_h)
    cairo_fill(cr)

    local label_font = cpu.label_font or "Orbitron Black"
    local label_size = tonumber(cpu.label_size) or 14
    local label_color = cpu.label_color or { 0, 0, 0 }
    local label_alpha = tonumber(cpu.label_alpha) or 1.0
    draw_text_center_mid(cr, label_x + (label_w / 2), label_y + (label_h / 2), label_text, label_font, label_size, label_color, label_alpha)

    local bars_x = x + (group_w - ((bar_w * 2) + bar_gap)) / 2
    local bars_y = label_y + label_h + label_gap

    set_rgba(cr, cpu.bar_color or { 0.60, 0.60, 0.60 }, tonumber(cpu.bar_alpha) or 1.0)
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

    local tick_w = px(tonumber(cpu.tick_w) or 1)
    local tick_gap = px(tonumber(cpu.tick_gap) or 2)
    local tick_len = px(tonumber(cpu.tick_len) or 6)
    local tick_h = px(tonumber(cpu.tick_h) or 143.5)
    local tick_start_y = bars_y + ((bar_h - tick_h) / 2)
    local tick_end_y = tick_start_y + tick_h
    cairo_set_line_width(cr, tick_w)

    local base_tick = cpu.tick_color or cpu.bar_color or { 0.60, 0.60, 0.60 }
    local tick_alpha = tonumber(cpu.tick_alpha) or tonumber(cpu.bar_alpha) or 1.0
    local ramp_enabled = (cpu.tick_ramp_enabled ~= false)
    local ramp_start = tonumber(cpu.tick_ramp_start_pct) or 0.50
    local ramp_full = tonumber(cpu.tick_ramp_full_pct) or 0.95
    local ramp_col = cpu.tick_ramp_color or (t.semantic and t.semantic.ramp) or { 0.40, 0.08, 0.12 }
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
    if cpu.tick_rect_enabled ~= false then
      local rect_w = px(tonumber(cpu.tick_rect_w) or 14)
      local rect_h = px(tonumber(cpu.tick_rect_h) or (tonumber(cpu.tick_h) or 143.5))
      local rect_ox = px(tonumber(cpu.tick_rect_offset_x) or 0)
      local rect_oy = px(tonumber(cpu.tick_rect_offset_y) or 0)
      local rect_stroke = px(tonumber(cpu.tick_rect_stroke) or 1)
      local rect_col = cpu.tick_rect_color or (t.semantic and t.semantic.good) or { 0.00, 0.39, 0.00 }
      local rect_alpha = tonumber(cpu.tick_rect_alpha) or tick_alpha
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

    local tri_w = px(tonumber(cpu.triangle_w) or 10)
    local tri_h = px(tonumber(cpu.triangle_h) or 12)
    local tri_oy = px(tonumber(cpu.triangle_offset_y) or 0)
    local inset = px(tonumber(cpu.triangle_inset) or 2)
    local tri_half = tri_h / 2
    local tick_top = tick_start_y + tri_half + tri_oy
    local tick_bot = tick_end_y - tri_half + tri_oy
    local center_cy = (tick_top + tick_bot) / 2
    local left_cy = center_cy
    local right_cy = center_cy
    local left_val = 0
    local right_val = 0

    local min_pct = tonumber(cpu.min_pct) or 0
    local max_pct = tonumber(cpu.max_pct) or 100

    local function cpu_pct()
      return to_num(trim(cparse("${cpu}")))
    end

    local function ram_pct()
      return to_num(trim(cparse("${memperc}")))
    end

    left_val = cpu_pct()
    right_val = ram_pct()
    if max_pct > min_pct then
      local span_px = tick_bot - tick_top
      if span_px < 0 then span_px = 0 end
      local pct_left = clamp((left_val - min_pct) / (max_pct - min_pct), 0, 1)
      local pct_right = clamp((right_val - min_pct) / (max_pct - min_pct), 0, 1)
      left_cy = tick_bot - (span_px * pct_left)
      right_cy = tick_bot - (span_px * pct_right)
    end

    local lx = bars_x + bar_w - inset
    local rx_edge = rx + inset

    if cpu.triangle_enabled ~= false then
      set_rgba(cr, cpu.triangle_color or { 0.40, 0.08, 0.12 }, tonumber(cpu.triangle_alpha) or 0.95)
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

    local text_font = cpu.text_font or label_font
    local text_color = cpu.text_color or { 0.60, 0.60, 0.60 }
    local text_alpha = tonumber(cpu.text_alpha) or 1.0

    do
      local value_font = cpu.value_font or (t.fonts and t.fonts.value_mono) or "Nimbus Mono PS"
      local value_size = tonumber(cpu.value_size) or text_size
      local value_color = cpu.value_color or text_color
      local value_alpha = tonumber(cpu.value_alpha) or text_alpha
      local value_dx = px(tonumber(cpu.value_offset_x) or 0)
      local value_dy = px(tonumber(cpu.value_offset_y) or 0)
      local fmt = cpu.value_format or "%03.0f"
      draw_text_left(cr, lx + value_dx, left_cy + value_dy, string.format(fmt, left_val), value_font, value_size, value_color, value_alpha)
      draw_text_right(cr, rx_edge - value_dx, right_cy + value_dy, string.format(fmt, right_val), value_font, value_size, value_color, value_alpha)
    end

    local text_y = bars_y + bar_h + text_gap
    local labels = cpu.labels or {}
    local left_label = labels.left or labels.down or labels[1] or "CPU"
    local right_label = labels.right or labels.up or labels[2] or "RAM"
    draw_text_center_mid(cr, bars_x + (bar_w / 2), text_y, tostring(left_label), text_font, text_size, text_color, text_alpha)
    draw_text_center_mid(cr, bars_x + bar_w + bar_gap + (bar_w / 2), text_y, tostring(right_label), text_font, text_size, text_color, text_alpha)
  end
end

return M
