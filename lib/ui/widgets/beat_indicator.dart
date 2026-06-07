import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 小节拍点进度指示器 — 一排圆点显示当前在小节中的位置
class BeatIndicator extends ConsumerWidget {
  const BeatIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final signature = state.config.signature;
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(signature.numerator, (index) {
        final isCurrent = index == state.currentBeat;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            width: isCurrent ? 12.0 : 8.0,
            height: isCurrent ? 12.0 : 8.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCurrent
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surfaceVariant,
              border: isCurrent
                  ? Border.all(color: theme.colorScheme.primary, width: 2)
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
