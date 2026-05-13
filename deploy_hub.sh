#!/bin/bash
# ─────────────────────────────────────────────────────
# Diff Works Team Hub → GitHub → Vercel
# Usage: bash deploy.sh YOUR_GITHUB_TOKEN
# ─────────────────────────────────────────────────────
set -e

TOKEN="$1"
OWNER="DRRCMW"
REPO="mercedes-akira-digital"
BASE="diffworks-hub"
COMMIT_MSG="Deploy: Diff Works Team Hub v1"

if [ -z "$TOKEN" ]; then
  echo "❌  Usage: bash deploy.sh YOUR_GITHUB_TOKEN"
  echo ""
  echo "   github.com/settings/tokens → New token → repo scope"
  exit 1
fi

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

push_file() {
  local FPATH="$1"
  local FLOCAL="$2"
  local CONTENT=$(base64 -w 0 "$FLOCAL" 2>/dev/null || base64 "$FLOCAL")

  local RESP=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: token $TOKEN" \
    -H "Accept: application/vnd.github.v3+json" \
    "https://api.github.com/repos/$OWNER/$REPO/contents/$FPATH")
  local CODE=$(echo "$RESP" | tail -1)
  local SHA=$(echo "$RESP" | head -n -1 | grep '"sha"' | head -1 | sed 's/.*"sha": *"\([^"]*\)".*/\1/')

  local PAYLOAD
  if [ "$CODE" = "200" ] && [ -n "$SHA" ]; then
    PAYLOAD="{\"message\":\"$COMMIT_MSG\",\"content\":\"$CONTENT\",\"sha\":\"$SHA\"}"
  else
    PAYLOAD="{\"message\":\"$COMMIT_MSG\",\"content\":\"$CONTENT\"}"
  fi

  local PUSH=$(curl -s -w "\n%{http_code}" -X PUT \
    -H "Authorization: token $TOKEN" \
    -H "Accept: application/vnd.github.v3+json" \
    -H "Content-Type: application/json" \
    "https://api.github.com/repos/$OWNER/$REPO/contents/$FPATH" \
    -d "$PAYLOAD")
  local PCODE=$(echo "$PUSH" | tail -1)

  if [ "$PCODE" = "200" ] || [ "$PCODE" = "201" ]; then
    echo "  ✅  $FPATH"
  else
    echo "  ❌  $FPATH (HTTP $PCODE)"
    echo "$PUSH" | head -n -1 | grep '"message"' | head -2
  fi
}

echo "🚀  Pushing Diff Works Team Hub to $OWNER/$REPO..."
echo ""

push_file "$BASE/index.html"   "$DIR/index.html"
push_file "$BASE/api/chat.js"  "$DIR/api/chat.js"
push_file "$BASE/vercel.json"  "$DIR/vercel.json"

echo ""
echo "✅  All files pushed!"
echo ""
echo "⚡  Next: Add env var in Vercel dashboard:"
echo "    ANTHROPIC_API_KEY = sk-ant-..."
echo ""
echo "🌐  Live at: https://mercedes-akira-digital.vercel.app/diffworks-hub/"
