import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/ui/widgets/beat_circle.dart';
import 'package:metronome/ui/widgets/beat_indicator.dart';
import 'package:metronome/ui/widgets/bpm_display.dart';
import 'package:metronome/ui/widgets/bpm_slider.dart';
import 'package:metronome/ui/widgets/control_buttons.dart';
import 'package:metronome/ui/widgets/time_signature_bar.dart';
import 'package:metronome/state/metronome_notifier.dart';

class MetronomeScreen extends ConsumerWidget {
  const MetronomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('七七的节拍器'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            const TimeSignatureBar(),
            const SizedBox(height: 8),
            const Expanded(
              flex: 10,
              child: Center(child: BeatCircle()),
            ),
            const SizedBox(height: 8),
            const BpmDisplay(),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 48),
              child: BpmSlider(),
            ),
            const SizedBox(height: 12),
            const BeatIndicator(),
            const _DriftDisplay(),
            const ControlButtons(),
          ],
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => const _SettingsSheet(),
    );
  }
}

/// 精度显示
class _DriftDisplay extends ConsumerWidget {
  const _DriftDisplay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final drift = state.driftMs;
    if (drift == null) return const SizedBox(height: 20);
    final theme = Theme.of(context);
    final abs = drift.abs();
    final color = abs < 5
        ? theme.colorScheme.primary
        : abs < 10
            ? const Color(0xFFC9A060)
            : const Color(0xFFD9856B);
    final sign = drift >= 0 ? '+' : '';

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Opacity(
        opacity: state.status == EngineStatus.running ? 0.6 : 0.0,
        child: Text(
          '$sign${drift.toStringAsFixed(1)} ms',
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// 设置面板
class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32, height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('设置',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            _SettingRow(
              label: '闪光灯闪烁',
              subtitle: '强拍时闪烁屏幕',
              value: state.config.flashEnabled,
              onChanged: notifier.setFlash,
            ),
            _SettingRow(
              label: '震动提示',
              subtitle: '强拍时震动',
              value: state.config.vibrateEnabled,
              onChanged: notifier.setVibrate,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('音量', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface)),
                const Spacer(),
                Text('${(state.config.masterVolume * 100).round()}%',
                  style: theme.textTheme.labelSmall),
              ],
            ),
            Slider(
              min: 0.0,
              max: 3.0,
              divisions: 300,
              value: state.config.masterVolume,
              onChanged: notifier.setMasterVolume,
              activeColor: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SettingRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(subtitle, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }
}
