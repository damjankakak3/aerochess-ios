#!/usr/bin/env bash
# Runs tool/e2e_main.dart in two simulators and checks that they connect,
# exchange a message both ways and notice the disconnect.
set -euo pipefail
cd "$(dirname "$0")/.."
app=build/ios/iphonesimulator/Runner.app
out=build/e2e
mkdir -p "$out"
# Flutter 3.44 cannot unpack its simulator engine for two architectures under Xcode 27.
export FLUTTER_XCODE_ARCHS=arm64
# Nearby skips services on this same machine, taking them for its own. Both simulators
# are on this Mac, so the check is switched off here. The IPA is built without this.
flutter build ios --simulator --debug --config-only > "$out/config.log" 2>&1
packages=$PWD/build/ios/SourcePackages
(cd ios && xcrun xcodebuild -clonedSourcePackagesDirPath "$packages" -resolvePackageDependencies) > "$out/resolve.log" 2>&1
source=$(find "$packages/checkouts" -name GNCNWFramework.m | head -1)
chmod u+w "$(dirname "$source")" "$source"
sed -i '' 's/if (GNCHasLoopbackInterface(browseResult)) {/if (NO) {/' "$source"
grep -q 'if (NO) {' "$source"
if ! flutter build ios --simulator --debug -v -t tool/e2e_main.dart --dart-define=E2E_DIR="$PWD/$out" > "$out/build.log" 2>&1; then
    grep -nE "error|Error|unable|not found|No such" "$out/build.log" | tail -40
    tail -40 "$out/build.log"
    exit 1
fi
echo "built=yes" >> "${GITHUB_OUTPUT:-/dev/null}"
runtime=$(xcrun simctl list runtimes -j | jq -r '[.runtimes[]|select(.platform=="iOS" and .isAvailable)][-1].identifier')
type=$(xcrun simctl list runtimes -j | jq -r --arg r "$runtime" '[.runtimes[]|select(.identifier==$r).supportedDeviceTypes[]|select(.productFamily=="iPhone")][-1].identifier')
for name in host guest; do
    [ ! -e "$out/$name.log" ] || mv "$out/$name.log" "$out/$name.old.log"
done
start() {
    local id
    id=$(xcrun simctl create "aerochess-$1" "$type" "$runtime")
    echo "$id" > "$out/$1.sim"
    xcrun simctl bootstatus "$id" -b >/dev/null
    xcrun simctl install "$id" "$app"
    SIMCTL_CHILD_OS_ACTIVITY_DT_MODE=YES xcrun simctl launch \
        --stdout="$PWD/$out/$1.out" --stderr="$PWD/$out/$1.err" "$id" ios.aerochess
    for _ in $(seq 30); do
        [ ! -s "$out/$1.log" ] || return 0
        sleep 1
    done
    echo "the $1 did not start"
}
start host
start guest
for _ in $(seq 60); do
    ! grep -qs '^disconnected' "$out/host.log" || break
    sleep 1
done
touch "$out/host.log" "$out/guest.log"
echo "--- host"; cat "$out/host.log"
echo "--- guest"; cat "$out/guest.log"
grep -q '^got ping Szia, őű' "$out/host.log"
grep -q '^got pong Szia, őű' "$out/guest.log"
grep -q '^disconnected' "$out/host.log"
echo "e2e passed"
