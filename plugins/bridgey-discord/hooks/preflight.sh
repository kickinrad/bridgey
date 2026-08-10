#!/usr/bin/env bash
# ABOUTME: Read-only SessionStart preflight for the bridgey Discord adapter.
# ABOUTME: Reports missing runtime prerequisites and local health without repairing them.

set -euo pipefail

app_root="${BRIDGEY_DISCORD_APP_ROOT:-${HOME}/projects/markets/bridgey/apps/discord-bot}"
health_url="${BRIDGEY_DISCORD_HEALTH_URL:-http://127.0.0.1:8094/health}"
issues=()

if [[ ! -d "$app_root" ]]; then
  issues+=("app not found at $app_root")
else
  [[ -d "$app_root/node_modules/discord.js" ]] ||
    issues+=("dependencies missing; run npm install --omit=dev --prefix \"$app_root\"")
  [[ -f "$app_root/dist/bot.js" ]] ||
    issues+=("bundle missing; run npm run build --prefix \"$app_root\"")
fi

if ! curl -fsS --max-time 5 "$health_url" >/dev/null 2>&1; then
  issues+=("bot health endpoint is not responding at $health_url")
fi

(( ${#issues[@]} == 0 )) && exit 0

printf 'bridgey-discord preflight: %s\n' "$(IFS='; '; echo "${issues[*]}")"
