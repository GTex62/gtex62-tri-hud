#!/usr/bin/env python3
import json
import os

SOLAR_FILE = os.path.expanduser("~/.cache/conky/owm_solar.json")

with open(SOLAR_FILE, "r", encoding="utf-8") as f:
    j = json.load(f)

print(json.dumps(j))
