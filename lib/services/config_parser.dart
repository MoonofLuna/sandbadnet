import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../models/vpn_server.dart';
import 'storage_service.dart';

class ConfigParseException implements Exception {
  final String message;
  ConfigParseException(this.message);
  @override
  String toString() => message;
}

/// Turns whatever a user pastes, scans or fetches (share links, raw
/// Xray-core JSON, or a subscription body) into [VpnServer] entries.
///
/// The original text is always preserved in [VpnServer.rawLink] — that's
/// what gets handed to the Xray backend to build the real outbound. The
/// fields parsed here (host/port/protocol/remark) exist only to render the
/// server list; re-deriving a full outbound config ourselves for every
/// transport/security combination (reality, grpc, xhttp, ...) would just be
/// a second, easier-to-break implementation of the same spec Xray already
/// implements correctly.
class ConfigParser {
  ConfigParser._();

  static const _uuid = Uuid();

  static VpnServer parseShareLink(String rawLink) {
    final trimmed = rawLink.trim();
    if (trimmed.isEmpty) {
      throw ConfigParseException('Empty link.');
    }
    final schemeEnd = trimmed.indexOf('://');
    if (schemeEnd == -1) {
      throw ConfigParseException('Not a recognized share link (missing "://").');
    }
    final scheme = trimmed.substring(0, schemeEnd).toLowerCase();

    switch (scheme) {
      case 'vmess':
        return _parseVmess(trimmed);
      case 'vless':
        return _parseUriStyle(trimmed, ServerProtocol.vless);
      case 'trojan':
        return _parseUriStyle(trimmed, ServerProtocol.trojan);
      case 'ss':
        return _parseShadowsocks(trimmed);
      default:
        throw ConfigParseException('Unsupported scheme "$scheme://" — expected vless, vmess, trojan or ss.');
    }
  }

  static VpnServer _parseVmess(String link) {
    final body = link.substring('vmess://'.length);

    // Newer vmess links look like vless/trojan (uuid@host:port?...). The
    // legacy — and still most common — form is a bare base64 JSON blob
    // with no "@" before the query/fragment.
    final looksUriStyle = body.split(RegExp(r'[?#]')).first.contains('@');
    if (looksUriStyle) {
      return _parseUriStyle(link, ServerProtocol.vmess);
    }

    late final Map<String, dynamic> json;
    try {
      final decoded = _b64Decode(body.split('#').first);
      json = jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      throw ConfigParseException('Could not decode vmess:// payload as base64 JSON.');
    }

    final host = (json['add'] ?? '').toString();
    final port = (json['port'] ?? '').toString();
    if (host.isEmpty || port.isEmpty) {
      throw ConfigParseException('vmess config is missing "add" or "port".');
    }

    return VpnServer(
      id: _uuid.v4(),
      name: (json['ps'] ?? '$host:$port').toString(),
      host: host,
      port: port,
      protocol: ServerProtocol.vmess,
      rawLink: link,
    );
  }

  static VpnServer _parseUriStyle(String link, ServerProtocol protocol) {
    final Uri uri;
    try {
      uri = Uri.parse(link);
    } catch (e) {
      throw ConfigParseException('Malformed ${protocol.label} link: $e');
    }
    if (uri.host.isEmpty || uri.port == 0) {
      throw ConfigParseException('${protocol.label} link is missing a host or port.');
    }
    final remark = uri.fragment.isNotEmpty ? Uri.decodeComponent(uri.fragment) : '${uri.host}:${uri.port}';

    return VpnServer(
      id: _uuid.v4(),
      name: remark,
      host: uri.host,
      port: uri.port.toString(),
      protocol: protocol,
      rawLink: link,
    );
  }

  static VpnServer _parseShadowsocks(String link) {
    final body = link.substring('ss://'.length);
    final hashSplit = body.split('#');
    final beforeHash = hashSplit.first;
    final remark = hashSplit.length > 1 ? Uri.decodeComponent(hashSplit.sublist(1).join('#')) : null;

    // SIP002: ss://BASE64(method:password)@host:port[?plugin=...]
    if (beforeHash.contains('@')) {
      final atIndex = beforeHash.lastIndexOf('@');
      final hostPort = beforeHash.substring(atIndex + 1).split('?').first;
      final parts = hostPort.split(':');
      if (parts.length < 2 || parts[1].isEmpty) {
        throw ConfigParseException('ss:// link is missing a port.');
      }
      return VpnServer(
        id: _uuid.v4(),
        name: remark ?? '${parts[0]}:${parts[1]}',
        host: parts[0],
        port: parts[1],
        protocol: ServerProtocol.shadowsocks,
        rawLink: link,
      );
    }

    // Legacy: ss://BASE64(method:password@host:port)
    final String decoded;
    try {
      decoded = _b64Decode(beforeHash);
    } catch (e) {
      throw ConfigParseException('Could not decode ss:// payload as base64.');
    }
    final atIndex = decoded.lastIndexOf('@');
    if (atIndex == -1) {
      throw ConfigParseException('Decoded ss:// payload is missing "@host:port".');
    }
    final hostPort = decoded.substring(atIndex + 1);
    final parts = hostPort.split(':');
    if (parts.length < 2 || parts[1].isEmpty) {
      throw ConfigParseException('Decoded ss:// payload is missing a port.');
    }
    return VpnServer(
      id: _uuid.v4(),
      name: remark ?? '${parts[0]}:${parts[1]}',
      host: parts[0],
      port: parts[1],
      protocol: ServerProtocol.shadowsocks,
      rawLink: link,
    );
  }

  /// Validates a raw Xray-core JSON config and extracts a display
  /// name/host/port from its first outbound, if present.
  static VpnServer parseRawJsonConfig(String rawJson, {String? nameOverride}) {
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(rawJson) as Map<String, dynamic>;
    } catch (e) {
      throw ConfigParseException("That isn't valid JSON: $e");
    }

    final outbounds = json['outbounds'];
    if (outbounds is! List || outbounds.isEmpty) {
      throw ConfigParseException('Config has no "outbounds" array.');
    }
    final first = outbounds.first as Map<String, dynamic>;
    final protocolName = (first['protocol'] ?? 'unknown').toString();
    final protocol = ServerProtocol.values.firstWhere(
      (p) => p.name == protocolName,
      orElse: () => ServerProtocol.unknown,
    );

    var host = '', port = '';
    final settings = first['settings'];
    if (settings is Map) {
      final serverList = settings['vnext'] ?? settings['servers'];
      if (serverList is List && serverList.isNotEmpty) {
        final server = serverList.first as Map;
        host = (server['address'] ?? '').toString();
        port = (server['port'] ?? '').toString();
      }
    }

    return VpnServer(
      id: _uuid.v4(),
      name: nameOverride ?? (host.isNotEmpty ? '$host:$port' : 'Imported config'),
      host: host,
      port: port,
      protocol: protocol,
      rawLink: rawJson,
    );
  }

  /// Parses a subscription body: typically a base64 blob of newline-
  /// separated share links, occasionally already-decoded plain text.
  static List<VpnServer> parseSubscription(String body) {
    var text = body.trim();
    final looksLikeLinks = text.startsWith('vless://') ||
        text.startsWith('vmess://') ||
        text.startsWith('trojan://') ||
        text.startsWith('ss://');

    if (!looksLikeLinks) {
      try {
        text = _b64Decode(text);
      } catch (_) {
        // Some subscriptions are plain text already; fall through and
        // try to parse it as-is below.
      }
    }

    final links = text.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty);

    final servers = <VpnServer>[];
    final errors = <String>[];
    for (final link in links) {
      try {
        servers.add(parseShareLink(link));
      } catch (e) {
        errors.add('$link: $e');
      }
    }

    if (servers.isEmpty) {
      throw ConfigParseException(
        errors.isEmpty ? 'Subscription is empty.' : 'Could not parse any server from the subscription (${errors.length} line(s) failed).',
      );
    }
    return servers;
  }

  static const _fragmentTag = 'sandbadnet-fragment';
  static const _muxCapableProtocols = {'vless', 'vmess', 'trojan'};

  /// Layers mux / uTLS fingerprint / fragment onto an already-complete
  /// Xray-core JSON config — whether that config came from
  /// `V2ray.parseFromURL(...).getFullConfiguration()` or was pasted in
  /// directly on the JSON import tab. Operating on the plain JSON (rather
  /// than on `flutter_v2ray_client`'s internal Dart objects) keeps this
  /// independent of that plugin's exact field names, which — per the
  /// README's "Xray backend notes" — can drift between plugin versions.
  ///
  /// Schema for each feature is Xray-core's own, cross-checked against the
  /// official config reference (https://xtls.github.io/en/config/) and the
  /// Android clients that popularized this pattern (2dust/v2rayNG and its
  /// forks, e.g. patterniha/PattNG):
  /// - `mux`: object on the proxy outbound itself (`enabled`, `concurrency`).
  /// - fingerprint: `streamSettings.tlsSettings.fingerprint` (or
  ///   `realitySettings.fingerprint` under REALITY) — a uTLS client-hello
  ///   impersonation preset such as "chrome" or "firefox".
  /// - fragment: a second `freedom` outbound carrying a `fragment` block
  ///   (`packets`/`length`/`interval`), wired in via
  ///   `streamSettings.sockopt.dialerProxy` on the proxy outbound so the
  ///   TLS handshake (or first data packets) gets sliced before it hits
  ///   the wire — the standard anti-DPI trick for SNI-based blocking.
  ///
  /// Convention (matching the plugin and every config above): the *first*
  /// entry in `outbounds` is the active proxy hop; `direct`/`blackhole`
  /// follow it. If that shape doesn't hold — e.g. a hand-written JSON
  /// config with something unusual up front — this quietly leaves it
  /// alone rather than guessing.
  static String applyAdvancedSettings(String configJson, SandbadnetSettings settings) {
    if (!settings.muxEnabled && settings.fingerprint == 'off' && !settings.fragmentEnabled) {
      return configJson;
    }

    final Map<String, dynamic> cfg;
    try {
      cfg = jsonDecode(configJson) as Map<String, dynamic>;
    } catch (_) {
      return configJson;
    }

    final outboundsRaw = cfg['outbounds'];
    if (outboundsRaw is! List || outboundsRaw.isEmpty) return configJson;
    final outbounds = outboundsRaw.cast<Map<String, dynamic>>();
    final proxy = outbounds.first;
    final protocol = (proxy['protocol'] ?? '').toString();

    if (settings.muxEnabled && _muxCapableProtocols.contains(protocol)) {
      proxy['mux'] = {'enabled': true, 'concurrency': settings.muxConcurrency};
    }

    if (settings.fingerprint != 'off') {
      final stream = (proxy['streamSettings'] ??= <String, dynamic>{}) as Map<String, dynamic>;
      final security = (stream['security'] ?? '').toString();
      if (security == 'tls' || security == 'reality') {
        final key = security == 'reality' ? 'realitySettings' : 'tlsSettings';
        final sec = (stream[key] ??= <String, dynamic>{}) as Map<String, dynamic>;
        sec['fingerprint'] = settings.fingerprint;
      }
    }

    outbounds.removeWhere((o) => o['tag'] == _fragmentTag);
    if (settings.fragmentEnabled) {
      final stream = (proxy['streamSettings'] ??= <String, dynamic>{}) as Map<String, dynamic>;
      final sockopt = (stream['sockopt'] ??= <String, dynamic>{}) as Map<String, dynamic>;
      sockopt['dialerProxy'] = _fragmentTag;
      sockopt['tcpNoDelay'] = true; // stops the kernel coalescing fragments back together

      final preset = kFragmentPresets[settings.fragmentPreset] ?? kFragmentPresets['standard']!;
      outbounds.add({
        'tag': _fragmentTag,
        'protocol': 'freedom',
        'settings': {
          'domainStrategy': 'AsIs',
          'fragment': {
            'packets': preset['packets'],
            'length': preset['length'],
            'interval': preset['interval'],
          },
        },
      });
    }

    cfg['outbounds'] = outbounds;
    return const JsonEncoder.withIndent('  ').convert(cfg);
  }

  static String _b64Decode(String input) {
    var s = input.trim().replaceAll('-', '+').replaceAll('_', '/');
    while (s.length % 4 != 0) {
      s += '=';
    }
    return utf8.decode(base64.decode(s));
  }
}
