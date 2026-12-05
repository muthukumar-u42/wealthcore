#!/usr/bin/env bash
# SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
# Linux equivalent of scripts/java-up.bat
set -euo pipefail; cd "$(dirname "$0")/../../java"
mvn -q -B -DskipTests package
exec java -jar stored-procedure-wrappers/wc-sp-ord/target/wc-sp-ord-2.0.0-SNAPSHOT.jar
