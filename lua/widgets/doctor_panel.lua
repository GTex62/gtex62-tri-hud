require "cairo"

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local get_theme = util.get_theme
local set_rgba = util.set_rgba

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

---@diagnostic disable-next-line: lowercase-global
function conky_draw_doctor_panel()
  if conky_window == nil then return end

  local w, h = conky_window.width, conky_window.height
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable, conky_window.visual, w, h)
  local cr = cairo_create(cs)

  local t = get_theme()
  local doctor = t.doctor or {}
  local panel = doctor.panel or {}
  local bg = t.background or {}

  if panel.enabled ~= false then
    local stroke_w = tonumber(panel.stroke_width) or tonumber(bg.stroke_width) or 0
    local inset = stroke_w > 0 and (stroke_w / 2) or 0
    local rect_w = math.max(0, w - (inset * 2))
    local rect_h = math.max(0, h - (inset * 2))
    local radius = tonumber(panel.radius) or tonumber(bg.radius) or 0

    draw_round_rect(cr, inset, inset, rect_w, rect_h, radius)
    set_rgba(cr,
      panel.fill_color or bg.fill_color or (t.roles and t.roles.bg_fill) or { 0, 0, 0 },
      tonumber(panel.fill_alpha) or tonumber(bg.fill_alpha) or 0.85)
    cairo_fill_preserve(cr)

    if stroke_w > 0 then
      set_rgba(cr,
        panel.stroke_color or bg.stroke_color or (t.roles and t.roles.bg_border) or { 1, 1, 1 },
        tonumber(panel.stroke_alpha) or tonumber(bg.stroke_alpha) or 0.90)
      cairo_set_line_width(cr, stroke_w)
      cairo_stroke(cr)
    else
      cairo_new_path(cr)
    end
  end

  cairo_destroy(cr)
  cairo_surface_destroy(cs)
end
