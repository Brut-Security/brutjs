#!/usr/bin/env bash
# Offline smoke test: serves examples/demo-site locally and checks the full pipeline.
# Needs: bash, curl, python3. No internet, no external tools (uses the built-in scanner only).
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-8765}"
TMP="$(mktemp -d)"
PASS=0; FAIL=0

cleanup() { [[ -n "${SRV:-}" ]] && kill "$SRV" 2>/dev/null; rm -rf "$TMP"; }
trap cleanup EXIT

check() {  # check "<description>" <command...>
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "  ok   $d"; PASS=$((PASS+1)); else echo "  FAIL $d"; FAIL=$((FAIL+1)); fi
}

echo "== syntax =="
check "brutjs.sh parses"   bash -n "$ROOT/brutjs.sh"
check "installer.sh parses" bash -n "$ROOT/installer.sh"

echo "== pipeline (local demo site) =="
( cd "$ROOT/examples/demo-site" && exec python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 ) &
SRV=$!
sleep 1
printf 'http://127.0.0.1:%s/app.js\nhttp://127.0.0.1:%s/vendor.js\nhttp://127.0.0.1:%s/payments.js\nhttp://127.0.0.1:%s/copy-of-app.js\n' \
  "$PORT" "$PORT" "$PORT" "$PORT" > "$TMP/list.txt"

OUT="$TMP/out"
HOME="$TMP/home" BRUTJS_HOME="$TMP/bj" bash "$ROOT/brutjs.sh" -q -l "$TMP/list.txt" --no-install -m builtin -o "$OUT" >"$TMP/run.log" 2>&1
check "run exits cleanly"               test -f "$OUT/report.md"
check "4 JS URLs collected"             test "$(wc -l < "$OUT/final_js.txt")" -eq 4
check "duplicate removed (3 unique)"    test "$(wc -l < "$OUT/unique_js.txt")" -eq 3
check "AWS key detected"                grep -q "AWS Access Key" "$OUT/builtin_secrets.txt"
check "JWT detected"                    grep -q "JWT" "$OUT/builtin_secrets.txt"
check "Stripe live secret detected"     grep -q "Stripe Live Secret" "$OUT/builtin_secrets.txt"
check "endpoints extracted"             grep -q "/api/v1/users" "$OUT/endpoints.txt"
check "interesting endpoints sorted"    grep -q "/admin/dashboard" "$OUT/api_endpoints.txt"
check "exposed source map found"        grep -q "app.js.map" "$OUT/sourcemaps.txt"
check "HTML report generated"           grep -q "BrutJS" "$OUT/report.html"

echo "== output directory safety =="
run() { HOME="$TMP/home2" BRUTJS_HOME="$TMP/bj" bash "$ROOT/brutjs.sh" -q --no-install --fast -m builtin "$@" >/dev/null 2>&1; }
mkdir -p "$TMP/home2/.ssh" "$TMP/proj"; echo keep > "$TMP/home2/.ssh/id"; echo keep > "$TMP/proj/main.c"
echo 'https://../x.js' > "$TMP/dots.txt"
run -l "$TMP/dots.txt"
check "'..' target stays inside ~/report" test -f "$TMP/home2/.ssh/id" -a -f "$TMP/home2/report/unknown/report.md"
check "unrelated directory is refused"  eval '! run -l "$TMP/list.txt" -o "$TMP/proj"'
check "unrelated files are not moved"   test -f "$TMP/proj/main.c"
rm -f "$TMP/home2/report/unknown/.brutjs-output"; run -l "$TMP/dots.txt"
check "v2.0.0 default reports still archived" eval 'ls "$TMP"/home2/report/unknown/old_*/report.md'
run -l "$TMP/list.txt" -o "$OUT" -H "Cookie: session=SMOKESECRET"
check "re-run archives old results"     eval 'ls "$OUT"/old_*/report.md'
check "headers not left on disk"        eval '! grep -rq SMOKESECRET "$OUT"'

echo
echo "passed: $PASS  failed: $FAIL"
[[ $FAIL -eq 0 ]]
