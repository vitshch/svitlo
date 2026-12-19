#!/bin/sh
# The factory's single test command. Run it from the root of the tree you are testing
# (the main checkout or a job worktree):
#
#   factory/check.sh            release build for fr255, then the (:test) unit tests
#   factory/check.sh --build    release build only
#
# Exit code 0 means everything passed. Unit tests are (:test) functions in source/test/;
# they run in the Connect IQ simulator, which this script starts if it is not running.
set -e

SDK_ROOT="$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks"
SDK="${CIQ_SDK:-$SDK_ROOT/$(ls "$SDK_ROOT" | sort | tail -1)}"
KEY="${CIQ_KEY:-/Volumes/work/prj/personal/garmin/developer_key}"
DEVICE="${CIQ_DEVICE:-fr255}"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT

echo "== release build ($DEVICE)"
"$SDK/bin/monkeyc" -f monkey.jungle -d "$DEVICE" -y "$KEY" -o "$OUT/app.prg" 2>&1 | grep -v '^WARNING' || true
[ -f "$OUT/app.prg" ] || { echo "RESULT: BUILD FAILED"; exit 1; }
[ "$1" = "--build" ] && { echo "RESULT: BUILD OK"; exit 0; }

echo "== test build"
"$SDK/bin/monkeyc" -f monkey.jungle -d "$DEVICE" -y "$KEY" -o "$OUT/test.prg" -t 2>&1 | grep -v '^WARNING' || true
[ -f "$OUT/test.prg" ] || { echo "RESULT: TEST BUILD FAILED"; exit 1; }

# Start the simulator detached (a child of this shell would die with it) and wait for it.
if ! lsof -nP -iTCP:1234 -sTCP:LISTEN >/dev/null 2>&1; then
    open -g "$SDK/bin/ConnectIQ.app"
    i=0
    until lsof -nP -iTCP:1234 -sTCP:LISTEN >/dev/null 2>&1; do
        i=$((i + 1)); [ $i -gt 60 ] && { echo "RESULT: SIMULATOR DID NOT START"; exit 1; }
        sleep 1
    done
    sleep 2
fi

echo "== unit tests"
# monkeydo's exit code is unreliable (1 even when all pass), so read its summary line.
"$SDK/bin/monkeydo" "$OUT/test.prg" "$DEVICE" -t > "$OUT/test.txt" 2>&1 || true
sed -n '/^RESULTS/,$p' "$OUT/test.txt"
if grep -q '^PASSED (' "$OUT/test.txt"; then echo "RESULT: ALL PASSED"; exit 0; fi
grep -E 'Unable to connect|^ERROR' "$OUT/test.txt" || true
echo "RESULT: TESTS FAILED"
exit 1
