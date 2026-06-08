import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// BPM 极简数字 — 大号、低字重
class BpmDisplay extends ConsumerWidget {
  const BpmDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bpm = ref.watch(metronomeProvider).config.bpm;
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
