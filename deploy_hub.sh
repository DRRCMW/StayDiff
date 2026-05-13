#!/bin/bash
# ─────────────────────────────────────────────────────────
# Diff Works Team Hub — Deploy to GitHub → Vercel
# Works on macOS and Linux
# Usage: bash deploy.sh YOUR_GITHUB_TOKEN
# ─────────────────────────────────────────────────────────
set -e

TOKEN="$1"
OWNER="DRRCMW"
REPO="mercedes-akira-digital"
BASE="diffworks-hub"
COMMIT="Deploy: Diff Works Team Hub v1.1"

if [ -z "$TOKEN" ]; then
  echo "❌  Usage: bash deploy.sh YOUR_GITHUB_TOKEN"
  echo "    github.com/settings/tokens → New → repo scope"
  exit 1
fi

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Cross-platform base64 with no line breaks
b64() {
  if base64 --version 2>&1 | grep -q GNU; then
    base64 -w 0 "$1"          # Linux GNU coreutils
  else
    base64 -i "$1" | tr -d '\n'   # macOS
  fi
}

push_file() {
  local FPATH="$1"
  local FLOCAL="$2"

  echo "  📤  $FPATH"
  local CONTENT
  CONTENT=$(b64 "$FLOCAL")

  # Get existing SHA if file exists
  local RESP CODE SHA
  RESP=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: token $TOKEN" \
    -H "Accept: application/vnd.github.v3+json" \
    "https://api.github.com/repos/$OWNER/$REPO/contents/$FPATH")
  CODE=$(echo "$RESP" | tail -1)
  SHA=$(echo "$RESP" | head -n -1 | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('sha',''))" 2>/dev/null || echo "")

  # Build JSON payload via Python to avoid quoting/escaping issues
  local PAYLOAD
  PAYLOAD=$(python3 - << PYEOF
import json
data = {"message": "$COMMIT", "content": "$CONTENT"}
if "$SHA":
    data["sha"] = "$SHA"
print(json.dumps(data))
PYEOF
)

  local PUSH PCODE PERR
  PUSH=$(curl -s -w "\n%{http_code}" -X PUT \
    -H "Authorization: token $TOKEN" \
    -H "Accept: application/vnd.github.v3+json" \
    -H "Content-Type: application/json" \
    "https://api.github.com/repos/$OWNER/$REPO/contents/$FPATH" \
    -d "$PAYLOAD")
  PCODE=$(echo "$PUSH" | tail -1)
  PERR=$(echo "$PUSH" | head -n -1 | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('message',''))" 2>/dev/null || echo "")

  if [ "$PCODE" = "200" ] || [ "$PCODE" = "201" ]; then
    echo "      ✅  OK (HTTP $PCODE)"
  else
    echo "      ❌  FAILED (HTTP $PCODE) — $PERR"
    exit 1
  fi
}

echo ""
echo "🚀  Diff Works Team Hub → GitHub → Vercel"
echo "    Repo: $OWNER/$REPO"
echo "    Path: $BASE/"
echo ""

push_file "$BASE/index.html"  "$DIR/index.html"
push_file "$BASE/api/chat.js" "$DIR/api/chat.js"
push_file "$BASE/vercel.json" "$DIR/vercel.json"

echo ""
echo "✅  All 3 files pushed successfully!"
echo ""
echo "⚡  Vercel is auto-deploying now (~30 sec)..."
echo ""
echo "🌐  Live at:"
echo "    https://mercedes-akira-digital.vercel.app/diffworks-hub/"
