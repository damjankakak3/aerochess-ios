#!/usr/bin/env bash
# Builds build/AeroChess-<version>.ipa for SideStore, AltStore or LiveContainer.
# Needs a Mac with Xcode and Flutter. The IPA is unsigned: the sideloading tool
# signs it with your own Apple ID.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
flutter build ios --release --no-codesign
stage=$(mktemp -d)
mkdir "$stage/Payload"
cp -R build/ios/iphoneos/Runner.app "$stage/Payload/"
(cd "$stage" && zip -qry app.ipa Payload)
mv "$stage/app.ipa" "build/AeroChess-$version.ipa"
echo "build/AeroChess-$version.ipa"
