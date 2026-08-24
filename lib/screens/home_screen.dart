import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/xray_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/connect_ring.dart';
import '../widgets/stat_tile.dart';
import '../widgets/status_pill.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tunnel = state.tunnel;
    final connected = tunnel.state == TunnelState.connected;
    final busy = tunnel.state == TunnelState.connecting || tunnel.state == TunnelState.disconnecting;
    final server = state.selectedServer;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: StatusPill(text: tunnel.state.name, active: connected),
            ),
            if (state.lastError != null) ...[
              const SizedBox(height: 10),
              Text(state.lastError!, style: SandType.body(size: 12, color: SandColors.rust)),
            ],
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 18),
                  ConnectRing(
                    connected: connected,
                    busy: busy,
                    onTap: state.toggleConnection,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    formatDuration(tunnel.duration),
                    style: SandType.mono(size: 26, weight: FontWeight.w600, color: connected ? SandColors.sandBright : SandColors.mistDim),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (server != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SandColors.panelRaised,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SandColors.panelLine),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        gradient: const LinearGradient(colors: [SandColors.sand, SandColors.ember]),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(server.name, style: SandType.body(size: 14, weight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                            '${server.protocol.label.toLowerCase()} · ${server.lastPingMs != null ? '${server.lastPingMs}ms' : 'not probed'}',
                            style: SandType.mono(size: 11, color: SandColors.mist),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: SandColors.mistDim),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SandColors.panelRaised,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SandColors.panelLine, style: BorderStyle.solid),
                ),
                child: Text(
                  'No server selected yet — import one from the Add tab.',
                  style: SandType.body(size: 13, color: SandColors.mist),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatTile(label: 'Download', value: formatThroughput(tunnel.downloadBytesPerSec), valueColor: SandColors.sage),
                const SizedBox(width: 10),
                StatTile(label: 'Upload', value: formatThroughput(tunnel.uploadBytesPerSec), valueColor: SandColors.sand),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
