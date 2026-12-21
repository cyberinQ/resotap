#!/usr/bin/env bash
set -euo pipefail
if ! command -v gh >/dev/null 2>&1; then
  echo "Install GitHub CLI (brew install gh) first."
  exit 1
fi
git add .
git commit -m "ResoTap Phase 1 web app scaffold" || true
if ! git remote get-url origin >/dev/null 2>&1; then
  gh repo create resotap --public --source=. --remote=origin --push
else
  git push -u origin main || git push -u origin master
fi
echo "Enable GitHub Pages in repo Settings -> Pages -> Deploy from branch (main / root or /docs)."
echo "For iPhone mic testing over HTTPS immediately, run: cloudflared tunnel --url http://localhost:8080"
