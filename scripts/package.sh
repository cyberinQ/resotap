#!/usr/bin/env bash
set -euo pipefail
bash scripts/build.sh
tar -czf resotap-phase1.tar.gz -C dist .
echo "PASS package.sh — created resotap-phase1.tar.gz"
