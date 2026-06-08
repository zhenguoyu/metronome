import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 小节进度 — 一排微点
class BeatIndicator extends ConsumerWidget {
  const BeatIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final n = state.config.signature.numerator;
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(n, (i) {
        final active = i == state.currentBeat;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 14 : 4,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: active
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        );
      }),
    );
  }
}
