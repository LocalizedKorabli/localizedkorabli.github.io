#!/bin/bash
# fetch-assets.sh - Fetches metadatas while building.

set -euo pipefail

MAX_RETRIES=4
RETRY_DELAY=2

validate_json() {
  local file="$1"
  if command -v jq >/dev/null 2>&1; then
    jq -e 'type == "object" or type == "array"' "$file" >/dev/null 2>&1
  elif command -v node >/dev/null 2>&1; then
    node -e 'const fs = require("fs"); const data = JSON.parse(fs.readFileSync(process.argv[1], "utf8")); if (data === null || typeof data !== "object") process.exit(1);' "$file" >/dev/null 2>&1
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json, sys; data = json.load(open(sys.argv[1], encoding="utf-8")); sys.exit(0 if isinstance(data, (dict, list)) else 1)' "$file" >/dev/null 2>&1
  elif command -v python >/dev/null 2>&1; then
    python -c 'import json, sys; data = json.load(open(sys.argv[1], encoding="utf-8")); sys.exit(0 if isinstance(data, (dict, list)) else 1)' "$file" >/dev/null 2>&1
  else
    echo "  ❌ No JSON validator found (jq, node, or python required)" >&2
    return 1
  fi
}

fetch_json() {
  local dest="$1"
  local url="$2"
  local target="docs/public/$dest"
  local tmp="${target}.tmp"

  mkdir -p "$(dirname "$target")"

  local attempt=1
  while [ "$attempt" -le "$MAX_RETRIES" ]; do
    rm -f "$tmp"
    if curl -fsSL --connect-timeout 15 --max-time 60 -o "$tmp" "$url"; then
      if validate_json "$tmp"; then
        mv "$tmp" "$target"
        echo "  ✅ $dest"
        return 0
      else
        echo "  ⚠️  Attempt $attempt/$MAX_RETRIES failed for $dest: response is not valid JSON ($url)" >&2
      fi
    else
      echo "  ⚠️  Attempt $attempt/$MAX_RETRIES failed for $dest: HTTP/network error ($url)" >&2
    fi

    rm -f "$tmp"
    if [ "$attempt" -lt "$MAX_RETRIES" ]; then
      local sleep_secs=$((RETRY_DELAY * attempt))
      echo "     Retrying in ${sleep_secs}s..." >&2
      sleep "$sleep_secs"
    fi
    attempt=$((attempt + 1))
  done

  echo "  ❌ Failed to fetch valid JSON for $dest after $MAX_RETRIES attempts: $url" >&2
  return 1
}

echo "📦 Fetching artifact metadata..."

fetch_json "metadata/lateral/metadata.json" \
  "https://raw.githubusercontent.com/LocalizedKorabli/LK-Lateral/main/metadata.json"

fetch_json "metadata/tomatoradar/metadata.json" \
  "https://raw.githubusercontent.com/OpenKorabli/TomatoRadar/main/metadata.json"

fetch_json "metadata/derivercrabify/metadata.json" \
  "https://raw.githubusercontent.com/LocalizedKorabli/Derivercrabify/main/metadata.json"

fetch_json "metadata/lgc/l10n.json" \
  "https://raw.githubusercontent.com/LocalizedKorabli/LestaGameCenterL10n/main/metadata/l10n.json"

fetch_json "metadata/most/l10n.json" \
  "https://raw.githubusercontent.com/LocalizedKorabli/most-korabli-l10n/main/metadata/l10n.json"

fetch_json "metadata/fonts/metadata.json" \
  "https://raw.githubusercontent.com/LocalizedKorabli/MKFonts/main/metadata.json"

# To add a new file:
# fetch_json "metadata/ships/summary.json" \
#   "https://raw.githubusercontent.com/xxx/ships-repo/main/summary.json"

echo "✅ All metadata fetched"
