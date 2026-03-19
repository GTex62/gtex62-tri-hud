--[[
  ${CONKY_SUITE_DIR}/lua/lib/theme-core.lua
  Shared palette + fonts + font detection helpers
]]

----------------------------------------------------------------
-- Helpers for Font Detection
----------------------------------------------------------------
local HOME = os.getenv("HOME") or ""
local CACHE_DIR = os.getenv("CONKY_CACHE_DIR") or ((os.getenv("XDG_CACHE_HOME") or (HOME .. "/.cache")) .. "/conky")
local FONT_CACHE = CACHE_DIR .. "/font_cache.txt"
local font_cache = nil

local function load_font_cache()
  if font_cache then return font_cache end
  font_cache = {}
  local f = io.open(FONT_CACHE, "r")
  if f then
    for line in f:lines() do
      local k, v = line:match("^(.-)=(%d)$")
      if k then
        font_cache[k] = (v == "1")
      end
    end
    f:close()
  end
  return font_cache
end

local function save_font_cache()
  if not font_cache then return end
  os.execute("mkdir -p " .. CACHE_DIR)
  local f = io.open(FONT_CACHE, "w")
  if not f then return end
  for k, v in pairs(font_cache) do
    f:write(k, "=", v and "1" or "0", "\n")
  end
  f:close()
end

-- Font detection helpers. Checks installed families, falls back to full list when needed.
local function font_installed(family)
  -- fc-list prints one family per line when using : family
  -- grep case-insensitive for the family name.
  local name = family:match("^([^:]+)") or family
  local cache = load_font_cache()
  if cache[name] ~= nil then
    return cache[name]
  end
  local safe = name:gsub("'", "'\\''") -- minimal shell-escape for single quotes
  local cmd_family = "sh -lc \"fc-list : family | grep -qi '" .. safe .. "'\""
  local ok = os.execute(cmd_family)
  if ok == true or ok == 0 then
    cache[name] = true
    save_font_cache()
    return true
  end
  local cmd_any = "sh -lc \"fc-list | grep -qi '" .. safe .. "'\""
  ok = os.execute(cmd_any)
  local found = (ok == true or ok == 0)
  cache[name] = found
  save_font_cache()
  return found
end

local function pick_font(preferred_families, fallback_family)
  for _, fam in ipairs(preferred_families) do
    if font_installed(fam) then
      return fam
    end
  end
  return fallback_family
end

local PRO_SQUARE_EXT = { "Eurostile LT Std Ext Two" }
local PRO_SQUARE_STD = { "Eurostile LT Std" }
local PRO_CONDENSED = { "Berthold City Light", "Berthold City" }

----------------------------------------------------------------
-- Colors
----------------------------------------------------------------
local tone_palettes = {
  -- Core suite palettes
  graphite = {
    tone0 = { 0.00, 0.00, 0.00 },
    tone1 = { 0.30, 0.30, 0.30 },
    tone2 = { 0.60, 0.60, 0.60 },
    tone3 = { 0.80, 0.80, 0.80 },
    tone4 = { 1.00, 1.00, 1.00 },
  },
  tactical = {
    tone0 = { 0.00, 0.00, 0.00 },
    tone1 = { 0.39, 0.00, 0.00 },
    tone2 = { 0.60, 0.60, 0.60 },
    tone3 = { 0.80, 0.80, 0.80 },
    tone4 = { 1.00, 1.00, 1.00 },
  },
  amber = {
    tone0 = { 0.00, 0.00, 0.00 },
    tone1 = { 0.16, 0.10, 0.02 },
    tone2 = { 0.63, 0.42, 0.10 },
    tone3 = { 0.90, 0.82, 0.58 },
    tone4 = { 1.00, 0.97, 0.88 },
  },

  -- Color-led palettes
  arctic = {
    tone0 = { 0.00, 0.00, 0.00 },
    tone1 = { 0.12, 0.56, 1.00 }, -- bright blue
    tone2 = { 0.58, 0.63, 0.70 }, -- blue-gray support
    tone3 = { 0.96, 0.76, 0.48 }, -- warm complementary accent
    tone4 = { 0.96, 0.99, 1.00 }, -- pale ice white
  },
  sunset = {
    tone0 = { 0.00, 0.00, 0.00 },
    tone1 = { 1.00, 0.76, 0.15 }, -- goldenrod
    tone2 = { 0.58, 0.63, 0.70 }, -- blue-gray support
    tone3 = { 0.12, 0.56, 1.00 }, -- bright blue accent
    tone4 = { 0.96, 0.99, 1.00 }, -- pale ice white
  },
  emerald = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.06, 0.42, 0.32 }, -- #0F6B52
    tone2 = { 0.37, 0.43, 0.41 }, -- #5F6D68
    tone3 = { 0.82, 0.73, 0.42 }, -- #D2B96B
    tone4 = { 0.95, 0.96, 0.95 }, -- #F2F6F1
  },
  violet_steel = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.35, 0.31, 0.81 }, -- #5A4FCF
    tone2 = { 0.42, 0.44, 0.50 }, -- #6C7080
    tone3 = { 0.82, 0.71, 0.44 }, -- #D1B56F
    tone4 = { 0.95, 0.95, 0.97 }, -- #F3F2F8
  },
  ember = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.54, 0.23, 0.11 }, -- #8A3A1C
    tone2 = { 0.44, 0.40, 0.38 }, -- #6F6661
    tone3 = { 0.84, 0.66, 0.37 }, -- #D7A85F
    tone4 = { 0.96, 0.94, 0.91 }, -- #F6EFE8
  },
  forest = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.21, 0.37, 0.23 }, -- #355E3B
    tone2 = { 0.40, 0.42, 0.40 }, -- #666C66
    tone3 = { 0.78, 0.66, 0.42 }, -- #C7A86A
    tone4 = { 0.95, 0.96, 0.93 }, -- #F1F4ED
  },
  plasma = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.76, 0.25, 0.42 }, -- #C2416B
    tone2 = { 0.45, 0.41, 0.45 }, -- #746872
    tone3 = { 0.45, 0.78, 0.76 }, -- #72C7C1
    tone4 = { 0.97, 0.95, 0.96 }, -- #F7F1F4
  },
  cobalt = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.12, 0.31, 0.66 }, -- #1F4FA8
    tone2 = { 0.38, 0.42, 0.47 }, -- #606A78
    tone3 = { 0.83, 0.66, 0.36 }, -- #D3A85C
    tone4 = { 0.95, 0.96, 0.98 }, -- #F1F5FA
  },
  teal_brass = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.06, 0.42, 0.42 }, -- #0F6A6A
    tone2 = { 0.37, 0.42, 0.42 }, -- #5F6C6C
    tone3 = { 0.78, 0.64, 0.35 }, -- #C8A45A
    tone4 = { 0.95, 0.96, 0.95 }, -- #F1F5F3
  },
  royal = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.18, 0.31, 0.64 }, -- #2D4EA2
    tone2 = { 0.39, 0.42, 0.47 }, -- #646B78
    tone3 = { 0.79, 0.64, 0.37 }, -- #C9A35E
    tone4 = { 0.88, 0.88, 0.88 }, -- #F2F4F8
  },

  -- Military palettes
  gunmetal_olive = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.23, 0.29, 0.22 }, -- #3B4A38
    tone2 = { 0.39, 0.41, 0.37 }, -- #64695F
    tone3 = { 0.67, 0.62, 0.47 }, -- #AB9E78
    tone4 = { 0.92, 0.92, 0.87 }, -- #EBEBDE
  },
  khaki_signal = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.36, 0.34, 0.22 }, -- #5C5638
    tone2 = { 0.45, 0.43, 0.36 }, -- #736D5C
    tone3 = { 0.75, 0.69, 0.51 }, -- #C0B184
    tone4 = { 0.94, 0.93, 0.87 }, -- #EFEDDE
  },
  ranger = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.19, 0.30, 0.21 }, -- #304C36
    tone2 = { 0.38, 0.42, 0.38 }, -- #616B61
    tone3 = { 0.70, 0.67, 0.52 }, -- #B2AB84
    tone4 = { 0.92, 0.93, 0.89 }, -- #EBEDE3
  },
  bunker = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.25, 0.26, 0.24 }, -- #40433D
    tone2 = { 0.38, 0.39, 0.37 }, -- #61645F
    tone3 = { 0.63, 0.60, 0.51 }, -- #A19A82
    tone4 = { 0.89, 0.89, 0.85 }, -- #E4E4D9
  },
  field_tan = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.40, 0.33, 0.24 }, -- #66553D
    tone2 = { 0.48, 0.43, 0.37 }, -- #7A6E5F
    tone3 = { 0.77, 0.70, 0.57 }, -- #C4B392
    tone4 = { 0.95, 0.93, 0.88 }, -- #F2EDE0
  },

  -- Industrial palettes
  rustworks = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.50, 0.24, 0.14 }, -- #803D24
    tone2 = { 0.41, 0.39, 0.37 }, -- #68635E
    tone3 = { 0.78, 0.60, 0.42 }, -- #C6996B
    tone4 = { 0.93, 0.90, 0.86 }, -- #EDE7DB
  },
  oxidized = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.19, 0.41, 0.39 }, -- #306863
    tone2 = { 0.40, 0.43, 0.42 }, -- #666E6B
    tone3 = { 0.75, 0.65, 0.49 }, -- #BFA57D
    tone4 = { 0.92, 0.93, 0.90 }, -- #EBEDE5
  },
  foundry = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.27, 0.28, 0.30 }, -- #44484C
    tone2 = { 0.42, 0.44, 0.46 }, -- #6B7176
    tone3 = { 0.79, 0.62, 0.32 }, -- #C99E52
    tone4 = { 0.93, 0.94, 0.94 }, -- #ECEEEF
  },
  hazard = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.36, 0.32, 0.14 }, -- #5C5224
    tone2 = { 0.39, 0.39, 0.37 }, -- #63645E
    tone3 = { 0.87, 0.69, 0.23 }, -- #DEB03B
    tone4 = { 0.94, 0.92, 0.86 }, -- #EFEBDD
  },
  refinery = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.20, 0.24, 0.28 }, -- #333D47
    tone2 = { 0.39, 0.42, 0.45 }, -- #636B73
    tone3 = { 0.76, 0.59, 0.37 }, -- #C2985F
    tone4 = { 0.93, 0.94, 0.94 }, -- #ECEEEF
  },

  -- Nocturne palettes
  midnight = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.10, 0.16, 0.27 }, -- #1A2945
    tone2 = { 0.29, 0.34, 0.43 }, -- #4A566D
    tone3 = { 0.78, 0.68, 0.45 }, -- #C7AE73
    tone4 = { 0.88, 0.88, 0.88 }, -- #EFF2F9
  },
  indigo_gold = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.19, 0.16, 0.36 }, -- #30295C
    tone2 = { 0.36, 0.37, 0.47 }, -- #5C5E78
    tone3 = { 0.81, 0.66, 0.35 }, -- #CFA95A
    tone4 = { 0.95, 0.94, 0.98 }, -- #F2F0F9
  },
  moonlit = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.16, 0.20, 0.30 }, -- #29334D
    tone2 = { 0.36, 0.40, 0.48 }, -- #5C657A
    tone3 = { 0.72, 0.76, 0.85 }, -- #B8C1D8
    tone4 = { 0.86, 0.87, 0.89 }, -- #F5F7FC
  },
  dusk_plum = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.28, 0.17, 0.29 }, -- #482C4A
    tone2 = { 0.40, 0.37, 0.44 }, -- #665F70
    tone3 = { 0.77, 0.66, 0.47 }, -- #C5A878
    tone4 = { 0.95, 0.94, 0.96 }, -- #F2EFF4
  },
  nightwatch = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.09, 0.22, 0.24 }, -- #16373D
    tone2 = { 0.31, 0.40, 0.41 }, -- #506669
    tone3 = { 0.77, 0.65, 0.43 }, -- #C4A56E
    tone4 = { 0.93, 0.95, 0.95 }, -- #EDF2F2
  },

  -- Terminal palettes
  phosphor = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.12, 0.55, 0.26 }, -- #1F8D42
    tone2 = { 0.31, 0.39, 0.33 }, -- #4F6354
    tone3 = { 0.61, 0.88, 0.60 }, -- #9CE09A
    tone4 = { 0.93, 0.98, 0.92 }, -- #EDF9EB
  },
  amber_crt = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.55, 0.34, 0.05 }, -- #8D570D
    tone2 = { 0.44, 0.38, 0.28 }, -- #706148
    tone3 = { 0.93, 0.72, 0.32 }, -- #EDB852
    tone4 = { 0.99, 0.95, 0.84 }, -- #FCF2D7
  },
  ice_terminal = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.13, 0.47, 0.60 }, -- #21789A
    tone2 = { 0.34, 0.43, 0.47 }, -- #586E77
    tone3 = { 0.60, 0.88, 0.93 }, -- #99E0ED
    tone4 = { 0.93, 0.98, 0.99 }, -- #EDF9FC
  },
  scanline_red = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.56, 0.15, 0.16 }, -- #8F2728
    tone2 = { 0.46, 0.35, 0.35 }, -- #755858
    tone3 = { 0.93, 0.56, 0.53 }, -- #ED8F87
    tone4 = { 0.98, 0.92, 0.92 }, -- #FAEBEB
  },
  cobalt_term = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.16, 0.35, 0.70 }, -- #2959B3
    tone2 = { 0.35, 0.41, 0.52 }, -- #596984
    tone3 = { 0.65, 0.82, 0.97 }, -- #A7D1F7
    tone4 = { 0.94, 0.97, 0.99 }, -- #EFF8FC
  },

  -- Botanical palettes
  sage = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.36, 0.45, 0.34 }, -- #5C7357
    tone2 = { 0.46, 0.49, 0.43 }, -- #757C6E
    tone3 = { 0.77, 0.72, 0.58 }, -- #C4B794
    tone4 = { 0.94, 0.95, 0.90 }, -- #EFF1E6
  },
  moss = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.24, 0.37, 0.19 }, -- #3D5F30
    tone2 = { 0.40, 0.43, 0.35 }, -- #666E59
    tone3 = { 0.72, 0.68, 0.47 }, -- #B8AD78
    tone4 = { 0.92, 0.93, 0.87 }, -- #EBEDE0
  },
  eucalyptus = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.21, 0.45, 0.40 }, -- #367366
    tone2 = { 0.39, 0.46, 0.43 }, -- #64756D
    tone3 = { 0.74, 0.72, 0.57 }, -- #BDB791
    tone4 = { 0.93, 0.95, 0.92 }, -- #EDF1EA
  },
  cedar = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.35, 0.24, 0.18 }, -- #593D2F
    tone2 = { 0.43, 0.39, 0.34 }, -- #6E6456
    tone3 = { 0.76, 0.67, 0.51 }, -- #C2AB82
    tone4 = { 0.94, 0.92, 0.88 }, -- #F0EBE0
  },
  fern = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.18, 0.41, 0.24 }, -- #2E693D
    tone2 = { 0.37, 0.44, 0.38 }, -- #5E7060
    tone3 = { 0.73, 0.73, 0.56 }, -- #BABA8F
    tone4 = { 0.92, 0.95, 0.90 }, -- #EBF1E6
  },

  -- Earth-tone palettes
  brown = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.31, 0.20, 0.14 }, -- #4F3424
    tone2 = { 0.43, 0.39, 0.35 }, -- #6E645A
    tone3 = { 0.76, 0.66, 0.51 }, -- #C2A982
    tone4 = { 0.95, 0.92, 0.87 }, -- #F3EAE0
  },
  sand = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.46, 0.38, 0.27 }, -- #766145
    tone2 = { 0.55, 0.51, 0.45 }, -- #8C8273
    tone3 = { 0.81, 0.74, 0.60 }, -- #CEBD99
    tone4 = { 0.96, 0.94, 0.88 }, -- #F5F0E1
  },
  clay = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.55, 0.31, 0.23 }, -- #8C503B
    tone2 = { 0.48, 0.42, 0.39 }, -- #7A6A64
    tone3 = { 0.81, 0.65, 0.55 }, -- #CEA78C
    tone4 = { 0.96, 0.92, 0.89 }, -- #F4EBE4
  },
  olive = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.35, 0.39, 0.20 }, -- #596333
    tone2 = { 0.42, 0.43, 0.36 }, -- #6B6D5B
    tone3 = { 0.76, 0.70, 0.52 }, -- #C2B384
    tone4 = { 0.94, 0.94, 0.88 }, -- #F0EFE1
  },
  warm_gray = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.29, 0.27, 0.25 }, -- #4A4540
    tone2 = { 0.45, 0.42, 0.39 }, -- #736B63
    tone3 = { 0.72, 0.68, 0.63 }, -- #B8AEA1
    tone4 = { 0.95, 0.93, 0.90 }, -- #F3EDE6
  },

  -- Neutral palettes
  slate = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.18, 0.23, 0.27 }, -- #2F3A44
    tone2 = { 0.38, 0.42, 0.46 }, -- #626C75
    tone3 = { 0.66, 0.69, 0.72 }, -- #A8B0B7
    tone4 = { 0.95, 0.96, 0.96 }, -- #F1F4F6
  },
  stone = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.29, 0.26, 0.24 }, -- #4A433C
    tone2 = { 0.43, 0.41, 0.37 }, -- #6E685F
    tone3 = { 0.72, 0.68, 0.63 }, -- #B7AEA0
    tone4 = { 0.95, 0.93, 0.90 }, -- #F3EEE6
  },
  ash = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.23, 0.23, 0.23 }, -- #3A3A3A
    tone2 = { 0.40, 0.40, 0.40 }, -- #666666
    tone3 = { 0.66, 0.66, 0.66 }, -- #A9A9A9
    tone4 = { 0.95, 0.95, 0.95 }, -- #F2F2F2
  },
  fog = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.22, 0.26, 0.29 }, -- #38434A
    tone2 = { 0.42, 0.45, 0.48 }, -- #6A747A
    tone3 = { 0.72, 0.75, 0.77 }, -- #B7C0C4
    tone4 = { 0.96, 0.97, 0.97 }, -- #F5F7F8
  },
  taupe = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.30, 0.26, 0.24 }, -- #4D433D
    tone2 = { 0.45, 0.41, 0.38 }, -- #736962
    tone3 = { 0.74, 0.68, 0.62 }, -- #BCAE9F
    tone4 = { 0.96, 0.94, 0.91 }, -- #F4EFE8
  },
  steel = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.18, 0.21, 0.24 }, -- #2E353D
    tone2 = { 0.37, 0.41, 0.45 }, -- #5F6872
    tone3 = { 0.68, 0.71, 0.75 }, -- #AEB6BE
    tone4 = { 0.95, 0.96, 0.97 }, -- #F3F6F8
  },
  cement = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.27, 0.25, 0.24 }, -- #44413D
    tone2 = { 0.43, 0.41, 0.39 }, -- #6D6964
    tone3 = { 0.72, 0.70, 0.67 }, -- #B8B2AA
    tone4 = { 0.95, 0.93, 0.92 }, -- #F1EEEA
  },
  smoke = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.19, 0.21, 0.23 }, -- #31363A
    tone2 = { 0.38, 0.41, 0.42 }, -- #62686C
    tone3 = { 0.69, 0.72, 0.73 }, -- #B1B7BA
    tone4 = { 0.96, 0.96, 0.96 }, -- #F4F5F5
  },
  ink = {
    tone0 = { 0.00, 0.00, 0.00 }, -- #000000
    tone1 = { 0.11, 0.12, 0.14 }, -- #1C1F23
    tone2 = { 0.20, 0.22, 0.25 }, -- #333840
    tone3 = { 0.34, 0.37, 0.40 }, -- #565E66
    tone4 = { 0.88, 0.88, 0.87 }, -- #E0E0DE
  },

  -- Imported reference palettes
  cb_black_white = {
    tone0 = { 0.09, 0.11, 0.12 }, -- #181B1E
    tone1 = { 0.37, 0.38, 0.40 }, -- #5F6266
    tone2 = { 0.65, 0.66, 0.68 }, -- #A5A9AE
    tone3 = { 0.81, 0.82, 0.83 }, -- #CFD1D4
    tone4 = { 0.97, 0.98, 0.98 }, -- #F8F9FA
  },
  cb_black_grey = {
    tone0 = { 0.07, 0.07, 0.07 }, -- #131313
    tone1 = { 0.24, 0.24, 0.24 }, -- #3C3C3C
    tone2 = { 0.39, 0.39, 0.39 }, -- #646464
    tone3 = { 0.71, 0.71, 0.71 }, -- #B5B5B5
    tone4 = { 0.95, 0.95, 0.95 }, -- #F3F3F3
  },
  cb_black_gold = {
    tone0 = { 0.14, 0.13, 0.11 }, -- #24201D
    tone1 = { 0.31, 0.24, 0.20 }, -- #4F3E34
    tone2 = { 0.78, 0.67, 0.56 }, -- #C6AC8F
    tone3 = { 0.87, 0.82, 0.71 }, -- #DED1B6
    tone4 = { 0.96, 0.96, 0.86 }, -- #F5F5DC
  },
}

local semantic = {
  ramp = { 0.39, 0.00, 0.00 },
  good = { 0.00, 0.30, 0.00 },
  active = { 1.00, 0.62, 0.00 },
}

local domain = {
  planets = {
    venus   = { 1.00, 0.95, 0.70, 0.60 },
    mars    = { 1.00, 0.62, 0.00, 0.40 },
    jupiter = { 0.90, 0.82, 0.65, 0.50 },
    saturn  = { 0.85, 0.75, 0.50, 0.40 },
    mercury = { 0.78, 0.80, 0.86, 0.80 },
  },
  seasons = {
    winter = { 0.35, 0.45, 0.60 },
    spring = { 0.55, 0.55, 0.20 },
    summer = { 0.25, 0.55, 0.25 },
    autumn = { 0.55, 0.25, 0.20 },
  },
  aqi = {
    good = { 0.00, 0.89, 0.00 },
    moderate = { 1.00, 1.00, 0.00 },
    usg = { 1.00, 0.49, 0.00 },
    unhealthy = { 1.00, 0.00, 0.00 },
    very_unhealthy = { 0.56, 0.25, 0.59 },
    hazardous = { 0.49, 0.00, 0.14 },
  },
}

local default_tone_palette = "graphite"
local default_tone_mode = "dark"

local tone_modes = {
  dark = {
    tone0 = "tone0",
    tone1 = "tone1",
    tone2 = "tone2",
    tone3 = "tone3",
    tone4 = "tone4",
  },
  light = {
    tone0 = "tone4",
    tone1 = "tone1",
    tone2 = "tone2",
    tone3 = "tone3",
    tone4 = "tone0",
  },
}

local function resolve_tones(base_tones, mode_name)
  local resolved_mode = tone_modes[mode_name] and mode_name or default_tone_mode
  local mode_map = tone_modes[resolved_mode]
  local tones = {}
  for logical_tone, source_tone in pairs(mode_map) do
    tones[logical_tone] = base_tones[source_tone]
  end
  return tones, resolved_mode
end

local function build_roles(tones, base_tones)
  return {
    bg_fill = tones.tone0,
    bg_border = tones.tone2,
    chassis = tones.tone1,
    chrome = tones.tone2,
    marker = tones.tone1,
    text_primary = tones.tone4,
    text_secondary = tones.tone3,
    text_muted = tones.tone2,
    panel_fill = tones.tone4,
    panel_text = tones.tone0,
    darkest = base_tones.tone0,
    lightest = base_tones.tone4,
  }
end

local function build_palette(name, mode_name)
  local resolved_name = tone_palettes[name] and name or default_tone_palette
  local base_tones = tone_palettes[resolved_name]
  local tones, resolved_mode = resolve_tones(base_tones, mode_name)
  local roles = build_roles(tones, base_tones)
  return {
    name = resolved_name,
    mode = resolved_mode,
    base_tones = base_tones,
    tones = tones,
    roles = roles,
    semantic = semantic,
    domain = domain,
  }
end

local palette = build_palette(default_tone_palette, default_tone_mode)

----------------------------------------------------------------
-- Fonts
----------------------------------------------------------------
local fonts = {
  title            = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  title_b          = pick_font(PRO_SQUARE_EXT, "Roboto Condensed Black"),
  label            = pick_font(PRO_CONDENSED, "Rajdhani"),
  value            = pick_font(PRO_SQUARE_EXT, "Exo 2"),
  value_b          = pick_font(PRO_CONDENSED, "Exo 2"),
  value_c          = pick_font(PRO_SQUARE_STD, "Exo 2"),
  value_mono       = pick_font({ "OCRA", "OCRABold", "OCRACondensed", "OCRAItalic" }, "OCRA"),
  subtle           = pick_font(PRO_CONDENSED, "Exo 2 Light"),
  accent           = pick_font(PRO_SQUARE_EXT, "Orbitron SemiBold"),
  accent_bold      = pick_font(PRO_SQUARE_EXT, "Orbitron Bold"),
  accent_black     = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  accent_extrabold = pick_font(PRO_SQUARE_EXT, "Orbitron ExtraBold"),
  mono             = pick_font({ "OCRA", "OCRABold", "OCRACondensed", "OCRAItalic" }, "OCRA"),
  regular          = pick_font(PRO_SQUARE_STD, "Exo 2"),
}

----------------------------------------------------------------
-- Font Metric Shims (fallback alignment)
----------------------------------------------------------------
-- Use these profiles to nudge/scale text when fallback fonts are used.
-- y_offset is in pixels at scale=1.0. size_scale is a multiplier.
-- Start with 0/1.0 and adjust per font.
local font_profiles = {
  ["Rajdhani Medium"]        = { y_offset = 0, size_scale = 1.10 },
  ["Roboto Condensed Black"] = { y_offset = 0, size_scale = 1.10 },
  ["Rajdhani"]               = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2"]                  = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2 Light"]            = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron SemiBold"]      = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Bold"]          = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Black"]         = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron ExtraBold"]     = { y_offset = 0, size_scale = 1.10 },
}

return {
  palette = palette,
  tone_palettes = tone_palettes,
  default_tone_palette = default_tone_palette,
  tone_modes = tone_modes,
  default_tone_mode = default_tone_mode,
  get_palette = build_palette,
  fonts = fonts,
  font_profiles = font_profiles,
  pick_font = pick_font,
}
