import 'package:flutter/material.dart';

import '../models/vpn_server.dart';
import '../theme/app_theme.dart';

class ServerCard extends StatelessWidget {
  final VpnServer server;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const ServerCard({
    super.key,
    required this.server,
    required this.selected,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pingColor = server.lastPingMs == null
        ? SandColors.mistDim
        : (server.lastPingMs! < 120 ? SandColors.sage : SandColors.sand);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF241C15) : SandColors.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? SandColors.ember : SandColors.panelLine),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: SandColors.sand, borderRadius: BorderRadius.circular(6)),
              child: Text(server.protocol.label, style: SandType.mono(size: 10, weight: FontWeight.w700, color: SandColors.ink)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(server.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.body(size: 14, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${server.host}:${server.port}', maxLines: 1, overflow: TextOverflow.ellipsis, style: SandType.mono(size: 11, color: SandColors.mist)),
                ],
              ),
            ),
            if (server.lastPingMs != null) ...[
              Text('${server.lastPingMs}ms', style: SandType.mono(size: 12, color: selected ? SandColors.sandBright : pingColor)),
              const SizedBox(width: 6),
            ],
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: SandColors.mistDim),
                onPressed: onDelete,
                splashRadius: 18,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}
