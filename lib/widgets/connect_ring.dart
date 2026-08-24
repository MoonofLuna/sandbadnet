import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The big circular connect control on the Home screen — mirrors the
/// `.ring` element in the HTML design prototype: two static hairline
/// rings, a pulsing ember ring that only animates while connected, and a
/// solid core with a beacon glyph + label.
class ConnectRing extends StatefulWidget {
  final bool connected;
  final bool busy;
  final VoidCallback onTap;

  const ConnectRing({super.key, required this.connected, required this.busy, required this.onTap});

  @override
  State<ConnectRing> createState() => _ConnectRingState();
}

class _ConnectRingState extends State<ConnectRing> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.connected ? SandColors.ember : SandColors.panelLine;

    return GestureDetector(
      onTap: widget.busy ? null : widget.onTap,
      child: SizedBox(
        width: 190,
        height: 190,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _hairlineRing(190),
            _hairlineRing(158),
            if (widget.connected)
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final t = _pulse.value;
                  return Opacity(
                    opacity: (1 - t) * 0.55,
                    child: Transform.scale(
                      scale: 0.82 + t * 0.36,
                      child: _hairlineRing(190, color: SandColors.ember, width: 1.4),
                    ),
                  );
                },
              ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [SandColors.panelRaised, SandColors.ink2],
                ),
                border: Border.all(color: borderColor, width: 1.2),
                boxShadow: widget.connected
                    ? [BoxShadow(color: SandColors.ember.withValues(alpha: 0.45), blurRadius: 32, spreadRadius: 1)]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 30,
                    color: widget.busy
                        ? SandColors.sandDim
                        : (widget.connected ? SandColors.sandBright : SandColors.mist),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.busy
                        ? (widget.connected ? 'Disconnecting…' : 'Connecting…')
                        : (widget.connected ? 'Connected' : 'Tap to connect'),
                    textAlign: TextAlign.center,
                    style: SandType.display(
                      size: 13,
                      weight: FontWeight.w600,
                      color: widget.connected ? SandColors.linen : SandColors.mist,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hairlineRing(double size, {Color? color, double width = 1}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color ?? SandColors.panelLine, width: width),
        ),
      );
}
