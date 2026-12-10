#!/bin/bash
set -euo pipefail
sudo xcode-select -s /Applications/Xcode_26.3.app

platforms=${1:-both}
out="$PWD/screens"
mkdir -p "$out"
flags=(-project Akai.xcodeproj -scheme Akai -configuration Debug -clonedSourcePackagesDirPath .spm -derivedDataPath .build COMPILER_INDEX_STORE_ENABLE=NO)
fake_port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()')
hub="http://127.0.0.1:$fake_port"
fake=""

fake_stop() {
  if [ -n "$fake" ] && kill -0 "$fake" 2>/dev/null; then
    kill "$fake" 2>/dev/null || true
    wait "$fake" 2>/dev/null || true
  fi
  fake=""
}

fake_start() {
  fake_stop
  python3 "$PWD/.github/e2e/fake_hub.py" --port "$fake_port" --scenario "$1" --join >> "$out/fake-hub.log" 2>&1 &
  fake=$!
  for _ in $(seq 1 50); do
    curl -sf "$hub/health" >/dev/null && return 0
    sleep 0.2
  done
  echo "::warning::Fake hub did not start on $hub"
}

trap fake_stop EXIT

if [ "$platforms" != macos ]; then
  xcodebuild build "${flags[@]}" -destination "generic/platform=iOS Simulator" CODE_SIGNING_ALLOWED=NO | xcbeautify --renderer github-actions
  device=$(xcrun simctl list devices available --json | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
fallback = ""
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for item in devices[runtime]:
        if item["name"] == "iPhone 17 Pro":
            print(item["udid"])
            sys.exit()
        if not fallback and item["name"].startswith("iPhone"):
            fallback = item["udid"]
print(fallback)
')
  xcrun simctl boot "$device" || true
  xcrun simctl bootstatus "$device" -b
  xcrun simctl install "$device" .build/Build/Products/Debug-iphonesimulator/Akai.app
  xcrun simctl status_bar "$device" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 || true
  xcrun simctl launch "$device" dev.kireyeu.akai -AkaiDemo new
  sleep 25

  shot() {
    local name=$1 appearance=$2 screen=$3 claude=$4
    xcrun simctl ui "$device" appearance "$appearance"
    xcrun simctl terminate "$device" dev.kireyeu.akai >/dev/null 2>&1 || true
    xcrun simctl launch "$device" dev.kireyeu.akai -AkaiDemo "$screen" -AkaiClaude "$claude" -AppleLanguages "(ru)" -AppleLocale ru_RU
    sleep 8
    xcrun simctl io "$device" screenshot "$out/$name.png"
    for _ in 1 2 3 4; do
      [ "$(stat -f%z "$out/$name.png")" -gt 80000 ] && break
      sleep 6
      xcrun simctl io "$device" screenshot "$out/$name.png"
    done
  }

  shot iphone-chat light chat on
  shot iphone-chat-dark dark chat on
  shot iphone-new light new on
  shot iphone-new-dark dark new on
  shot iphone-sidebar light sidebar on
  shot iphone-sidebar-dark dark sidebar on
  shot iphone-thinking light thinking on
  shot iphone-thinking-dark dark thinking on
  xcrun simctl shutdown "$device" || true
fi

if [ "$platforms" = ios ]; then
  ls -la "$out"
  exit 0
fi

xcodebuild build "${flags[@]}" -destination "generic/platform=macOS" CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=-" DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= | xcbeautify --renderer github-actions
app="$PWD/.build/Build/Products/Debug/Akai.app"
containers="$HOME/Library/Containers/dev.kireyeu.akai/Data/Documents"

macshot() {
  local name=$1 screen=$2 size=$3 style=${4:-Light} claude=${5:-off}
  rm -f "$containers/$name.window" "$HOME/Documents/$name.window" "$containers/$name.info" "$HOME/Documents/$name.info"
  "$app/Contents/MacOS/Akai" -AkaiDemo "$screen" -AkaiSnapshot "$name" -AkaiClaude "$claude" -AkaiWindow "$size" -AppleInterfaceStyle "$style" -AppleLanguages "(ru)" -AppleLocale ru_RU &
  capture "$name" $!
}

capture() {
  local name=$1 pid=$2
  local wid=""
  for _ in $(seq 1 30); do
    sleep 1
    wid=$(cat "$containers/$name.window" 2>/dev/null || cat "$HOME/Documents/$name.window" 2>/dev/null || true)
    [ -n "$wid" ] && break
  done
  sleep 1
  cat "$containers/$name.info" 2>/dev/null || cat "$HOME/Documents/$name.info" 2>/dev/null || true
  cp "$containers/$name.info" "$out/" 2>/dev/null || cp "$HOME/Documents/$name.info" "$out/" 2>/dev/null || true
  if [ -n "$wid" ]; then
    screencapture -x -o -l"$wid" "$out/$name.png" || screencapture -x "$out/$name.png"
  else
    echo "::warning::No window for $name"
  fi
  screencapture -x "$out/$name-screen.png" || true
  kill "$pid" 2>/dev/null || true
  sleep 1
}

macshot mac-chat chat fit Light on
macshot mac-chat-dark chat fit Dark on
macshot mac-new new fit Light on
macshot mac-new-dark new fit Dark on
macshot mac-thinking thinking fit Light on
macshot mac-thinking-dark thinking fit Dark on
ls -la "$out"
