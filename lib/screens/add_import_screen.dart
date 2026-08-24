import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../services/config_parser.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

enum _ImportTab { link, json, subscription, qr }

class AddImportScreen extends StatefulWidget {
  const AddImportScreen({super.key});

  @override
  State<AddImportScreen> createState() => _AddImportScreenState();
}

class _AddImportScreenState extends State<AddImportScreen> {
  _ImportTab _tab = _ImportTab.link;

  final _linkController = TextEditingController();
  final _jsonController = TextEditingController();
  final _subController = TextEditingController();

  VpnServerPreview? _preview;
  String? _parseError;
  bool _busy = false;

  @override
  void dispose() {
    _linkController.dispose();
    _jsonController.dispose();
    _subController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Import config', style: SandType.display(size: 22)),
            const SizedBox(height: 4),
            Text('Paste a link, a raw config, or a subscription', style: SandType.body(size: 12, color: SandColors.mist)),
            const SizedBox(height: 16),
            _tabBar(),
            const SizedBox(height: 14),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
    );
  }

  Widget _tabBar() {
    Widget tabButton(_ImportTab tab, String label) {
      final active = _tab == tab;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() {
            _tab = tab;
            _preview = null;
            _parseError = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? SandColors.sand : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Text(label, style: SandType.body(size: 11, weight: FontWeight.w700, color: active ? SandColors.ink : SandColors.mist)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SandColors.panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SandColors.panelLine),
      ),
      child: Row(
        children: [
          tabButton(_ImportTab.link, 'Link'),
          tabButton(_ImportTab.json, 'JSON'),
          tabButton(_ImportTab.subscription, 'Subscription'),
          tabButton(_ImportTab.qr, 'QR'),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_tab) {
      case _ImportTab.link:
        return _linkTab();
      case _ImportTab.json:
        return _jsonTab();
      case _ImportTab.subscription:
        return _subscriptionTab();
      case _ImportTab.qr:
        return _qrTab();
    }
  }

  // ---------------- LINK ----------------

  Widget _linkTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _linkController,
            maxLines: 4,
            style: SandType.mono(size: 12, color: SandColors.linen),
            decoration: const InputDecoration(hintText: 'vless://…  vmess://…  trojan://…  ss://…'),
          ),
          const SizedBox(height: 8),
          Text('Supports vless / vmess (legacy base64 & standard) / trojan / ss share links.',
              style: SandType.body(size: 11, color: SandColors.mistDim)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : () => _tryParseLink(_linkController.text),
            child: const Text('Parse & preview'),
          ),
          if (_preview != null) _previewCard(),
          if (_parseError != null) _errorText(_parseError!),
          if (_preview != null) ...[
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _busy ? null : () => _commitLink(_linkController.text), child: const Text('Add server')),
          ],
        ],
      ),
    );
  }

  void _tryParseLink(String text) {
    try {
      final server = ConfigParser.parseShareLink(text);
      setState(() {
        _preview = VpnServerPreview(protocol: server.protocol.label, name: server.name, host: server.host, port: server.port);
        _parseError = null;
      });
    } catch (e) {
      setState(() {
        _preview = null;
        _parseError = e.toString();
      });
    }
  }

  Future<void> _commitLink(String text) async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().addFromShareLink(text);
      if (mounted) {
        _linkController.clear();
        setState(() {
          _preview = null;
          _parseError = null;
        });
        _showAdded();
      }
    } catch (e) {
      setState(() => _parseError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------------- JSON ----------------

  Widget _jsonTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _jsonController,
            maxLines: 8,
            style: SandType.mono(size: 12, color: SandColors.linen),
            decoration: const InputDecoration(hintText: '{ "outbounds": [{ "protocol": "vless", "settings": {} }] }'),
          ),
          const SizedBox(height: 8),
          Text('Paste a full Xray-core outbound / config JSON.', style: SandType.body(size: 11, color: SandColors.mistDim)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await context.read<AppState>().addFromRawJson(_jsonController.text);
                      if (mounted) {
                        _jsonController.clear();
                        setState(() => _parseError = null);
                        _showAdded();
                      }
                    } catch (e) {
                      setState(() => _parseError = e.toString());
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: const Text('Validate & add'),
          ),
          if (_parseError != null) _errorText(_parseError!),
        ],
      ),
    );
  }

  // ---------------- SUBSCRIPTION ----------------

  Widget _subscriptionTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _subController,
            style: SandType.mono(size: 12, color: SandColors.linen),
            decoration: const InputDecoration(hintText: 'https://example.com/sub/a1b2c3'),
          ),
          const SizedBox(height: 8),
          Text('Fetches a base64 list of links; re-run any time to refresh.', style: SandType.body(size: 11, color: SandColors.mistDim)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() {
                      _busy = true;
                      _parseError = null;
                    });
                    try {
                      final added = await context.read<AppState>().addFromSubscription(_subController.text.trim());
                      if (mounted) _showAdded(count: added.length);
                    } catch (e) {
                      setState(() => _parseError = e.toString());
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Fetch subscription'),
          ),
          if (_parseError != null) _errorText(_parseError!),
        ],
      ),
    );
  }

  // ---------------- QR ----------------

  Widget _qrTab() {
    return _QrScanPane(
      onDetected: (raw) {
        try {
          ConfigParser.parseShareLink(raw); // validate before switching tabs
          setState(() {
            _tab = _ImportTab.link;
            _linkController.text = raw;
          });
          _tryParseLink(raw);
        } catch (_) {
          // Ignore codes that aren't a recognized share link and keep scanning.
        }
      },
    );
  }

  // ---------------- shared bits ----------------

  Widget _previewCard() {
    final p = _preview!;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: SandColors.ink2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SandColors.panelLine, style: BorderStyle.solid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Protocol', p.protocol),
          _row('Remark', p.name),
          _row('Host', p.host),
          _row('Port', p.port),
          const SizedBox(height: 4),
          Text('✓ Parsed — ready to save to Servers', style: SandType.body(size: 11, weight: FontWeight.w600, color: SandColors.sage)),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: SandType.body(size: 12, color: SandColors.mistDim)),
            Flexible(child: Text(v, textAlign: TextAlign.right, style: SandType.mono(size: 12, color: SandColors.linen))),
          ],
        ),
      );

  Widget _errorText(String message) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(message, style: SandType.body(size: 12, color: SandColors.rust)),
      );

  void _showAdded({int count = 1}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(count == 1 ? 'Server added.' : '$count servers added.')),
    );
  }
}

class VpnServerPreview {
  final String protocol;
  final String name;
  final String host;
  final String port;

  const VpnServerPreview({required this.protocol, required this.name, required this.host, required this.port});
}

/// The QR tab's camera view. Kept as its own small widget since it owns a
/// [MobileScannerController] lifecycle distinct from the rest of the screen.
class _QrScanPane extends StatefulWidget {
  final ValueChanged<String> onDetected;

  const _QrScanPane({required this.onDetected});

  @override
  State<_QrScanPane> createState() => _QrScanPaneState();
}

class _QrScanPaneState extends State<_QrScanPane> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.normal);
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: SandColors.sandDim, width: 1.5), borderRadius: BorderRadius.circular(16)),
        child: AspectRatio(
          aspectRatio: 1,
          child: MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_handled) return;
              final value = capture.barcodes.firstOrNull?.rawValue;
              if (value == null) return;
              _handled = true;
              widget.onDetected(value);
              Future.delayed(const Duration(milliseconds: 800), () => _handled = false);
            },
            errorBuilder: (context, error) => Container(
              color: SandColors.ink2,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(20),
              child: Text(
                'Camera unavailable: ${error.errorCode.name}. Point the camera at a config QR code once permission is granted.',
                textAlign: TextAlign.center,
                style: SandType.body(size: 12, color: SandColors.mist),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
