#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="$SCRIPT_DIR/solar_derive.py"

# This script assumes weather data already exists in:
#   ~/.cache/conky/owm_current.json
#   ~/.cache/conky/owm_onecall.json
#
# If One Call is not already being fetched, add it to the weather pipeline first.
python3 "$PY" >/dev/null
