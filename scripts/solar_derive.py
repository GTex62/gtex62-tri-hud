#!/usr/bin/env python3
import json
import math
import os
import time
from datetime import datetime, timezone

CACHE_DIR = os.path.expanduser("~/.cache/conky")
CURRENT_FILE = os.path.join(CACHE_DIR, "owm_current.json")
SOLAR_FILE = os.path.join(CACHE_DIR, "owm_solar.json")

def read_owm_units():
    suite_dir = os.getenv("CONKY_SUITE_DIR") or os.path.expanduser("~/.config/conky/gtex62-tri-hud")
    vars_path = os.path.join(suite_dir, "config", "owm.vars")
    units = os.getenv("UNITS")
    if units:
        return units.strip().lower()
    if not os.path.exists(vars_path):
        return ""
    try:
        with open(vars_path, "r", encoding="utf-8") as f:
            for raw in f:
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("UNITS="):
                    _, val = line.split("=", 1)
                    return val.strip().strip('"').strip("'").lower()
    except Exception:
        return ""
    return ""

def clamp(v, lo, hi):
    return max(lo, min(hi, v))

def load_json(path):
    if not os.path.exists(path):
        return None
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)

def get_nested(d, *keys, default=None):
    cur = d
    for k in keys:
        if cur is None:
            return default
        if isinstance(cur, list):
            try:
                cur = cur[k]
            except Exception:
                return default
        elif isinstance(cur, dict):
            cur = cur.get(k)
        else:
            return default
    return cur if cur is not None else default

current = load_json(CURRENT_FILE) or {}

lat = get_nested(current, "coord", "lat", default=0.0)
lon = get_nested(current, "coord", "lon", default=0.0)

now_ts = int(get_nested(current, "dt", default=time.time()))

sunrise = get_nested(current, "sys", "sunrise", default=None)
sunset = get_nested(current, "sys", "sunset", default=None)

clouds = get_nested(current, "clouds", "all", default=0.0)

temp_k = get_nested(current, "main", "temp", default=None)
if temp_k is not None:
    units = read_owm_units()
    if units == "imperial":
        temp_c = (temp_k - 32.0) * (5.0 / 9.0)
    elif units == "metric":
        temp_c = temp_k
    else:
        temp_c = temp_k - 273.15
else:
    temp_c = 20.0

# Sun progress proxy:
# 0 at night, rises to 1 around solar noon, back to 0 at sunset.
if sunrise and sunset and sunset > sunrise:
    if now_ts < sunrise or now_ts > sunset:
        sun_factor = 0.0
    else:
        day_progress = (now_ts - sunrise) / (sunset - sunrise)
        sun_factor = math.sin(math.pi * day_progress)
else:
    # Fallback if sunrise/sunset unavailable
    sun_factor = 0.5

cloud_factor = 1.0 - clamp(float(clouds) / 100.0, 0.0, 1.0)

# ------------------------------------------------------------
# Derived channels
# ------------------------------------------------------------
# UV: derived from sun factor, normalized to 0..11
uv_raw = 11.0 * sun_factor
uv_norm = clamp(uv_raw / 11.0, 0.0, 1.0)

# CL: direct cloud cover, 0..100
cl_raw = float(clouds or 0.0)
cl_norm = clamp(cl_raw / 100.0, 0.0, 1.0)

# VI: visible brightness proxy
vi_raw = 100.0 * sun_factor * cloud_factor
vi_norm = clamp(vi_raw / 100.0, 0.0, 1.0)

# RAD: total solar radiation proxy
rad_raw = 1000.0 * sun_factor * cloud_factor   # proxy W/m^2
rad_norm = clamp(rad_raw / 1000.0, 0.0, 1.0)

# IR: infrared heat-energy proxy
# Driven by sun loading plus ambient temperature contribution.
temp_term = clamp((float(temp_c) - 5.0) / 35.0, 0.0, 1.0)
ir_raw = 100.0 * (0.65 * sun_factor * cloud_factor + 0.35 * temp_term)
ir_norm = clamp(ir_raw / 100.0, 0.0, 1.0)

# Save both raw values and normalized values for the widget layer.
out = {
    "source": "openweather-derived",
    "timestamp": now_ts,
    "labels": ["UV", "VI", "IR", "CL", "RAD"],
    "values": {
        "UV": round(uv_raw, 2),     # UV index
        "VI": round(vi_raw, 2),     # brightness proxy, 0..100
        "IR": round(ir_raw, 2),     # heat-energy proxy, 0..100
        "CL": round(cl_raw, 2),     # cloud cover %
        "RAD": round(rad_raw, 2)    # radiation proxy, ~0..1000 W/m^2
    },
    "norm": {
        "UV": round(uv_norm, 4),
        "VI": round(vi_norm, 4),
        "IR": round(ir_norm, 4),
        "CL": round(cl_norm, 4),
        "RAD": round(rad_norm, 4)
    },
    "meta": {
        "lat": lat,
        "lon": lon,
        "sunrise": sunrise,
        "sunset": sunset,
        "clouds": clouds,
        "temp_c": round(float(temp_c), 2)
    }
}

os.makedirs(CACHE_DIR, exist_ok=True)
with open(SOLAR_FILE, "w", encoding="utf-8") as f:
    json.dump(out, f, separators=(",", ":"))

print(json.dumps(out))
