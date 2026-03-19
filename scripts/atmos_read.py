#!/usr/bin/env python3
import json
import os

AIR_FILE = os.path.expanduser("~/.cache/conky/owm_air.json")

with open(AIR_FILE, "r", encoding="utf-8") as f:
    j = json.load(f)

c = j["list"][0]["components"]
aqi = j["list"][0]["main"]["aqi"]

data = {
    "pm25": c["pm2_5"],
    "pm10": c["pm10"],
    "o3": c["o3"],
    "no2": c["no2"],
    "so2": c["so2"],
    "co": c["co"],
    "nh3": c["nh3"],
    "aqi": aqi,
}

print(json.dumps(data))
