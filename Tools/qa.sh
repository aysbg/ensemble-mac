#!/bin/bash
# QA helpers for Ensemble. Source this file. All app builds are local debug.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="${ENSEMBLE_QA_APP:-$ROOT/build/DerivedData/Build/Products/Debug/Ensemble.app}"
BIN="$APP/Contents/MacOS/Ensemble"
STAGE="$ROOT/Tools/bin/StageWindow"

qa_stage_build() {
  if [ ! -x "$STAGE" ] || [ "$ROOT/Tools/StageWindow.swift" -nt "$STAGE" ]; then
    mkdir -p "$ROOT/Tools/bin"
    swiftc -O "$ROOT/Tools/StageWindow.swift" -o "$STAGE" >/dev/null 2>&1
  fi
}

qa_cleanup_app() {
  # QA only: stop any previous debug instance of this app bundle so multiple
  # instances cannot appear as extra voices in a snapshot.
  pkill -f "$ROOT/build/DerivedData/Build/Products/Debug/Ensemble.app/Contents/MacOS/Ensemble" 2>/dev/null || true
  sleep 0.2
}

qa_stage_start() {
  qa_stage_build
  local frames="${1:-400,300,460,280;1200,380,430,300;900,900,460,260}"
  local quit="${2:-70}"
  "$STAGE" --frames "$frames" --auto-quit "$quit" > "$ROOT/build/stage.log" 2>&1 &
  echo $!
}

qa_snapshot() {
  local name="$1" scenario="${2:-default}" appearance="${3:-light}" size="${4:-}" env_extra="${5:-}"
  mkdir -p "$ROOT/shots/raw" "$ROOT/build/qa"
  qa_cleanup_app
  local out="$ROOT/shots/raw/$name.png"
  local report="$ROOT/build/qa/$name.report"
  rm -f "$out" "$report"
  local open_args=( -W -n "$APP" --env "ENSEMBLE_QA_REPORT=$report" )
  if [ -n "$env_extra" ]; then open_args+=( --env "$env_extra" ); fi
  open_args+=( --args --reset-prefs --snapshot "$out" --scenario "$scenario" --appearance "$appearance" )
  if [ -n "$size" ]; then open_args+=( --window-size "$size" ); fi
  open "${open_args[@]}" > "$ROOT/build/qa/$name.open.log" 2>&1 &
  local opid=$!
  # Wait for the new process, then activate it twice while it is certainly
  # still running. Never call osascript after it exits: LaunchServices would
  # launch an argument-less second instance.
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    if pgrep -f "$BIN" >/dev/null 2>&1; then break; fi
    sleep 0.1
  done
  sleep 0.25
  osascript -e 'tell application id "app.ensemble.mac" to activate' >/dev/null 2>&1 || true
  sleep 0.35
  if kill -0 "$opid" 2>/dev/null; then
    osascript -e 'tell application id "app.ensemble.mac" to activate' >/dev/null 2>&1 || true
  fi
  wait "$opid" 2>/dev/null
  local ec=$?
  qa_cleanup_app
  if [ -f "$out" ]; then
    echo "QA_SNAPSHOT $name exit=$ec bytes=$(stat -f%z "$out") | $(grep 'wrote' "$report" 2>/dev/null | tail -1)"
    return 0
  else
    echo "QA_SNAPSHOT $name exit=$ec MISSING output | $(cat "$report" 2>/dev/null | tail -2)"
    return 1
  fi
}

qa_selftest() {
  mkdir -p "$ROOT/build/qa"
  local report="$ROOT/build/qa/selftest.report"
  local log="$ROOT/build/qa/selftest.log"
  local console="$ROOT/build/qa/selftest.console"
  local menubar="$ROOT/shots/raw/menubar-light.png"
  rm -f "$report" "$log" "$console" "$menubar"
  qa_cleanup_app
  local spid
  spid=$(qa_stage_start "400,300,460,280;1200,380,430,300;900,900,460,260" 80)
  sleep 0.8
  open -W -n "$APP" --env "ENSEMBLE_QA_REPORT=$report" --env "SELFTEST_MENUBAR_SNAPSHOT=$menubar" \
    --args --reset-prefs --self-test --appearance light > "$console" 2>&1 &
  local opid=$!
  for _ in $(seq 1 30); do if pgrep -f "$BIN" >/dev/null 2>&1; then break; fi; sleep 0.05; done
  sleep 0.45
  if pgrep -f "$BIN" >/dev/null 2>&1; then osascript -e 'tell application id "app.ensemble.mac" to activate' >/dev/null 2>&1 || true; fi
  ( sleep 65; kill "$opid" 2>/dev/null; pkill -f "$BIN" 2>/dev/null ) &
  local wpid=$!
  wait "$opid" 2>/dev/null
  local ec=$?
  kill "$wpid" 2>/dev/null
  kill "$spid" 2>/dev/null
  wait "$spid" 2>/dev/null
  if [ -f "$report" ]; then
    cp "$report" "$log"
    echo "QA_SELFTEST exit=$ec passes=$(grep -c 'SELFTEST PASS' "$report") fails=$(grep -c 'SELFTEST FAIL' "$report")"
    grep -E "SELFTEST (FAIL|RESULT)" "$report" | tail -5
  else
    echo "QA_SELFTEST exit=$ec NO REPORT"
    tail -5 "$console"
  fi
  [ -f "$report" ] && grep -q 'SELFTEST RESULT PASS' "$report"
}
