#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

echo "[scan] repository: $ROOT_DIR"
echo "[scan] searching for common secret patterns..."

PATTERN='(OPENAI_API_KEY|ANTHROPIC_API_KEY|TELEGRAM_BOT|xoxb-|AIza|ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,}|BEGIN PRIVATE KEY)'

if rg -n --hidden \
  --glob '!.git/*' \
  --glob '!scripts/security/scan-secrets.sh' \
  --glob '!Claude Code/*' \
  --glob '!STAR OFFICE/*' \
  "$PATTERN" .; then
  echo "[scan] potential secrets found. review required."
  exit 1
fi

echo "[scan] no secret patterns detected."
