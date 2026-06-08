import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 拍号选择 — 极简下拉
class TimeSignatureBar extends ConsumerWidget {
  const TimeSignatureBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final current = state.config.signature;
    final theme = Theme.of(context);

    return PopupMenuButton<TimeSignature>(
      offset: const Offset(0, 44),
      onSelected: (sig) =>
          ref.read(metronomeProvider.notifier).setSignature(sig),
      itemBuilder: (_) => TimeSignature.presets.map((ts) {
        final isSelected = ts == current;
        return PopupMenuItem(
          value: ts,
          child: Row(
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${ts.displayName}  ${ts.chineseName}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.displayName,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              current.chineseName,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.expand_more,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
