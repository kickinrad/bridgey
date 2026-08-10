#!/usr/bin/env bash
# ABOUTME: Contract checks for the read-only bridgey-discord SessionStart preflight.

set -euo pipefail

plugin_root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
preflight="$plugin_root/hooks/preflight.sh"
test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT

mkdir -p "$test_root/app/dist" "$test_root/app/node_modules/discord.js" "$test_root/bin"
touch "$test_root/app/dist/bot.js"

cat >"$test_root/bin/curl" <<'EOF'
#!/usr/bin/env bash
exit "${FAKE_CURL_EXIT:-0}"
EOF
cat >"$test_root/bin/npm" <<'EOF'
#!/usr/bin/env bash
touch "${FAKE_NPM_MARKER:?}"
exit 99
EOF
chmod +x "$test_root/bin/curl"
chmod +x "$test_root/bin/npm"

output=$(
  PATH="$test_root/bin:$PATH" \
  FAKE_NPM_MARKER="$test_root/npm-called" \
  BRIDGEY_DISCORD_APP_ROOT="$test_root/app" \
  "$preflight"
)
[[ -z "$output" ]]
[[ ! -e "$test_root/npm-called" ]]

rm -rf "$test_root/app/node_modules/discord.js" "$test_root/app/dist/bot.js"
output=$(
  PATH="$test_root/bin:$PATH" \
  FAKE_CURL_EXIT=1 \
  FAKE_NPM_MARKER="$test_root/npm-called" \
  BRIDGEY_DISCORD_APP_ROOT="$test_root/app" \
  "$preflight"
)
[[ "$output" == *"dependencies missing"* ]]
[[ "$output" == *"bundle missing"* ]]
[[ "$output" == *"health endpoint is not responding"* ]]
[[ ! -e "$test_root/npm-called" ]]

printf '%s\n' 'bridgey-discord preflight contract: PASS'
