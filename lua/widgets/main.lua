require "cairo"

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-tri-hud")
local util = dofile(SUITE_DIR .. "/lua/lib/util.lua")
local get_theme = util.get_theme

if not _G.__TRIHUD_RANDOM_SEEDED then
  math.randomseed(os.time())
  _G.__TRIHUD_RANDOM_SEEDED = true
end

local chassis = dofile(SUITE_DIR .. "/lua/ui/chassis.lua")
dofile(SUITE_DIR .. "/lua/widgets/calendar_linear.lua")
dofile(SUITE_DIR .. "/lua/widgets/owm.lua")
dofile(SUITE_DIR .. "/lua/widgets/weather.lua")
dofile(SUITE_DIR .. "/lua/widgets/station_model.lua")

---@diagnostic disable-next-line: lowercase-global
function conky_draw_tri_hud()
  if conky_window == nil then return end

  local w, h = conky_window.width, conky_window.height
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable, conky_window.visual, w, h)
  local cr = cairo_create(cs)

  local t = get_theme()
  local layout = t.layout or {}

  if type(chassis.draw) == "function" then
    chassis.draw(cr, t, layout)
  end
  if type(conky_draw_calendar_linear) == "function" then
    conky_draw_calendar_linear()
  end
  if type(conky_draw_weather_widget) == "function" then
    conky_draw_weather_widget()
  end
  if type(conky_station_model) == "function" then
    conky_station_model("draw")
  end

  cairo_destroy(cr)
  cairo_surface_destroy(cs)
  cr = nil
  collectgarbage()
end
