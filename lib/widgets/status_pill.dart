import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  final String text;
  final bool active;

  const StatusPill({super.key, required this.text, required this.active});

  @override
  Widget build(BuildContext context) {
    final color = active ? SandColors.sage : SandColors.mistDim;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: SandColors.panelRaised,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: active ? SandColors.sage.withValues(alpha: 0.35) : SandColors.panelLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: active ? [BoxShadow(color: color, blurRadius: 6)] : null,
            ),
          ),
          const SizedBox(width: 7),
          Text(text, style: SandType.mono(size: 10, weight: FontWeight.w600, color: active ? SandColors.sage : SandColors.mist)),
        ],
      ),
    );
  }
}
