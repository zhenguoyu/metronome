import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';
import 'package:metronome/state/metronome_state.dart';

/// 中央动态拍点圆 — 核心视觉反馈组件
class BeatCircle extends ConsumerStatefulWidget {
  const BeatCircle({super.key});

  @override
  ConsumerState<BeatCircle> createState() => _BeatCircleState();
}

class _BeatCircleState extends ConsumerState<BeatCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(metronomeProvider);
    final theme = Theme.of(context);

    _updateAnimation(state);

    final beatColor = _beatColor(state, theme);
    final size = _beatSize(state);
    final isActive = state.status == EngineStatus.running;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: beatColor,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: beatColor.withOpacity(0.4),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      },
    );
  }

  void _updateAnimation(MetronomeState state) {
    if (state.status == EngineStatus.running) {
      _animationController.repeat(reverse: true);
    } else {
      _animationController.stop();
      _animationController.value = 0;
    }
  }

  Color _beatColor(MetronomeState state, ThemeData theme) {
    if (state.status == EngineStatus.idle) {
      return theme.colorScheme.surfaceVariant;
    }
    if (state.status == EngineStatus.paused) {
      return theme.colorScheme.surfaceVariant.withOpacity(0.5);
    }
    // running: 取主题色作为活跃拍点颜色
    return theme.colorScheme.primary;
  }

  double _beatSize(MetronomeState state) {
    if (state.status == EngineStatus.idle) return 160;
    if (state.status == EngineStatus.paused) return 120;
    return 160;
  }
}
