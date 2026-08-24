# Sandbadnet

An Android VPN client for Xray-core, built with Flutter. Imports servers from
share links (`vless://`, `vmess://`, `trojan://`, `ss://`), raw Xray-core JSON
configs, subscription URLs, or QR codes, and connects through Xray-core inside
Android's `VpnService`.

The design (colors, type, screen layout) matches the interactive prototype
shared alongside this project — that prototype is the reference for how
each screen should look and behave.

## Why this ships as source, not an APK

This project was generated in a sandboxed cloud environment with an
allowlisted network: it can reach `github.com`, `pypi.org`, `npmjs.org`,
`proxy.golang.org` and a few others, but **not** `pub.dev`, `maven.google.com`,
`dl.google.com`, or `services.gradle.org`. Those are exactly the hosts
`flutter pub get`, the Android SDK, and the Gradle build need — so nothing
here could actually be compiled or run in that environment. Everything below
is real, complete source meant to build normally on your own machine, where
those hosts aren't blocked.

## Building without a local Flutter/Android setup

`.github/workflows/build-apk.yml` builds a release APK on GitHub's own
runners on every push to `main` (or on demand via the Actions tab's "Run
workflow" button) and uploads it as a downloadable build artifact — useful
if you don't want to install the Flutter/Android SDK/Gradle locally just to
get an installable APK. It also generates `android/gradlew` first, since
(as below) that wasn't committed. Push this repo to GitHub, open the
**Actions** tab, wait for the run to go green, and download the
`sandbadnet-apk` artifact from the run's summary page.

## Prerequisites

- Flutter SDK (stable channel) — https://docs.flutter.dev/get-started/install
- Android Studio, or just the Android SDK + command-line tools, with a
  license accepted (`flutter doctor --android-licenses`)
- A physical Android device or emulator running **API 26 (Android 8.0)** or
  newer — the VPN/foreground-service APIs this app relies on need at least
  that.

## Getting it running

```bash
cd sandbadnet

# 1. Fetch packages.
flutter pub get

# 2. Plug in a device (or start an emulator) and check Flutter sees it.
flutter devices

# 3. Run it.
flutter run
```

If `flutter pub get` or the Gradle build complain about Android Gradle
Plugin / Gradle / Kotlin version mismatches (very possible — Flutter, AGP
and Gradle all move fast, and the `android/` files here were hand-written
rather than generated from a live `flutter create` in this session): run

```bash
flutter create -t app --org net.sandbadnet .
```

once from the project root. That regenerates `android/build.gradle`,
`android/settings.gradle` and the Gradle wrapper to match whatever Flutter
version you actually have installed, without touching `lib/`, `pubspec.yaml`,
or your imported servers. It will ask before overwriting files — say yes for
anything under `android/`. Afterwards, re-apply these Sandbadnet-specific
bits if `flutter create` reset them:

- `android/app/src/main/AndroidManifest.xml` — the VPN/camera/notification
  permissions, and the `network_security_config` reference.
- `android/app/build.gradle` — `applicationId "net.sandbadnet.app"`,
  `minSdkVersion 26`, the ABI `splits` block, and the `proguard-rules.pro`
  reference.
- `android/gradle.properties` — the
  `android.bundle.enableUncompressedNativeLibs=false` line (Xray's native
  `.so` files need this).
- The generated launcher icon under `android/app/src/main/res/mipmap-*` and
  `mipmap-anydpi-v26` (regenerate any time with `python3 tools/gen_icon.py`
  after `pip install pillow`).

## Building a release APK

```bash
flutter build apk --split-per-abi
```

Producing `arm64-v8a`, `armeabi-v7a` and `x86_64` APKs (the split is already
configured in `android/app/build.gradle`). For a single universal APK, drop
`--split-per-abi`.

### Signing for release

`android/app/build.gradle` currently signs release builds with the debug
key so `flutter build apk` works out of the box for testing. Before
distributing the app to anyone else:

1. Generate a keystore: `keytool -genkey -v -keystore ~/sandbadnet.jks -keyalg RSA -keysize 2048 -validity 10000 -alias sandbadnet`
2. Create `android/key.properties` (already gitignored) with
   `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.
3. Point `signingConfigs.release` at that keystore instead of `debug` in
   `android/app/build.gradle`.

## Xray backend notes

Server connections run through
[`flutter_v2ray_client`](https://pub.dev/packages/flutter_v2ray_client),
which bundles Xray-core and runs it inside Android's `VpnService`. All of
that integration lives in `lib/services/xray_service.dart` — it's the only
file that talks to the plugin directly, on purpose, so if a plugin update
changes its API, that's the only file you should need to touch.

Two things worth knowing before you dig in:

- **The connection-status field names are read defensively.** Different
  versions of Flutter V2Ray/Xray wrappers have shipped slightly different
  status object shapes (e.g. whether elapsed time comes back as a `Duration`
  or a `"HH:MM:SS"` string, or whether speed fields exist at all).
  `XrayService._readStatus` reads each field inside its own `try/catch`
  rather than assuming a fixed shape, so a version bump degrades gracefully
  (you might just see 0 KB/s) instead of crashing. Once you've run
  `flutter pub get`, it's worth opening the installed package's status
  class and tightening these back up to static types.
- **The VPN's native Android service is not redeclared in this app's
  manifest.** `flutter_v2ray_client` ships its own `<service>` entry for the
  `VpnService` it runs, and Gradle's manifest merger pulls that into the
  final APK automatically — hand-writing a second `<service>` block with a
  guessed class name would only risk conflicting with it.

If you'd rather swap in a different Xray/V2Ray Flutter wrapper (there are a
few actively maintained ones — `flutter_v2ray_plus`, `v2ray_box`, etc.),
`xray_service.dart` and the `<service>`/manifest notes above are the only
places that should need to change; `config_parser.dart` and every screen are
written against the app's own `VpnServer` model, not the plugin's types.

## Advanced networking (mux / fingerprint / fragment)

Settings → **Advanced networking** adds three anti-DPI / performance features
on top of whatever protocol a server uses. They're implemented as a pure
JSON transform in `ConfigParser.applyAdvancedSettings`
(`lib/services/config_parser.dart`), applied in `XrayService._buildConfig`
right before the config is handed to Xray-core — after
`V2ray.parseFromURL(...).getFullConfiguration()` for share links, or on the
raw pasted JSON for the JSON import tab. Working on the final JSON (rather
than on `flutter_v2ray_client`'s internal Dart objects) means this doesn't
depend on that plugin's exact field names, which — per the notes above —
already shift between versions.

The schema for each feature is Xray-core's own; verified against the
official config reference at https://xtls.github.io/en/config/ and
cross-checked against how established Xray-based Android clients
(`2dust/v2rayNG`, and forks such as `patterniha/PattNG`) wire the same
features into their configs. Only the *functionality* is borrowed —
Sandbadnet's own UI/design is unrelated to those apps.

- **Multiplexing (mux)** — carries several logical streams over one
  outbound connection. Set directly on the proxy outbound:
  `"mux": {"enabled": true, "concurrency": <1-128>}`. Only applied for
  `vless` / `vmess` / `trojan` outbounds (mux over Shadowsocks isn't a
  well-supported combination in Xray-core, so it's left alone).
- **TLS fingerprint (uTLS)** — makes the TLS Client Hello look like a real
  browser's instead of Go's default `crypto/tls` shape, which is itself a
  common DPI signal. Written to `streamSettings.tlsSettings.fingerprint`
  (or `realitySettings.fingerprint` under REALITY) as one of `chrome`,
  `firefox`, `safari`, `ios`, `android`, `edge`, `random`, `randomized`.
  Only applied when the outbound already uses `tls` or `reality` security.
- **Fragment** — splits the outgoing TLS Client Hello (or first few TCP
  writes) into several smaller packets so SNI-matching DPI middleboxes
  can't inspect it in one shot. Implemented the standard way: a second
  `freedom` outbound tagged `sandbadnet-fragment` carrying the `fragment`
  block (`packets`/`length`/`interval`), wired in via
  `streamSettings.sockopt.dialerProxy` on the real proxy outbound. Two
  presets ship in `kFragmentPresets`: `standard` (fragments just the
  Client Hello — safe default) and `aggressive` (fragments the first few
  data packets too, for stubborn DPI, at the cost of extra round-trips).

These are config-JSON features, not native code — no native/Gradle changes
are needed to use them. They stack with whatever the plugin's own parser
already extracted from a share link (e.g. a `vless://…&fp=chrome…` link's
own fingerprint is preserved if the global setting is left on `off`).

## Import formats supported

Implemented in `lib/services/config_parser.dart`:

| Format | Example | Notes |
|---|---|---|
| VLESS | `vless://uuid@host:port?security=reality&...#name` | Standard query-param share link |
| VMess (standard) | `vmess://uuid@host:port?type=ws&...#name` | Same shape as VLESS |
| VMess (legacy) | `vmess://<base64 JSON>` | The original v2rayN-style format; still very common |
| Trojan | `trojan://password@host:port?...#name` | |
| Shadowsocks | `ss://base64(method:password)@host:port#name` | Both SIP002 and the older fully-base64 `ss://base64(method:password@host:port)` form |
| Raw JSON | `{"outbounds": [...]}` | Passed straight through to Xray-core |
| Subscription | any URL returning the above | Body is base64-decoded if it isn't already plain links |
| QR | any of the link formats above encoded as a QR code | Uses the device camera via `mobile_scanner` |

Whatever you import, the **original text is preserved** (`VpnServer.rawLink`)
and handed to Xray-core as-is when you connect — the parser only extracts
host/port/protocol/name for the server list UI. That avoids re-implementing
every transport/security combination (REALITY, gRPC, xHTTP, ...) a second
time in Dart.

## Project layout

```
lib/
  main.dart                 App entry point, bottom-nav shell
  theme/app_theme.dart      Colors, type, ThemeData — single source of truth
  models/vpn_server.dart    The server model
  services/
    config_parser.dart      Share-link / JSON / subscription parsing
    xray_service.dart        Xray-core connect/disconnect/status/ping
    storage_service.dart    SharedPreferences persistence
  state/app_state.dart      App-wide ChangeNotifier (Provider)
  screens/                  Home, Servers, Add/Import, Settings
  widgets/                  ConnectRing, ServerCard, StatTile, StatusPill
android/                    Android project (manifest, Gradle, launcher icon)
tools/gen_icon.py           Regenerates the launcher icon from the app's own
                            color tokens (no external asset needed)
```

## Known gaps / next steps

- **Per-app routing** is in the Settings screen as a visual placeholder
  (tapping it does nothing yet) — wiring it up means passing an app
  allow/block list into `XrayService.connect`'s `blockedApps` parameter.
- **Auto-connect on boot** and **subscription auto-refresh** toggles are
  persisted but not yet acted on; you'd hook the former to a
  `RECEIVE_BOOT_COMPLETED` receiver (permission is already declared) and the
  latter to a periodic background task (e.g. `workmanager`).
- **Ping** (`AppState.pingSelected` / `pingAll`) is wired to
  `XrayService.ping`, but nothing in the UI calls it yet — a pull-to-refresh
  or a per-row button on the Servers screen would be the natural place.
