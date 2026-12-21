#!/usr/bin/env bash
set -euo pipefail
rm -rf dist
mkdir -p dist
cp -r public/* dist/
echo "PASS build.sh — dist/ ready for static HTTPS hosting."
