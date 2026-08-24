import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const StatTile({super.key, required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: SandColors.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SandColors.panelLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: SandType.mono(size: 9, weight: FontWeight.w600, color: SandColors.mistDim)),
            const SizedBox(height: 3),
            Text(value, style: SandType.mono(size: 15, weight: FontWeight.w600, color: valueColor)),
          ],
        ),
      ),
    );
  }
}

/// Formats a bytes/sec throughput number the way the design prototype
/// does ("0.0 MB/s"), so Home screen code stays free of formatting logic.
String formatThroughput(int bytesPerSec) {
  final mb = bytesPerSec / (1024 * 1024);
  return '${mb.toStringAsFixed(1)} MB/s';
}

String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = two(d.inHours);
  final m = two(d.inMinutes.remainder(60));
  final s = two(d.inSeconds.remainder(60));
  return '$h:$m:$s';
}
