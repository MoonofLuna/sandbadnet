import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/server_card.dart';

class ServersScreen extends StatelessWidget {
  final VoidCallback onAdd;

  const ServersScreen({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final servers = state.servers;

    return SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Servers', style: SandType.display(size: 22)),
                const SizedBox(height: 4),
                Text(
                  '${servers.length} imported · tap to activate',
                  style: SandType.body(size: 12, color: SandColors.mist),
                ),
                const SizedBox(height: 18),
                if (servers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.dns_outlined, size: 36, color: SandColors.mistDim),
                          const SizedBox(height: 12),
                          Text('No servers yet', style: SandType.body(size: 14, weight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('Tap + to import a link, JSON, subscription or QR code.',
                              textAlign: TextAlign.center, style: SandType.body(size: 12, color: SandColors.mist)),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: servers.length,
                      itemBuilder: (context, i) {
                        final s = servers[i];
                        return ServerCard(
                          server: s,
                          selected: s.id == state.selectedServer?.id,
                          onTap: () => state.selectServer(s.id),
                          onDelete: () => state.removeServer(s.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: FloatingActionButton(
              onPressed: onAdd,
              backgroundColor: SandColors.sand,
              foregroundColor: SandColors.ink,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}
