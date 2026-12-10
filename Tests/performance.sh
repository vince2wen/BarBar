#!/bin/bash
# stdout is CSV. No mouse events, permission prompts, or pictures saved.
set -euo pipefail
cd "$(dirname "$0")/.."
src=${SOURCES_DIR:-"$PWD/Sources"}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/barbar-perf.XXXXXXXX")
pid=
cleanup() { if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; fi; rm -rf "$tmp"; }
trap cleanup EXIT
flags=(-O2 -fobjc-arc -Wall -Wextra -mmacosx-version-min=13.0 -I"$src" -framework AppKit -framework ApplicationServices -framework ScreenCaptureKit -framework QuartzCore)
core=("$src"/{ChromeWindows,AppStore,SettingsStore,WindowPreview}.m)
case "${1:-help}" in
  monitor)
    # PID, number of samples, interval in milliseconds.
    /usr/bin/clang -O2 -fobjc-arc -framework Foundation -framework CoreGraphics Tests/footprint.m -o "$tmp/monitor"
    "$tmp/monitor" "${2:?specify BarBar PID}" "${3:-121}" "${4:-500}" ;;
  panel)
    /usr/bin/clang "${flags[@]}" Tests/panel-perf.m "${core[@]}" "$src"/{NotchReveal,PermissionGuide}.m -o "$tmp/panel"
    "$tmp/panel" "${2:-6}" "${3:-32}" -barbar.settings.displayMode "${4:-1}" ;;
  guide)
    /usr/bin/clang "${flags[@]}" Tests/permission-close.m "${core[@]}" "$src/PermissionGuide.m" -o "$tmp/guide"
    NSZombieEnabled=YES "$tmp/guide" ;;
  capture)
    mode=${2:-load}; n=${3:-16}
    case "$mode" in load|clear-in-flight|soak) ;; *) exit 2 ;; esac
    /usr/bin/clang "${flags[@]}" Tests/preview-load.m "${core[@]}" -o "$tmp/capture"
    "$tmp/capture" --produce "$tmp/fixture.plist" "$n" & pid=$!
    for ((i=0;i<60;i++)); do [[ ! -s "$tmp/fixture.plist" ]] || break; sleep .1; done
    [[ -s "$tmp/fixture.plist" ]] || exit 2
    "$tmp/capture" "--$mode" "$tmp/fixture.plist" "$n" ;;
  *)
    echo 'Usage: Tests/performance.sh monitor PID [samples=121] [interval_ms=500]
       Tests/performance.sh panel <1..128|--tracked-list> [iterations=32] [0=list|1=grid]
       Tests/performance.sh capture <load|clear-in-flight|soak> [windows=16]
       Tests/performance.sh guide
Optional: SOURCES_DIR=/absolute/path/to/another/Sources for A/B.' >&2
    exit 2 ;;
esac
