import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = state.settings;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Settings', style: SandType.display(size: 22)),
          const SizedBox(height: 4),
          Text('Sandbadnet · 1.0.0', style: SandType.body(size: 12, color: SandColors.mist)),
          const SizedBox(height: 8),
          _groupTitle('Connection'),
          _switchRow(
            title: 'Auto-connect',
            desc: 'Connect on device start',
            value: settings.autoConnect,
            onChanged: (v) => state.updateSettings((s) => s.copyWith(autoConnect: v)),
          ),
          _switchRow(
            title: 'Kill switch',
            desc: 'Block traffic if the tunnel drops',
            value: settings.killSwitch,
            onChanged: (v) => state.updateSettings((s) => s.copyWith(killSwitch: v)),
          ),
          _navRow(title: 'Per-app routing', desc: 'Choose which apps use the tunnel'),
          _groupTitle('Advanced networking'),
          _switchRow(
            title: 'Multiplexing (mux)',
            desc: 'Carry several streams over one connection — fewer handshakes, sometimes faster on lossy links',
            value: settings.muxEnabled,
            onChanged: (v) => state.updateSettings((s) => s.copyWith(muxEnabled: v)),
          ),
          if (settings.muxEnabled) _muxConcurrencyRow(context, settings, state),
          const SizedBox(height: 2),
          _fingerprintRow(context, settings, state),
          const SizedBox(height: 4),
          _switchRow(
            title: 'Fragment TLS handshake',
            desc: 'Slice the Client Hello so SNI-based DPI can\'t match it in one packet',
            value: settings.fragmentEnabled,
            onChanged: (v) => state.updateSettings((s) => s.copyWith(fragmentEnabled: v)),
          ),
          if (settings.fragmentEnabled) _fragmentPresetRow(context, settings, state),
          _groupTitle('Subscriptions'),
          _switchRow(
            title: 'Auto-refresh',
            desc: 'Refresh subscriptions periodically',
            value: settings.subscriptionAutoRefresh,
            onChanged: (v) => state.updateSettings((s) => s.copyWith(subscriptionAutoRefresh: v)),
          ),
          _groupTitle('About'),
          _navRow(title: 'Core version', desc: 'Xray-core (bundled via flutter_v2ray_client)'),
        ],
      ),
    );
  }

  Widget _muxConcurrencyRow(BuildContext context, SandbadnetSettings settings, AppState state) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Expanded(
            child: Text('Concurrency: ${settings.muxConcurrency} sub-connections',
                style: SandType.mono(size: 11, color: SandColors.mist)),
          ),
          _stepperButton(Icons.remove, () {
            if (settings.muxConcurrency > 1) {
              state.updateSettings((s) => s.copyWith(muxConcurrency: s.muxConcurrency - 1));
            }
          }),
          const SizedBox(width: 8),
          _stepperButton(Icons.add, () {
            if (settings.muxConcurrency < 128) {
              state.updateSettings((s) => s.copyWith(muxConcurrency: s.muxConcurrency + 1));
            }
          }),
        ],
      ),
    );
  }

  Widget _stepperButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: SandColors.panelRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: SandColors.panelLine),
        ),
        child: Icon(icon, size: 15, color: SandColors.linen),
      ),
    );
  }

  Widget _fingerprintRow(BuildContext context, SandbadnetSettings settings, AppState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TLS fingerprint (uTLS)', style: SandType.body(size: 14, weight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('Disguise the Client Hello as a real browser\'s', style: SandType.body(size: 11, color: SandColors.mist)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: kFingerprintOptions.map((fp) {
              final active = settings.fingerprint == fp;
              return GestureDetector(
                onTap: () => state.updateSettings((s) => s.copyWith(fingerprint: fp)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? SandColors.sand : SandColors.panelRaised,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: active ? SandColors.sand : SandColors.panelLine),
                  ),
                  child: Text(
                    fp,
                    style: SandType.mono(size: 11, weight: FontWeight.w600, color: active ? SandColors.ink : SandColors.mist),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _fragmentPresetRow(BuildContext context, SandbadnetSettings settings, AppState state) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: kFragmentPresets.entries.map((entry) {
          final active = settings.fragmentPreset == entry.key;
          return GestureDetector(
            onTap: () => state.updateSettings((s) => s.copyWith(fragmentPreset: entry.key)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: active ? SandColors.sand : SandColors.panelRaised,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: active ? SandColors.sand : SandColors.panelLine),
              ),
              child: Text(
                '${entry.key} (${entry.value['packets']})',
                style: SandType.mono(size: 11, weight: FontWeight.w600, color: active ? SandColors.ink : SandColors.mist),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _groupTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 4),
        child: Text(text.toUpperCase(), style: SandType.mono(size: 10, weight: FontWeight.w600, color: SandColors.sandDim)),
      );

  Widget _switchRow({required String title, required String desc, required bool value, required ValueChanged<bool> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: SandColors.panelLine))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SandType.body(size: 14, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(desc, style: SandType.body(size: 11, color: SandColors.mist)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _navRow({required String title, required String desc}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: SandColors.panelLine))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SandType.body(size: 14, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(desc, style: SandType.body(size: 11, color: SandColors.mist)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: SandColors.mistDim),
        ],
      ),
    );
  }
}
