import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 播放/暂停按钮 — 只在状态切换时重建
class ControlButtons extends ConsumerWidget {
  const ControlButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(metronomeProvider.select((s) => s.status));
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);
    final playing = status == EngineStatus.running;

    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      child: GestureDetector(
        onTap: () => notifier.toggle(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: playing
                  ? theme.colorScheme.primary.withOpacity(0.5)
                  : theme.colorScheme.onSurface.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Icon(
            playing ? Icons.pause : Icons.play_arrow_rounded,
            size: 32,
            color: playing
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}
