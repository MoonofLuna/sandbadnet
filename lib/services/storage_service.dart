import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/vpn_server.dart';

/// uTLS client-hello fingerprints Xray-core knows how to impersonate.
/// Mirrors the `fingerprint` enum documented for `tlsSettings` /
/// `realitySettings` in the Xray-core config reference
/// (https://xtls.github.io/en/config/transports/tls.html) — 'off' means
/// "don't set the field" rather than a real fingerprint value.
const kFingerprintOptions = <String>[
  'off',
  'chrome',
  'firefox',
  'safari',
  'ios',
  'android',
  'edge',
  'random',
  'randomized',
];

/// Canned `freedom` fragment presets (packets/length/interval), keyed by
/// name. Field meanings match the Xray-core `FragmentObject` schema:
/// `packets` selects what gets sliced ("tlshello" = just the TLS Client
/// Hello; "1-3" = the first 1-3 TCP writes of the whole stream), `length`
/// and `interval` are byte-size / millisecond ranges for each slice.
/// "standard" is the common safe default seen across Xray-based clients;
/// "aggressive" slices more of the stream for stubborn DPI at the cost of
/// extra round-trips.
const kFragmentPresets = <String, Map<String, String>>{
  'standard': {'packets': 'tlshello', 'length': '100-200', 'interval': '10-20'},
  'aggressive': {'packets': '1-3', 'length': '10-20', 'interval': '2-5'},
};

class SandbadnetSettings {
  final bool autoConnect;
  final bool killSwitch;
  final bool subscriptionAutoRefresh;

  // ---- advanced networking (anti-DPI) ----
  final bool muxEnabled;
  final int muxConcurrency;
  final String fingerprint; // one of kFingerprintOptions
  final bool fragmentEnabled;
  final String fragmentPreset; // key into kFragmentPresets

  const SandbadnetSettings({
    this.autoConnect = false,
    this.killSwitch = true,
    this.subscriptionAutoRefresh = true,
    this.muxEnabled = false,
    this.muxConcurrency = 8,
    this.fingerprint = 'chrome',
    this.fragmentEnabled = false,
    this.fragmentPreset = 'standard',
  });

  SandbadnetSettings copyWith({
    bool? autoConnect,
    bool? killSwitch,
    bool? subscriptionAutoRefresh,
    bool? muxEnabled,
    int? muxConcurrency,
    String? fingerprint,
    bool? fragmentEnabled,
    String? fragmentPreset,
  }) =>
      SandbadnetSettings(
        autoConnect: autoConnect ?? this.autoConnect,
        killSwitch: killSwitch ?? this.killSwitch,
        subscriptionAutoRefresh: subscriptionAutoRefresh ?? this.subscriptionAutoRefresh,
        muxEnabled: muxEnabled ?? this.muxEnabled,
        muxConcurrency: muxConcurrency ?? this.muxConcurrency,
        fingerprint: fingerprint ?? this.fingerprint,
        fragmentEnabled: fragmentEnabled ?? this.fragmentEnabled,
        fragmentPreset: fragmentPreset ?? this.fragmentPreset,
      );

  Map<String, dynamic> toJson() => {
        'autoConnect': autoConnect,
        'killSwitch': killSwitch,
        'subscriptionAutoRefresh': subscriptionAutoRefresh,
        'muxEnabled': muxEnabled,
        'muxConcurrency': muxConcurrency,
        'fingerprint': fingerprint,
        'fragmentEnabled': fragmentEnabled,
        'fragmentPreset': fragmentPreset,
      };

  factory SandbadnetSettings.fromJson(Map<String, dynamic> json) => SandbadnetSettings(
        autoConnect: json['autoConnect'] as bool? ?? false,
        killSwitch: json['killSwitch'] as bool? ?? true,
        subscriptionAutoRefresh: json['subscriptionAutoRefresh'] as bool? ?? true,
        muxEnabled: json['muxEnabled'] as bool? ?? false,
        muxConcurrency: json['muxConcurrency'] as int? ?? 8,
        fingerprint: json['fingerprint'] as String? ?? 'chrome',
        fragmentEnabled: json['fragmentEnabled'] as bool? ?? false,
        fragmentPreset: json['fragmentPreset'] as String? ?? 'standard',
      );
}

/// Local persistence for servers, the last-selected server, subscription
/// URLs and settings. Deliberately simple (SharedPreferences + JSON) since
/// the data here is small lists of strings — swap for Hive/Drift later if
/// the server list grows large or needs querying.
class StorageService {
  static const _kServers = 'sandbadnet.servers';
  static const _kSelected = 'sandbadnet.selectedServerId';
  static const _kSettings = 'sandbadnet.settings';
  static const _kSubscriptions = 'sandbadnet.subscriptionUrls';

  Future<List<VpnServer>> loadServers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kServers) ?? const [];
    return raw.map((s) => VpnServer.fromJson(jsonDecode(s) as Map<String, dynamic>)).toList();
  }

  Future<void> saveServers(List<VpnServer> servers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kServers, servers.map((s) => jsonEncode(s.toJson())).toList());
  }

  Future<String?> loadSelectedServerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSelected);
  }

  Future<void> saveSelectedServerId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_kSelected);
    } else {
      await prefs.setString(_kSelected, id);
    }
  }

  Future<SandbadnetSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettings);
    if (raw == null) return const SandbadnetSettings();
    return SandbadnetSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(SandbadnetSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<List<String>> loadSubscriptionUrls() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kSubscriptions) ?? const [];
  }

  Future<void> saveSubscriptionUrls(List<String> urls) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kSubscriptions, urls);
  }
}
