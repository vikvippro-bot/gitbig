#!/usr/bin/env bash
# Smoke test for gitbig. Builds a throwaway repo with a big blob, verifies
# gitbig reports it, and checks the edge cases. Nothing here touches real data.
set -u
TOOL="$(cd "$(dirname "$0")" && pwd)/gitbig"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
nok=0
nbad=0
ok()  { echo "  ok   - $1"; nok=$((nok+1)); }
bad() { echo "  FAIL - $1"; nbad=$((nbad+1)); }

# --- build a repo with a big committed blob -------------------------------
cd "$TMP" || exit 2
git init -q repo && cd repo
git config user.email t@t && git config user.name t
head -c 3000000 /dev/urandom > bigblob.bin
git add bigblob.bin && git commit -qm "add big blob"
# truly dangling blob: written to the object database, never referenced by
# any commit -> attribution cannot place it, so gitbig must flag it unreachable
head -c 2000000 /dev/urandom | git hash-object -w --stdin >/dev/null

# --- tests ----------------------------------------------------------------
out="$("$TOOL" . 2>&1)"
echo "$out" | grep -q "bigblob.bin" && ok "reports the committed big blob by path" \
  || bad "did not report bigblob.bin"
echo "$out" | grep -q "unreachable" && ok "flags the unreachable (deleted) blob" \
  || bad "did not flag unreachable blob"

"$TOOL" --json . >/dev/null 2>&1 && ok "--json exits 0" || bad "--json failed"
"$TOOL" --json . 2>/dev/null | python3 -c "import sys,json;json.load(sys.stdin)" \
  && ok "--json is valid JSON" || bad "--json not valid JSON"

"$TOOL" "$TMP" >/dev/null 2>&1
[ $? -eq 1 ] && ok "non-repo path exits 1" || bad "non-repo path did not exit 1"

"$TOOL" --tree-only . >/dev/null 2>&1 && ok "--tree-only exits 0" || bad "--tree-only failed"

echo ""
echo "ok: $nok   failed: $nbad"
[ $nbad -eq 0 ]