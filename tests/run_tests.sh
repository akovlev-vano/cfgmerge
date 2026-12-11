#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if command -v python3 >/dev/null 2>&1; then
  PYTHON_BIN="python3"
else
  PYTHON_BIN="python"
fi

fail() {
  printf 'test failure: %s\n' "$*" >&2
  exit 1
}

cat > "$TMP_DIR/base.json" <<'JSON'
{"db":{"host":"127.0.0.1","port":5432},"features":["audit"]}
JSON

cat > "$TMP_DIR/local.json" <<'JSON'
{"db":{"port":6543},"features":["merge"]}
JSON

out="$("$ROOT_DIR/bin/cfgmerge" "$TMP_DIR/base.json" "$TMP_DIR/local.json")"
printf '%s' "$out" | "$PYTHON_BIN" -c 'import json,sys; data=json.load(sys.stdin); assert data["db"]["host"]=="127.0.0.1"; assert data["db"]["port"]==6543; assert data["features"]==["merge"]' || fail "deep merge or array replace"

out="$("$ROOT_DIR/bin/cfgmerge" --array append "$TMP_DIR/base.json" "$TMP_DIR/local.json")"
printf '%s' "$out" | "$PYTHON_BIN" -c 'import json,sys; data=json.load(sys.stdin); assert data["features"]==["audit","merge"]' || fail "array append"

out="$("$ROOT_DIR/bin/cfgmerge" --array=append "$TMP_DIR/base.json" "$TMP_DIR/local.json")"
printf '%s' "$out" | "$PYTHON_BIN" -c 'import json,sys; data=json.load(sys.stdin); assert data["features"]==["audit","merge"]' || fail "inline array append"

"$ROOT_DIR/bin/cfgmerge" --indent 0 --output "$TMP_DIR/merged.json" "$TMP_DIR/base.json" "$TMP_DIR/local.json"
"$PYTHON_BIN" -c 'import json,sys; data=json.load(open(sys.argv[1], encoding="utf-8")); assert data["db"]["port"]==6543' "$TMP_DIR/merged.json" || fail "output file"

printf '%s\n' '{"broken":' > "$TMP_DIR/broken.json"
if "$ROOT_DIR/bin/cfgmerge" "$TMP_DIR/broken.json" >/dev/null 2>&1; then
  fail "invalid JSON accepted"
fi

if "$ROOT_DIR/bin/cfgmerge" "$TMP_DIR/missing.json" >/dev/null 2>&1; then
  fail "missing file accepted"
fi

if "$ROOT_DIR/bin/cfgmerge" --indent 9 "$TMP_DIR/base.json" >/dev/null 2>&1; then
  fail "indent bound accepted"
fi

help_text="$("$ROOT_DIR/bin/cfgmerge" --help)"
case "$help_text" in
  *Usage:*) ;;
  *) fail "help text missing usage" ;;
esac

printf 'all tests passed\n'
