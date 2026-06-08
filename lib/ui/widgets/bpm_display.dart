import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// BPM 静态数字 — 只在速度改变时重建，不会随节拍闪烁
class BpmDisplay extends ConsumerWidget {
  const BpmDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // select: 只监听 bpm，ignore 节拍变化
    final bpm = ref.watch(metronomeProvider.select((s) => s.config.bpm));
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '♩',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 16,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$bpm',
          style: TextStyle(
            fontSize: 72,
            fontWeight: FontWeight.w200,
            letterSpacing: -4,
            color: theme.colorScheme.onSurface,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}
