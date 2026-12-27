#!/bin/bash
# Build and launch the Sakuga demo on an iOS Simulator or a connected iPhone.
# No team ID or machine-specific path is baked in; set DEVELOPMENT_TEAM when
# installing on a physical device if Xcode does not resolve your account.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
PROJECT="$ROOT/Examples/SakugaButtonDemo/SakugaButtonDemo.xcodeproj"
DERIVED="$ROOT/Examples/SakugaButtonDemo/.build"
SCHEME=SakugaButtonDemo
BUNDLE_ID=dev.sakuga.button-demo

usage() {
  cat <<'EOF'
Usage: run-demo.sh [--list | --open | --simulator [NAME|UDID] | --device [NAME|UDID] | --test [NAME|UDID]] [-- APP_LAUNCH_ARGS...]

  --list        Show available iPhone simulators and physical devices
  --open        Open SakugaButtonDemo.xcodeproj in Xcode
  --simulator   Build and run on a simulator (default: a booted iPhone simulator)
  --device      Build, install and launch on a paired iPhone (needs your signing team)
  --test        Run the demo UI test suite on a simulator
  --            Pass remaining arguments to the app, e.g. -- --show-toggle

Environment:
  DEVELOPMENT_TEAM   Apple Team ID used for physical device signing
  DEVELOPER_DIR      Path to Xcode.app/Contents/Developer (if xcode-select is CLT)
EOF
}

die() { echo "run-demo.sh: $1" >&2; exit 1; }

check_xcode() {
  command -v xcodebuild >/dev/null 2>&1 || die "xcodebuild not found. Install Xcode 16+ or set DEVELOPER_DIR."
  xcrun --sdk iphoneos --show-sdk-path >/dev/null 2>&1 || \
    die "iOS SDK not found. Run 'sudo xcode-select -s /Applications/Xcode.app/Contents/Developer' or set DEVELOPER_DIR."
  command -v python3 >/dev/null 2>&1 || die "python3 is required to parse device lists."
}

simulators() {
  xcrun simctl list devices available --json | python3 -c '
import json, sys
data = json.load(sys.stdin)
rows = []
for runtime, devices in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for d in devices:
        if not d.get("isAvailable", True) or "iPhone" not in d.get("deviceTypeIdentifier", ""):
            continue
        state = 0 if d.get("state") == "Booted" else 1
        rows.append((state, d["name"], d["udid"], d.get("state", "Shutdown")))
for _, name, udid, state in sorted(rows):
    print(f"{state}\t{udid}\t{name}\t{state}")
'
}

physical_devices() {
  xcrun devicectl list devices --json-output - 2>/dev/null | python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for d in data.get("result", {}).get("devices", []):
    p = d.get("properties", {})
    hw = p.get("hardware", {})
    st = p.get("state", {})
    conn = p.get("connection", {})
    if hw.get("reality") != "physical":
        continue
    enabled = "enabled" in (st.get("developerModeStatus") or {})
    online = conn.get("state") not in ("unavailable", None)
    rank = 0 if (online and enabled) else 1
    state = "ready" if (online and enabled) else "check trust / Developer Mode"
    print("{}\t{}\t{}\t{}".format(
        rank, hw.get("udid", ""), st.get("name", ""), state))
'
}

pick() {
  local table=$1 query=$2 kind=$3
  local match=""
  while IFS=$'\t' read -r rank udid name state; do
    [[ -z $udid ]] && continue
    if [[ -n $query ]]; then
      if [[ $udid == "$query" || $name == "$query" ]]; then
        match=$udid
        break
      fi
    elif [[ -z $match ]]; then
      match=$udid
    fi
  done <<< "$table"
  [[ -n $match ]] || die "No matching $kind${query:+ '$query'}. Run '$0 --list'."
  printf '%s' "$match"
}

LAUNCH_ARGS=()
MODE=""
TARGET=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --) shift; LAUNCH_ARGS=("$@"); break ;;
    --list|--open|--simulator|--device|--test)
      [[ -z $MODE ]] || die "Choose one action."
      MODE=$1
      shift
      if [[ ${1:-} != -* && -n ${1:-} ]]; then TARGET=$1; shift; fi
      ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option '$1'. Run '$0 --help'." ;;
  esac
done
[[ -n $MODE ]] || { usage; exit 0; }

check_xcode

case "$MODE" in
  --list)
    echo "Simulators (booted first):"
    simulators | awk -F'\t' '{printf "  %-42s %-14s %s\n", $3, $4, $2}'
    echo "Physical iPhones (ready first):"
    physical_devices | awk -F'\t' '{printf "  %-42s %-30s %s\n", $3, $4, $2}'
    ;;
  --open)
    open "$PROJECT"
    ;;
  --simulator)
    UDID=$(pick "$(simulators)" "$TARGET" "simulator")
    xcrun simctl boot "$UDID" 2>/dev/null || true
    xcodebuild -quiet -project "$PROJECT" -scheme "$SCHEME" \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO build
    APP="$DERIVED/Build/Products/Debug-iphonesimulator/$SCHEME.app"
    [[ -d $APP ]] || die "Built app not found at $APP"
    xcrun simctl install "$UDID" "$APP"
    xcrun simctl launch "$UDID" "$BUNDLE_ID" "${LAUNCH_ARGS[@]}"
    echo "Launched $SCHEME on simulator $UDID (${LAUNCH_ARGS[*]:-default page})."
    ;;
  --device)
    UDID=$(pick "$(physical_devices)" "$TARGET" "physical device")
    SIGN_ARGS=(CODE_SIGN_STYLE=Automatic CODE_SIGNING_ALLOWED=YES -allowProvisioningUpdates)
    [[ -n ${DEVELOPMENT_TEAM:-} ]] && SIGN_ARGS+=("DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM")
    xcodebuild -quiet -project "$PROJECT" -scheme "$SCHEME" \
      -destination "platform=iOS,id=$UDID" \
      -derivedDataPath "$DERIVED" "${SIGN_ARGS[@]}" build
    APP="$DERIVED/Build/Products/Debug-iphoneos/$SCHEME.app"
    [[ -d $APP ]] || die "Built app not found at $APP"
    xcrun devicectl device install app --device "$UDID" "$APP"
    xcrun devicectl device process launch --device "$UDID" "$BUNDLE_ID" "${LAUNCH_ARGS[@]}"
    echo "Installed and launched $SCHEME on iPhone $UDID (${LAUNCH_ARGS[*]:-default page})."
    ;;
  --test)
    UDID=$(pick "$(simulators)" "$TARGET" "simulator")
    xcrun simctl boot "$UDID" 2>/dev/null || true
    xcodebuild -project "$PROJECT" -scheme "$SCHEME" \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED" -resultBundlePath "$DERIVED/DemoTests.xcresult" \
      CODE_SIGNING_ALLOWED=NO test
    ;;
esac
