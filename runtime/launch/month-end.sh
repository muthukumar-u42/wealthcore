#!/usr/bin/env bash
# SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
# Linux equivalent of scripts/month-end.bat
set -euo pipefail; cd "$(dirname "$0")/../.."
exec python3 runtime/wcrun.py days "$(python3 runtime/wcrun.py bdate)" "${1:-20260331}"
