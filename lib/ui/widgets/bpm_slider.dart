import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// BPM 滑杆 + 微调按钮
class BpmSlider extends ConsumerWidget {
  const BpmSlider({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);
    final bpm = state.config.bpm;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.colorScheme.primary,
            inactiveTrackColor: theme.colorScheme.surfaceVariant,
            thumbColor: theme.colorScheme.primary,
            overlayColor: theme.colorScheme.primary.withOpacity(0.1),
          ),
          child: Slider(
            min: 20,
            max: 300,
            divisions: 280,
            value: bpm.toDouble(),
            onChanged: (value) => notifier.setBpm(value.round()),
          ),
        ),
        // 微调按钮行
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _BpmButton(label: '-5', onTap: () => notifier.setBpm(bpm - 5)),
            const SizedBox(width: 8),
            _BpmButton(label: '-1', onTap: () => notifier.setBpm(bpm - 1)),
            const SizedBox(width: 16),
            Text(
              '$bpm',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 16),
            _BpmButton(label: '+1', onTap: () => notifier.setBpm(bpm + 1)),
            const SizedBox(width: 8),
            _BpmButton(label: '+5', onTap: () => notifier.setBpm(bpm + 5)),
          ],
        ),
      ],
    );
  }
}

class _BpmButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _BpmButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceVariant,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
