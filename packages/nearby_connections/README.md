# nearby_connections (iOS)

The Dart API in `lib/` is the unchanged code of
[nearby_connections 4.3.0](https://pub.dev/packages/nearby_connections) (license in `LICENSE`),
which only ships an Android implementation. `ios/` adds the missing iOS side on top of
[google/nearby](https://github.com/google/nearby), so an iPhone can talk to the published Android app.

The service id is the plugin default (`com.pkmnapps.nearby_connections`). iOS only allows
local network discovery for services listed in the app's `Info.plist`, so `NSBonjourServices` must
contain `_2956BFDE85CF._tcp` (first 12 hex digits of the SHA-256 of the service id).
