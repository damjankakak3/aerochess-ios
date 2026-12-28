#!/usr/bin/env bash
# Starts the real app in the "host" simulator left over from e2e.sh and takes a picture.
set -euo pipefail
cd "$(dirname "$0")/.."
export FLUTTER_XCODE_ARCHS=arm64 # see e2e.sh
flutter build ios --simulator --debug
id=$(xcrun simctl list devices -j | jq -r '[.devices[][]|select(.name=="aerochess-host")][0].udid')
xcrun simctl install "$id" build/ios/iphonesimulator/Runner.app
xcrun simctl launch "$id" ios.aerochess
sleep 12
mkdir -p build/shots
xcrun simctl io "$id" screenshot build/shots/start.png
