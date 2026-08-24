import 'dart:async';

import 'package:flutter_v2ray_client/flutter_v2ray.dart';

import '../models/vpn_server.dart';
import 'config_parser.dart';
import 'storage_service.dart';

enum TunnelState { disconnected, connecting, connected, disconnecting, error }

class TunnelStatus {
  final TunnelState state;
  final Duration duration;
  final int downloadBytesPerSec;
  final int uploadBytesPerSec;

  const TunnelStatus({
    required this.state,
    this.duration = Duration.zero,
    this.downloadBytesPerSec = 0,
    this.uploadBytesPerSec = 0,
  });

  static const idle = TunnelStatus(state: TunnelState.disconnected);
}

/// Thin wrapper around `flutter_v2ray_client`'s `V2ray` class, which is
/// what actually runs Xray-core inside Android's VpnService.
///
/// IMPORTANT — verify against your resolved version: this is written
/// against the API documented on pub.dev at the time this project was
/// generated (`V2ray(onStatusChanged: ...)`, `initialize(...)`,
/// `startV2Ray(...)`, `stopV2Ray()`, `requestPermission()`,
/// `getServerDelay(config)`, `getLogs()`, and the static
/// `V2ray.parseFromURL(link)` helper returning a `V2RayURL` with
/// `.remark` / `.getFullConfiguration()`). Flutter plugin APIs do shift
/// between versions, so the first time you run `flutter pub get`, diff
/// this file against the installed package's actual class — especially
/// the shape of the status object read in [_readStatus], which is
/// deliberately read dynamically (not statically typed) so a small API
/// drift degrades gracefully instead of crashing. See README.md
/// "Xray backend notes".
class XrayService {
  late final V2ray _v2ray;
  final _statusController = StreamController<TunnelStatus>.broadcast();
  bool _initialized = false;

  Stream<TunnelStatus> get statusStream => _statusController.stream;

  XrayService() {
    _v2ray = V2ray(onStatusChanged: (status) => _statusController.add(_readStatus(status)));
  }

  Future<void> initialize() async {
    if (_initialized) return;
    await _v2ray.initialize(
      notificationIconResourceType: 'mipmap',
      notificationIconResourceName: 'ic_launcher',
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    try {
      return await _v2ray.requestPermission();
    } catch (_) {
      // Some plugin versions only need this before the *first* connection
      // and throw/return void afterwards — treat that as "already granted".
      return true;
    }
  }

  Future<void> connect(VpnServer server, SandbadnetSettings settings) async {
    await initialize();
    final granted = await requestPermission();
    if (!granted) {
      throw StateError('VPN permission was not granted.');
    }
    final config = _buildConfig(server, settings);
    await _v2ray.startV2Ray(
      remark: server.name,
      config: config,
      blockedApps: null,
      bypassSubnets: null,
      proxyOnly: false,
    );
  }

  Future<void> disconnect() async {
    await _v2ray.stopV2Ray();
  }

  /// Returns round-trip latency in ms, or null if the probe failed.
  Future<int?> ping(VpnServer server, SandbadnetSettings settings) async {
    try {
      final config = _buildConfig(server, settings);
      final delay = await _v2ray.getServerDelay(config: config);
      return delay is int ? delay : int.tryParse(delay.toString());
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> logs() async {
    try {
      final result = await _v2ray.getLogs();
      return List<String>.from(result as Iterable);
    } catch (_) {
      return const [];
    }
  }

  /// Builds the JSON handed to Xray-core: base config from the plugin's
  /// own share-link parser (or the raw pasted JSON), then layered with
  /// mux / fingerprint / fragment per the user's advanced settings. See
  /// [ConfigParser.applyAdvancedSettings] for why that layering happens
  /// on the JSON rather than on the plugin's parsed objects.
  String _buildConfig(VpnServer server, SandbadnetSettings settings) {
    final raw = server.rawLink.trim();
    final String base;
    if (raw.startsWith('{')) {
      // Already a full Xray-core JSON config (imported via the JSON tab).
      base = raw;
    } else {
      final parsed = V2ray.parseFromURL(raw);
      base = parsed.getFullConfiguration();
    }
    return ConfigParser.applyAdvancedSettings(base, settings);
  }

  TunnelStatus _readStatus(dynamic status) {
    var state = TunnelState.disconnected;
    var duration = Duration.zero;
    var down = 0;
    var up = 0;

    try {
      final raw = (status.state ?? '').toString().toUpperCase();
      if (raw.contains('CONNECTED') && !raw.contains('DIS')) {
        state = TunnelState.connected;
      } else if (raw.contains('CONNECTING')) {
        state = TunnelState.connecting;
      } else if (raw.contains('DISCONNECTING')) {
        state = TunnelState.disconnecting;
      } else if (raw.contains('ERROR') || raw.contains('FAIL')) {
        state = TunnelState.error;
      } else {
        state = TunnelState.disconnected;
      }
    } catch (_) {
      /* field not present on this plugin version */
    }

    try {
      final d = status.duration;
      if (d is Duration) {
        duration = d;
      } else if (d is String) {
        duration = _parseHms(d);
      }
    } catch (_) {}

    try {
      final v = status.downloadSpeed;
      if (v is int) down = v;
    } catch (_) {}

    try {
      final v = status.uploadSpeed;
      if (v is int) up = v;
    } catch (_) {}

    return TunnelStatus(state: state, duration: duration, downloadBytesPerSec: down, uploadBytesPerSec: up);
  }

  Duration _parseHms(String text) {
    final parts = text.split(':').map((p) => int.tryParse(p) ?? 0).toList();
    if (parts.length == 3) {
      return Duration(hours: parts[0], minutes: parts[1], seconds: parts[2]);
    }
    if (parts.length == 2) {
      return Duration(minutes: parts[0], seconds: parts[1]);
    }
    return Duration.zero;
  }

  void dispose() {
    _statusController.close();
  }
}
