#!/usr/bin/env bash
# SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
# Linux equivalent of scripts/eod.bat
set -euo pipefail; cd "$(dirname "$0")/../.."
BD="${1:-$(python3 runtime/wcrun.py bdate)}"
exec python3 runtime/wcrun.py days "$BD" "$BD"
