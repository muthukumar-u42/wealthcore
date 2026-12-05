#!/usr/bin/env bash
# SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
# Linux equivalent of scripts/reset-data.bat
set -euo pipefail; cd "$(dirname "$0")/../.."
python3 runtime/wcbuild.py all
rm -rf work
python3 runtime/wcrun.py init --bdate 20260316
if [ "${WC_RESET_PG:-0}" = 1 ]; then bash database/postgres/setup.sh; fi
