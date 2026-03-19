#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1090
source "$SCRIPT_DIR/conky-env.sh"

HOME_DIR="${HOME:-}"
SUITE_DIR="${CONKY_SUITE_DIR:-$HOME_DIR/.config/conky/gtex62-tri-hud}"
CACHE_DIR="${CONKY_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME_DIR/.cache}/conky}"
CONFIG_DIR="$SUITE_DIR/config"
SUITE_NAME="$(basename "$SUITE_DIR")"
SCREEN_CACHE="$CACHE_DIR/${SUITE_NAME}-screen-size"
ENV_FILE="$SCRIPT_DIR/conky-env.sh"

DOCTOR_SSH_TTL="${DOCTOR_SSH_TTL:-300}"
SSH_LAST_FILE="$CACHE_DIR/pfsense/doctor_ssh_last"

COLOR_OK="00C853"
COLOR_WARN="FFD600"
COLOR_FAIL="FF5252"
COLOR_OPTIONAL="81D4FA"
COLOR_DISABLED="B0BEC5"
DOCTOR_STATUS_FONT="DejaVu Sans"
DOCTOR_STATUS_SIZE="12"
DOCTOR_STATUS_CHAR="●"
STATUS_GLYPH='${font DejaVu Sans:size=12}●${font}'
LEFT_PAD=""
TOP_PAD=""

ACTIONS=()
THEME_METAR=1
THEME_TAF=1
THEME_STATION=1
THEME_PFSENSE=0
THEME_NOTES=0
THEME_MUSIC=0
STATION_MODEL_STATION="KMEM"
METAR_STATION="KMEM"
TAF_STATION="KMEM"
ICON_CACHE_DIR="$CACHE_DIR/icons"

add_action() {
  local action="${1:-}"
  action="$(printf '%s' "$action" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
  [[ -z "$action" ]] && return 0
  local existing
  for existing in "${ACTIONS[@]}"; do
    [[ "$existing" == "$action" ]] && return 0
  done
  ACTIONS+=("$action")
}

say() {
  local level="$1"
  local msg="$2"
  local action="${3:-}"
  local color="$COLOR_OK"
  case "$level" in
    WARN) color="$COLOR_WARN" ;;
    FAIL) color="$COLOR_FAIL" ;;
    OPTIONAL) color="$COLOR_OPTIONAL" ;;
    "NOT ENABLED") color="$COLOR_DISABLED" ;;
  esac
  printf '%s${color %s}%s${color} %-11s %s\n' "$LEFT_PAD" "$color" "$STATUS_GLYPH" "$level" "$msg"
  case "$level" in
    WARN|FAIL)
      add_action "$action"
      ;;
  esac
}

section() {
  local title="$1"
  printf '\n%s== %s ==\n' "$LEFT_PAD" "$title"
}

read_kv() {
  local file="$1"
  local key="$2"
  local line
  local val
  [[ -f "$file" ]] || return 1
  line="$(grep -E "^[[:space:]]*${key}=" "$file" | tail -n1 || true)"
  if [[ -z "$line" ]]; then
    printf '%s' ""
    return 0
  fi
  val="${line#*=}"
  val="${val%%#*}"
  val="$(printf '%s' "$val" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/^"//; s/"$//')"
  printf '%s' "$val"
}

read_export() {
  local file="$1"
  local key="$2"
  local line
  local val
  [[ -f "$file" ]] || return 1
  line="$(grep -E "^[[:space:]]*export[[:space:]]+${key}=" "$file" | tail -n1 || true)"
  if [[ -z "$line" ]]; then
    printf '%s' ""
    return 0
  fi
  val="${line#*=}"
  val="${val%%#*}"
  val="$(printf '%s' "$val" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/^"//; s/"$//')"
  printf '%s' "$val"
}

files_match_ignoring_comments() {
  local left="$1"
  local right="$2"
  [[ -f "$left" && -f "$right" ]] || return 1
  diff -q \
    <(sed -E '/^[[:space:]]*#/d; /^[[:space:]]*$/d; s/[[:space:]]+$//' "$left") \
    <(sed -E '/^[[:space:]]*#/d; /^[[:space:]]*$/d; s/[[:space:]]+$//' "$right") \
    >/dev/null 2>&1
}

expand_value() {
  local raw="${1:-}"
  if [[ -z "$raw" ]]; then
    printf '%s' ""
    return 0
  fi
  eval "printf '%s' \"$raw\""
}

compact_path() {
  local path="${1:-}"
  if [[ "$path" == "$HOME/.config/conky/"* ]]; then
    local tail="${path#"$HOME/.config/conky/"}"
    path="~/.../${tail##*/}"
  elif [[ -n "${HOME_DIR:-}" && -n "$path" && "$path" == "$HOME_DIR"* ]]; then
    path="~${path#$HOME_DIR}"
  fi
  printf '%s' "$path"
}

is_float() {
  [[ "${1:-}" =~ ^-?[0-9]+([.][0-9]+)?$ ]]
}

is_true() {
  case "${1,,}" in
    1|true|yes|y|on) return 0 ;;
    *) return 1 ;;
  esac
}

is_icao() {
  [[ "${1:-}" =~ ^[A-Z0-9]{4}$ ]]
}

cache_age() {
  local path="$1"
  [[ -f "$path" ]] || return 1
  if stat --help 2>&1 | grep -qi 'GNU'; then
    local ts
    ts="$(stat -c %Y "$path")"
    printf '%s' "$(( $(date +%s) - ts ))"
  else
    local ts
    ts="$(stat -f %m "$path")"
    printf '%s' "$(( $(date +%s) - ts ))"
  fi
}

check_cmds() {
  local label="$1"
  local hint="$2"
  shift 2
  local missing=()
  local cmd
  for cmd in "$@"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      missing+=("$cmd")
    fi
  done
  if (( ${#missing[@]} > 0 )); then
    say "WARN" "$label missing: ${missing[*]}" "$hint"
    return 1
  fi
  say "OK" "$label found: $*"
  return 0
}

icon_cache_dir() {
  local path="${ICON_CACHE_DIR:-}"
  if [[ -z "$path" ]]; then
    printf '%s' "$CACHE_DIR/icons"
  else
    printf '%s' "$path"
  fi
}

metar_cache_path() {
  local station="$1"
  local cache_path=""
  if [[ -n "${2:-}" ]]; then
    cache_path="$2"
  fi
  if [[ -z "$cache_path" ]]; then
    cache_path="$CACHE_DIR/metar_${station}_raw.txt"
  elif [[ "$cache_path" == *"%s"* ]]; then
    cache_path="$(printf "$cache_path" "$station")"
  fi
  printf '%s' "$cache_path"
}

load_theme_flags() {
  command -v lua >/dev/null 2>&1 || return 0
  local out
  out="$(CONKY_SUITE_DIR="$SUITE_DIR" lua -e '
    local t = dofile(os.getenv("CONKY_SUITE_DIR") .. "/theme.lua")
    local function get(path)
      local v = t
      for seg in string.gmatch(path, "[^%.]+") do
        if type(v) ~= "table" then return nil end
        v = v[seg]
      end
      return v
    end
    local function bool(path, default)
      local v = get(path)
      if v == nil then v = default end
      if v == false then return "0" end
      return "1"
    end
    local function text(path, default)
      local v = get(path)
      if v == nil or v == "" then v = default or "" end
      print(path:gsub("%.", "_") .. "=" .. tostring(v))
    end
    print("weather_metar_enabled=" .. bool("weather.metar.enabled", true))
    print("weather_taf_enabled=" .. bool("weather.taf.enabled", true))
    print("station_model_enabled=" .. bool("station_model.enabled", true))
    print("nexus_array_pfsense_enabled=" .. bool("nexus_array_pfsense.enabled", false))
    print("notes_enabled=" .. bool("notes.enabled", false))
    print("music_enabled=" .. bool("music.enabled", false))
    text("station_model.station", "KMEM")
    text("station_model.cache_path", "")
    text("weather.metar.station", "KMEM")
    text("weather.taf.station", "KMEM")
    text("weather.icon_cache_dir", "")
    text("doctor.status_font", "DejaVu Sans")
    text("doctor.status_size", "12")
    text("doctor.status_glyph", "●")
    text("doctor.padding_left", "0")
    text("doctor.padding_top", "0")
  ' 2>/dev/null || true)"
  while IFS='=' read -r key value; do
    case "$key" in
      weather_metar_enabled) THEME_METAR="$value" ;;
      weather_taf_enabled) THEME_TAF="$value" ;;
      station_model_enabled) THEME_STATION="$value" ;;
      nexus_array_pfsense_enabled) THEME_PFSENSE="$value" ;;
      notes_enabled) THEME_NOTES="$value" ;;
      music_enabled) THEME_MUSIC="$value" ;;
      station_model_station) STATION_MODEL_STATION="$value" ;;
      station_model_cache_path) STATION_MODEL_CACHE_PATH="$value" ;;
      weather_metar_station) METAR_STATION="$value" ;;
      weather_taf_station) TAF_STATION="$value" ;;
      doctor_status_font) DOCTOR_STATUS_FONT="$value" ;;
      doctor_status_size) DOCTOR_STATUS_SIZE="$value" ;;
      doctor_status_glyph) DOCTOR_STATUS_CHAR="$value" ;;
      doctor_padding_left)
        if [[ "$value" =~ ^[0-9]+$ ]] && [[ "$value" -gt 0 ]]; then
          LEFT_PAD="\${goto ${value}}"
        fi
        ;;
      doctor_padding_top)
        if [[ "$value" =~ ^[0-9]+$ ]] && [[ "$value" -gt 0 ]]; then
          TOP_PAD="\${voffset ${value}}"
        fi
        ;;
      weather_icon_cache_dir)
        if [[ -n "$value" ]]; then
          if [[ "$value" = /* ]]; then
            ICON_CACHE_DIR="$value"
          else
            ICON_CACHE_DIR="$CACHE_DIR/$value"
          fi
        fi
        ;;
    esac
  done <<< "$out"
  STATUS_GLYPH='${font '"$DOCTOR_STATUS_FONT"':size='"$DOCTOR_STATUS_SIZE"'}'"$DOCTOR_STATUS_CHAR"'${font}'
}

load_theme_flags
if [[ -n "$LEFT_PAD" ]]; then
  printf '%s%sTRI HUD DOCTOR  %s\n' "$TOP_PAD" "$LEFT_PAD" "$(date '+%Y-%m-%d %H:%M:%S')"
else
  printf '%sTRI HUD DOCTOR  %s\n' "$TOP_PAD" "$(date '+%Y-%m-%d %H:%M:%S')"
fi

section "Basic"
if [[ -d "$SUITE_DIR" ]]; then
  say "OK" "Suite: $(compact_path "$SUITE_DIR")"
else
  say "FAIL" "Suite dir missing" "set CONKY_SUITE_DIR in scripts/conky-env.sh"
fi
if [[ -d "$CONFIG_DIR" ]]; then
  say "OK" "Config: $(compact_path "$CONFIG_DIR")"
else
  say "FAIL" "Config dir missing" "set CONKY_SUITE_DIR so config/ exists"
fi
if [[ -d "$CACHE_DIR" ]]; then
  say "OK" "Cache: $(compact_path "$CACHE_DIR")"
else
  say "WARN" "Cache dir missing: $CACHE_DIR" "set CONKY_CACHE_DIR or create the directory"
fi

section "Layout"
screen_w_env="${CONKY_SCREEN_W:-}"
screen_h_env="${CONKY_SCREEN_H:-}"
if [[ -n "$screen_w_env" && -n "$screen_h_env" ]]; then
  say "OK" "CONKY_SCREEN_W/H (env): ${screen_w_env}x${screen_h_env}"
else
  say "WARN" "CONKY_SCREEN_W/H not set" "run scripts/set-screen-size.sh or set CONKY_SCREEN_W/H in scripts/conky-env.sh"
fi

screen_w_file="$(read_export "$ENV_FILE" "CONKY_SCREEN_W" || true)"
screen_h_file="$(read_export "$ENV_FILE" "CONKY_SCREEN_H" || true)"
if [[ -n "$screen_w_file" && -n "$screen_h_file" ]]; then
  say "OK" "conky-env.sh CONKY_SCREEN_W/H: ${screen_w_file}x${screen_h_file}"
else
  say "WARN" "conky-env.sh missing CONKY_SCREEN_W/H exports" "run scripts/set-screen-size.sh"
fi

if [[ -x "$SCRIPT_DIR/set-screen-size.sh" ]]; then
  helper_out="$("$SCRIPT_DIR/set-screen-size.sh" --dry-run 2>/dev/null || true)"
  helper_w="$(grep -Eo 'CONKY_SCREEN_W=[0-9]+' <<< "$helper_out" | head -n1 | cut -d= -f2 || true)"
  helper_h="$(grep -Eo 'CONKY_SCREEN_H=[0-9]+' <<< "$helper_out" | head -n1 | cut -d= -f2 || true)"
  if [[ -n "$helper_w" && -n "$helper_h" ]]; then
    say "OK" "Helper detected: ${helper_w}x${helper_h}"
  else
    say "WARN" "Helper detection unavailable" "install xrandr or set CONKY_SCREEN_W/H in scripts/conky-env.sh"
  fi
else
  say "WARN" "set-screen-size.sh missing" "restore scripts/set-screen-size.sh"
fi

if [[ -f "$SCREEN_CACHE" ]]; then
  say "OK" "Screen-size cache flag present"
else
  say "WARN" "Screen-size cache flag missing" "start the suite once or run scripts/set-screen-size.sh"
fi

section "Core Config"
OWM_ENV="$CONFIG_DIR/owm.env"
OWM_VARS="$CONFIG_DIR/owm.vars"
OWM_ENV_EXAMPLE="$CONFIG_DIR/owm.env.example"
OWM_VARS_EXAMPLE="$CONFIG_DIR/owm.vars.example"
owm_ok=1
metar_ttl=600

if [[ ! -f "$OWM_ENV" && ! -f "$OWM_VARS" ]]; then
  if [[ -f "$OWM_ENV_EXAMPLE" || -f "$OWM_VARS_EXAMPLE" ]]; then
    say "FAIL" "OpenWeather example files only" "copy config/owm.env.example to config/owm.env and config/owm.vars.example to config/owm.vars"
  else
    say "FAIL" "OpenWeather config files missing" "restore config/owm.env.example and config/owm.vars.example, then copy them to real config files"
  fi
  owm_ok=0
fi

if [[ ! -f "$OWM_ENV" ]]; then
  say "FAIL" "config/owm.env missing" "copy config/owm.env.example to config/owm.env"
  owm_ok=0
elif files_match_ignoring_comments "$OWM_ENV" "$OWM_ENV_EXAMPLE"; then
  say "FAIL" "config/owm.env matches example defaults" "set OWM_API_KEY in config/owm.env"
  owm_ok=0
else
  owm_key="$(read_kv "$OWM_ENV" "OWM_API_KEY" || true)"
  if [[ -z "$owm_key" || "$owm_key" == "YOUR_OPENWEATHER_API_KEY" ]]; then
    say "FAIL" "config/owm.env OWM_API_KEY missing" "copy config/owm.env.example to config/owm.env and set OWM_API_KEY"
    owm_ok=0
  else
    say "OK" "config/owm.env"
  fi
fi

if [[ ! -f "$OWM_VARS" ]]; then
  say "FAIL" "config/owm.vars missing" "copy config/owm.vars.example to config/owm.vars"
  owm_ok=0
elif files_match_ignoring_comments "$OWM_VARS" "$OWM_VARS_EXAMPLE"; then
  say "FAIL" "config/owm.vars matches example defaults" "set LAT and LON in config/owm.vars"
  owm_ok=0
else
  lat="$(read_kv "$OWM_VARS" "LAT" || true)"
  lon="$(read_kv "$OWM_VARS" "LON" || true)"
  metar_ttl_read="$(read_kv "$OWM_VARS" "METAR_TTL" || true)"
  if [[ -n "$metar_ttl_read" && "$metar_ttl_read" =~ ^[0-9]+$ ]]; then
    metar_ttl="$metar_ttl_read"
  fi
  if [[ -z "$lat" || "$lat" == "YOUR_LAT" ]] || ! is_float "$lat"; then
    say "FAIL" "config/owm.vars LAT missing/invalid" "copy config/owm.vars.example to config/owm.vars and set LAT"
    owm_ok=0
  else
    say "OK" "config/owm.vars LAT=$lat"
  fi
  if [[ -z "$lon" || "$lon" == "YOUR_LON" ]] || ! is_float "$lon"; then
    say "FAIL" "config/owm.vars LON missing/invalid" "copy config/owm.vars.example to config/owm.vars and set LON"
    owm_ok=0
  else
    say "OK" "config/owm.vars LON=$lon"
  fi
fi

if [[ "$THEME_STATION" -eq 1 ]]; then
  if is_icao "$STATION_MODEL_STATION"; then
    say "OK" "station_model.station=${STATION_MODEL_STATION}"
  else
    say "WARN" "station_model.station invalid: ${STATION_MODEL_STATION}" "set station_model.station to a 4-character ICAO code in theme.lua"
  fi
fi
if [[ "$THEME_METAR" -eq 1 ]]; then
  if is_icao "$METAR_STATION"; then
    say "OK" "weather.metar.station=${METAR_STATION}"
  else
    say "WARN" "weather.metar.station invalid: ${METAR_STATION}" "set weather.metar.station to a 4-character ICAO code in theme.lua"
  fi
fi
if [[ "$THEME_TAF" -eq 1 ]]; then
  if is_icao "$TAF_STATION"; then
    say "OK" "weather.taf.station=${TAF_STATION}"
  else
    say "WARN" "weather.taf.station invalid: ${TAF_STATION}" "set weather.taf.station to a 4-character ICAO code in theme.lua"
  fi
fi

section "Weather"
check_cmds "Weather deps" "install curl jq" curl jq || true

if [[ "$owm_ok" -eq 1 ]]; then
  if [[ -s "$CACHE_DIR/owm_current.json" ]]; then
    say "OK" "owm_current.json"
  else
    say "WARN" "owm_current.json missing/empty" "run scripts/owm_fetch.sh"
  fi
  if [[ -s "$CACHE_DIR/owm_forecast.json" ]]; then
    say "OK" "owm_forecast.json"
  else
    say "WARN" "owm_forecast.json missing/empty" "run scripts/owm_fetch.sh"
  fi
  if [[ -d "$(icon_cache_dir)" ]]; then
    say "OK" "Icon cache: $(compact_path "$(icon_cache_dir)")"
  else
    say "WARN" "Icon cache missing: $(compact_path "$(icon_cache_dir)")" "run scripts/owm_fc_icons.sh"
  fi
  if [[ -s "$(icon_cache_dir)/current.png" ]]; then
    say "OK" "current weather icon"
  else
    say "WARN" "current weather icon missing" "run scripts/owm_current_icon.sh"
  fi
else
  say "WARN" "Weather config incomplete" "fix the Core Config section first"
fi

section "Aviation"
if [[ -x "$SCRIPT_DIR/metar.sh" && -x "$SCRIPT_DIR/metar_ob.sh" ]]; then
  say "OK" "METAR scripts present"
else
  say "WARN" "METAR scripts missing" "restore scripts/metar.sh and scripts/metar_ob.sh"
fi

declare -a metar_checks=()
if [[ "$THEME_STATION" -eq 1 && "$STATION_MODEL_STATION" != "" ]]; then
  metar_checks+=("${STATION_MODEL_STATION}|$(metar_cache_path "$STATION_MODEL_STATION" "${STATION_MODEL_CACHE_PATH:-}")")
fi
if [[ "$THEME_METAR" -eq 1 && "$METAR_STATION" != "" ]]; then
  metar_path="$(metar_cache_path "$METAR_STATION")"
  pair="${METAR_STATION}|${metar_path}"
  found_pair=0
  for existing in "${metar_checks[@]}"; do
    [[ "$existing" == "$pair" ]] && found_pair=1
  done
  [[ "$found_pair" -eq 0 ]] && metar_checks+=("$pair")
fi

if (( ${#metar_checks[@]} == 0 )); then
  say "OPTIONAL" "METAR disabled in theme.lua"
else
  for entry in "${metar_checks[@]}"; do
    station="${entry%%|*}"
    cache_path="${entry#*|}"
    if [[ -s "$cache_path" ]]; then
      age="$(cache_age "$cache_path" || true)"
      if [[ -n "${age:-}" && "$age" =~ ^[0-9]+$ && "$age" -le "$metar_ttl" ]]; then
        say "OK" "METAR cache present: ${station}"
      else
        say "WARN" "METAR cache stale: ${station}" "run scripts/metar.sh ${station}"
      fi
    else
      say "WARN" "METAR cache missing: ${station}" "run scripts/metar.sh ${station}"
    fi
  done
fi

if [[ "$THEME_TAF" -eq 0 ]]; then
  say "OPTIONAL" "TAF disabled in theme.lua"
else
  if [[ -x "$SCRIPT_DIR/taf_wrap.sh" ]]; then
    say "OK" "TAF script present"
    say "OK" "TAF uses live fetch (no cache file)"
  else
    say "WARN" "TAF script missing" "restore scripts/taf_wrap.sh"
  fi
fi

section "Derived Caches"
seasonal_cache="$CACHE_DIR/seasonal.vars"
if [[ -f "$OWM_VARS" ]]; then
  seasonal_override="$(read_kv "$OWM_VARS" "SEASONAL_CACHE" || true)"
  if [[ -n "$seasonal_override" ]]; then
    seasonal_cache="$(expand_value "$seasonal_override")"
  fi
fi

if [[ -s "$seasonal_cache" ]]; then
  say "OK" "seasonal cache: $(compact_path "$seasonal_cache")"
else
  say "WARN" "seasonal cache missing/empty" "run scripts/seasonal_update.py"
fi
if [[ -s "$CACHE_DIR/sky.vars" ]]; then
  say "OK" "sky.vars"
else
  say "WARN" "sky.vars missing/empty" "run scripts/sky_update.py"
fi
if [[ -s "$CACHE_DIR/owm_air.json" ]]; then
  say "OK" "owm_air.json"
else
  say "WARN" "owm_air.json missing/empty" "run scripts/owm_air_fetch.sh"
fi
if [[ -s "$CACHE_DIR/owm_solar.json" ]]; then
  say "OK" "owm_solar.json"
else
  say "WARN" "owm_solar.json missing/empty" "run scripts/solar_fetch.sh"
fi

section "Fonts"
base_font_files=(
  "$SUITE_DIR/fonts/Orbitron/Orbitron-VariableFont_wght.ttf"
  "$SUITE_DIR/fonts/Rajdhani/Rajdhani-Regular.ttf"
  "$SUITE_DIR/fonts/Exo_2/Exo2-VariableFont_wght.ttf"
  "$SUITE_DIR/fonts/ocr-a/OCRA.ttf"
  "$SUITE_DIR/fonts/gtex62-wx-symbols.ttf"
)
missing_font_files=()
for font_file in "${base_font_files[@]}"; do
  [[ -f "$font_file" ]] || missing_font_files+=("$(basename "$font_file")")
done
if (( ${#missing_font_files[@]} > 0 )); then
  say "WARN" "Bundled font files missing: ${missing_font_files[*]}" "restore the fonts/ directory"
else
  say "OK" "Bundled font files present"
fi

if ! command -v fc-list >/dev/null 2>&1; then
  say "WARN" "fc-list missing" "install fontconfig"
else
  fc_families="$(fc-list : family 2>/dev/null || true)"
  installed_missing=()
  grep -qi "Orbitron" <<< "$fc_families" || installed_missing+=("Orbitron")
  grep -qi "Rajdhani" <<< "$fc_families" || installed_missing+=("Rajdhani")
  grep -qi "Exo 2" <<< "$fc_families" || installed_missing+=("Exo 2")
  grep -Eqi "OCRA|OCR A" <<< "$fc_families" || installed_missing+=("OCRA")
  grep -qi "WX Symbols" <<< "$fc_families" || installed_missing+=("WX Symbols")
  if (( ${#installed_missing[@]} > 0 )); then
    say "WARN" "Installed fonts missing: ${installed_missing[*]}" "install bundled fonts and run fc-cache -r"
  else
    say "OK" "Required font families installed"
  fi
fi

section "Optional Features"
if [[ "$THEME_NOTES" -eq 1 ]]; then
  if [[ -f "$SUITE_DIR/widgets/notes.conky.conf" || -f "$SUITE_DIR/lua/widgets/notes.lua" ]]; then
    say "OPTIONAL" "Notes enabled"
  else
    say "WARN" "Notes enabled but feature files are missing" "add notes widget files or disable notes in theme.lua"
  fi
else
  say "NOT ENABLED" "Notes"
fi

if [[ "$THEME_MUSIC" -eq 1 ]]; then
  if [[ -f "$SUITE_DIR/widgets/music.conky.conf" || -f "$SUITE_DIR/lua/widgets/music.lua" ]]; then
    check_cmds "Music deps" "install playerctl pulseaudio-utils" playerctl pactl || true
    if [[ -f "$CONFIG_DIR/lyrics.vars" ]]; then
      say "OK" "config/lyrics.vars"
    else
      say "WARN" "config/lyrics.vars missing" "copy config/lyrics.vars.example to config/lyrics.vars"
    fi
  else
    say "WARN" "Music/Lyrics enabled but feature files are missing" "add music widget files or disable music in theme.lua"
  fi
else
  say "NOT ENABLED" "Music/Lyrics"
fi

section "Infrastructure"
pfsense_env="$CONFIG_DIR/pfsense.env"
pfsense_vars="$CONFIG_DIR/pfsense.vars"
pfsense_env_example="$CONFIG_DIR/pfsense.env.example"
pfsense_vars_example="$CONFIG_DIR/pfsense.vars.example"
pfsense_enabled="false"
pfsense_target="pf"
if [[ -f "$pfsense_env" ]]; then
  pfsense_enabled="$(read_kv "$pfsense_env" "PFSENSE_ENABLE" || true)"
  pfsense_target="$(read_kv "$pfsense_env" "PFSENSE_SSH_TARGET" || true)"
fi
[[ -z "$pfsense_target" ]] && pfsense_target="pf"

if [[ "$THEME_PFSENSE" -eq 0 ]]; then
  say "OPTIONAL" "pfSense disabled in theme.lua"
elif [[ ! -f "$pfsense_env" && ! -f "$pfsense_vars" ]]; then
  if [[ -f "$pfsense_env_example" || -f "$pfsense_vars_example" ]]; then
    say "OPTIONAL" "pfSense example files only"
    if [[ -f "$pfsense_env_example" ]]; then
      say "WARN" "config/pfsense.env missing" "copy config/pfsense.env.example to config/pfsense.env"
    fi
    if [[ -f "$pfsense_vars_example" ]]; then
      say "WARN" "config/pfsense.vars missing" "copy config/pfsense.vars.example to config/pfsense.vars"
    fi
  else
    say "WARN" "pfSense config files missing" "restore config/pfsense.env.example and config/pfsense.vars.example, then copy them to real config files"
  fi
elif [[ ! -f "$pfsense_env" ]]; then
  say "WARN" "config/pfsense.env missing" "copy config/pfsense.env.example to config/pfsense.env"
elif [[ ! -f "$pfsense_vars" ]]; then
  say "WARN" "config/pfsense.vars missing" "copy config/pfsense.vars.example to config/pfsense.vars"
elif ! is_true "$pfsense_enabled"; then
  say "OPTIONAL" "pfSense disabled in config/pfsense.env"
else
  say "OPTIONAL" "pfSense enabled"

  if files_match_ignoring_comments "$pfsense_env" "$pfsense_env_example"; then
    say "OK" "config/pfsense.env (matches example defaults)"
  else
    say "OK" "config/pfsense.env"
  fi

  if files_match_ignoring_comments "$pfsense_vars" "$pfsense_vars_example"; then
    say "OK" "config/pfsense.vars (matches example defaults)"
  else
    say "OK" "config/pfsense.vars"
  fi

  if ! command -v ssh >/dev/null 2>&1; then
    say "WARN" "ssh missing" "install openssh-client"
  else
    say "OK" "ssh found"
  fi

  if [[ -x "$SCRIPT_DIR/pfsense_ssh_gate.sh" ]]; then
    gate_status="$("$SCRIPT_DIR/pfsense_ssh_gate.sh" status 2>/dev/null || echo "UNKNOWN")"
    if [[ "$gate_status" == OK* ]]; then
      say "OK" "pfsense_ssh_gate: OK"
    else
      say "WARN" "pfsense_ssh_gate: $gate_status" "wait or run scripts/pfsense_ssh_gate.sh reset"
    fi
  else
    say "WARN" "pfsense_ssh_gate.sh missing" "restore scripts/pfsense_ssh_gate.sh"
  fi

  if [[ -s "$CACHE_DIR/pfsense_current.json" ]]; then
    say "OK" "pfsense_current.json"
  else
    say "WARN" "pfsense_current.json missing/empty" "run scripts/pfsense_fetch.sh"
  fi

  host_found=0
  if command -v ssh >/dev/null 2>&1; then
    host_name="$(ssh -G "$pfsense_target" 2>/dev/null | awk '$1=="hostname"{print $2; exit}')"
    if [[ -n "$host_name" && "$host_name" != "$pfsense_target" ]]; then
      host_found=1
    fi
  fi
  if [[ "$host_found" -eq 1 ]]; then
    say "OK" "SSH host alias '${pfsense_target}' found"
  else
    say "WARN" "SSH host alias '${pfsense_target}' not found" "add Host ${pfsense_target} to ~/.ssh/config or an included file"
  fi

  if [[ -x "$SCRIPT_DIR/pfsense_ssh_gate.sh" && "$host_found" -eq 1 ]] && command -v ssh >/dev/null 2>&1; then
    if "$SCRIPT_DIR/pfsense_ssh_gate.sh" allow; then
      now="$(date +%s)"
      last=0
      if [[ -f "$SSH_LAST_FILE" ]]; then
        last="$(cat "$SSH_LAST_FILE" 2>/dev/null || echo 0)"
      fi
      if [[ $((now - last)) -ge "$DOCTOR_SSH_TTL" ]]; then
        if ssh -o BatchMode=yes -o ConnectTimeout=5 -o ConnectionAttempts=1 \
          -o ServerAliveInterval=5 -o ServerAliveCountMax=1 -o LogLevel=ERROR \
          "$pfsense_target" "true" >/dev/null 2>&1; then
          say "OK" "pfSense SSH probe OK"
        else
          say "WARN" "pfSense SSH probe failed" "verify ssh access to Host ${pfsense_target}"
        fi
        mkdir -p "$(dirname "$SSH_LAST_FILE")"
        printf '%s\n' "$now" > "$SSH_LAST_FILE"
      else
        say "OK" "pfSense SSH probe skipped (recent)"
      fi
    else
      say "WARN" "pfSense SSH probe skipped (gate tripped)" "wait or run scripts/pfsense_ssh_gate.sh reset"
    fi
  fi
fi

if (( ${#ACTIONS[@]} > 0 )); then
  section "Actions"
  for action in "${ACTIONS[@]}"; do
    printf '%s - %s\n' "$LEFT_PAD" "$action"
  done
fi
