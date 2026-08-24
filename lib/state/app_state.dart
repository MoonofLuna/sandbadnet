import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';
import '../services/config_parser.dart';
import '../services/storage_service.dart';
import '../services/xray_service.dart';

/// Single app-wide state object shared via Provider. Owns the server list,
/// the active tunnel status, settings, and every import path (link / JSON /
/// subscription / QR all funnel through [addFromShareLink] /
/// [addFromRawJson] / [addFromSubscription]).
class AppState extends ChangeNotifier {
  final StorageService _storage;
  final XrayService _xray;
  StreamSubscription<TunnelStatus>? _statusSub;
  Timer? _pingTimer;

  AppState({StorageService? storage, XrayService? xray})
      : _storage = storage ?? StorageService(),
        _xray = xray ?? XrayService();

  List<VpnServer> _servers = [];
  String? _selectedServerId;
  SandbadnetSettings _settings = const SandbadnetSettings();
  TunnelStatus _tunnel = TunnelStatus.idle;
  bool _loading = true;
  String? _lastError;

  List<VpnServer> get servers => List.unmodifiable(_servers);
  VpnServer? get selectedServer => _servers.where((s) => s.id == _selectedServerId).firstOrNull;
  SandbadnetSettings get settings => _settings;
  TunnelStatus get tunnel => _tunnel;
  bool get isLoading => _loading;
  bool get isConnected => _tunnel.state == TunnelState.connected;
  String? get lastError => _lastError;

  Future<void> bootstrap() async {
    _servers = await _storage.loadServers();
    _selectedServerId = await _storage.loadSelectedServerId() ?? (_servers.isNotEmpty ? _servers.first.id : null);
    _settings = await _storage.loadSettings();
    _loading = false;
    notifyListeners();

    _statusSub = _xray.statusStream.listen((status) {
      _tunnel = status;
      notifyListeners();
    });
  }

  // ---------------- connection ----------------

  Future<void> toggleConnection() async {
    if (_tunnel.state == TunnelState.connected || _tunnel.state == TunnelState.connecting) {
      await disconnect();
    } else {
      await connect();
    }
  }

  Future<void> connect() async {
    final server = selectedServer;
    if (server == null) {
      _lastError = 'Add and select a server first.';
      notifyListeners();
      return;
    }
    _lastError = null;
    _tunnel = const TunnelStatus(state: TunnelState.connecting);
    notifyListeners();
    try {
      await _xray.connect(server, _settings);
    } catch (e) {
      _lastError = e.toString();
      _tunnel = const TunnelStatus(state: TunnelState.error);
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    _tunnel = TunnelStatus(state: TunnelState.disconnecting, duration: _tunnel.duration);
    notifyListeners();
    try {
      await _xray.disconnect();
    } catch (e) {
      _lastError = e.toString();
    }
  }

  Future<void> pingSelected() async {
    final server = selectedServer;
    if (server == null) return;
    final ms = await _xray.ping(server, _settings);
    if (ms != null) {
      _updateServer(server.copyWith(lastPingMs: ms));
    }
  }

  Future<void> pingAll() async {
    for (final server in List<VpnServer>.from(_servers)) {
      final ms = await _xray.ping(server, _settings);
      if (ms != null) _updateServer(server.copyWith(lastPingMs: ms));
    }
  }

  // ---------------- server management ----------------

  void selectServer(String id) {
    _selectedServerId = id;
    _storage.saveSelectedServerId(id);
    notifyListeners();
  }

  Future<void> removeServer(String id) async {
    _servers = _servers.where((s) => s.id != id).toList();
    if (_selectedServerId == id) {
      _selectedServerId = _servers.isNotEmpty ? _servers.first.id : null;
      await _storage.saveSelectedServerId(_selectedServerId);
    }
    await _storage.saveServers(_servers);
    notifyListeners();
  }

  Future<void> renameServer(String id, String newName) async {
    final index = _servers.indexWhere((s) => s.id == id);
    if (index == -1) return;
    _servers[index] = _servers[index].copyWith(name: newName);
    await _storage.saveServers(_servers);
    notifyListeners();
  }

  void _updateServer(VpnServer updated) {
    final index = _servers.indexWhere((s) => s.id == updated.id);
    if (index == -1) return;
    _servers[index] = updated;
    _storage.saveServers(_servers);
    notifyListeners();
  }

  Future<VpnServer> _commitNewServer(VpnServer server) async {
    _servers = [..._servers, server];
    _selectedServerId ??= server.id;
    await _storage.saveServers(_servers);
    await _storage.saveSelectedServerId(_selectedServerId);
    notifyListeners();
    return server;
  }

  // ---------------- import ----------------

  Future<VpnServer> addFromShareLink(String link) async {
    final server = ConfigParser.parseShareLink(link);
    return _commitNewServer(server);
  }

  Future<VpnServer> addFromRawJson(String json, {String? name}) async {
    final server = ConfigParser.parseRawJsonConfig(json, nameOverride: name);
    return _commitNewServer(server);
  }

  Future<List<VpnServer>> addFromSubscription(String url) async {
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw StateError('Subscription request failed (HTTP ${response.statusCode}).');
    }
    final parsed = ConfigParser.parseSubscription(response.body);
    for (final server in parsed) {
      await _commitNewServer(server);
    }
    final urls = await _storage.loadSubscriptionUrls();
    if (!urls.contains(url)) {
      await _storage.saveSubscriptionUrls([...urls, url]);
    }
    return parsed;
  }

  // ---------------- settings ----------------

  Future<void> updateSettings(SandbadnetSettings Function(SandbadnetSettings) update) async {
    _settings = update(_settings);
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _pingTimer?.cancel();
    _xray.dispose();
    super.dispose();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
