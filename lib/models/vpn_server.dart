enum ServerProtocol { vless, vmess, trojan, shadowsocks, unknown }

extension ServerProtocolLabel on ServerProtocol {
  String get label {
    switch (this) {
      case ServerProtocol.vless:
        return 'VLESS';
      case ServerProtocol.vmess:
        return 'VMESS';
      case ServerProtocol.trojan:
        return 'TROJAN';
      case ServerProtocol.shadowsocks:
        return 'SS';
      case ServerProtocol.unknown:
        return '?';
    }
  }
}

/// A single imported server entry. [rawLink] is kept verbatim so we can
/// hand it straight to the Xray backend (which knows how to turn a share
/// link into a full outbound config) without re-deriving it from our own
/// parsed fields — those are for display only.
class VpnServer {
  final String id;
  final String name;
  final String host;
  final String port;
  final ServerProtocol protocol;
  final String rawLink;
  final int? lastPingMs;

  const VpnServer({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.protocol,
    required this.rawLink,
    this.lastPingMs,
  });

  VpnServer copyWith({String? name, int? lastPingMs}) => VpnServer(
        id: id,
        name: name ?? this.name,
        host: host,
        port: port,
        protocol: protocol,
        rawLink: rawLink,
        lastPingMs: lastPingMs ?? this.lastPingMs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        'protocol': protocol.name,
        'rawLink': rawLink,
        'lastPingMs': lastPingMs,
      };

  factory VpnServer.fromJson(Map<String, dynamic> json) => VpnServer(
        id: json['id'] as String,
        name: json['name'] as String,
        host: json['host'] as String,
        port: json['port'] as String,
        protocol: ServerProtocol.values.firstWhere(
          (p) => p.name == json['protocol'],
          orElse: () => ServerProtocol.unknown,
        ),
        rawLink: json['rawLink'] as String,
        lastPingMs: json['lastPingMs'] as int?,
      );
}
