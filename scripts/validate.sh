#!/usr/bin/env bash
set -euo pipefail
for f in public/index.html public/style.css public/dsp.js public/app.js tests/dsp.test.mjs; do
  [[ -s "$f" ]] || { echo "MISSING/EMPTY: $f"; exit 1; }
done
node --check public/dsp.js
node --check public/app.js
node --check tests/dsp.test.mjs
echo "PASS validate.sh — all JS modules parsed and required assets present."
