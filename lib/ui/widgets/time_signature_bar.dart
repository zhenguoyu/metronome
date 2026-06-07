import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 拍号显示与选择栏
class TimeSignatureBar extends ConsumerWidget {
  const TimeSignatureBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final current = state.config.signature;
    final theme = Theme.of(context);

    return PopupMenuButton<TimeSignature>(
      onSelected: (signature) {
        ref.read(metronomeProvider.notifier).setSignature(signature);
      },
      itemBuilder: (context) => TimeSignature.presets.map((ts) {
        return PopupMenuItem(
          value: ts,
          child: Text('${ts.displayName}  ${ts.chineseName}'),
        );
      }).toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.displayName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              current.chineseName,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
