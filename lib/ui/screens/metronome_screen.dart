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

/// 主节拍器页面 — 传统仪表盘布局
class MetronomeScreen extends ConsumerWidget {
  const MetronomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('古筝节拍器'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const TimeSignatureBar(),
            const Spacer(),
            const Expanded(
              flex: 3,
              child: Center(child: BeatCircle()),
            ),
            const Spacer(),
            const BpmDisplay(),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: BpmSlider(),
            ),
            const SizedBox(height: 16),
            const BeatIndicator(),
            const SizedBox(height: 4),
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
      builder: (context) => _SettingsSheet(),
    );
  }
}

/// 节拍精度实时显示 — 漂移偏差(ms)
class _DriftDisplay extends ConsumerWidget {
  const _DriftDisplay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final drift = state.driftMs;
    final isRunning = state.status == EngineStatus.running;
    final theme = Theme.of(context);

    if (drift == null) return const SizedBox(height: 18);

    final absDrift = drift.abs();
    final color = absDrift < 5
        ? Colors.green
        : absDrift < 10
            ? Colors.orange
            : Colors.red;
    final sign = drift >= 0 ? '+' : '';

    return SizedBox(
      height: 18,
      child: isRunning
          ? Text(
              '时差: ${sign}${drift.toStringAsFixed(1)}ms',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          : null,
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('设置', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('闪光灯闪烁'),
            subtitle: const Text('强拍时闪烁屏幕'),
            value: state.config.flashEnabled,
            onChanged: (v) => notifier.setFlash(v),
          ),
          SwitchListTile(
            title: const Text('震动提示'),
            subtitle: const Text('强拍时震动'),
            value: state.config.vibrateEnabled,
            onChanged: (v) => notifier.setVibrate(v),
          ),
        ],
      ),
    );
  }
}
