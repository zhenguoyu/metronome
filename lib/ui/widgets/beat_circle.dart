import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 中央拍点 — 禅意环 + 水墨滴
///
/// 三层同心圆设计:
///   - 外层固定环 (装饰环，始终可见)
///   - 中层活跃环 (强拍扩张、弱拍微动)
///   - 内层拍点 (每次击拍闪烁)
class BeatCircle extends ConsumerStatefulWidget {
  const BeatCircle({super.key});

  @override
  ConsumerState<BeatCircle> createState() => _BeatCircleState();
}

class _BeatCircleState extends ConsumerState<BeatCircle>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _flashCtrl;
  late Animation<double> _pulseScale;
  late Animation<double> _flashOpacity;

  int _lastBeat = -1;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _flashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseScale = Tween(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Cubic(0.2, 0.0, 0.0, 1.0), // sharp attack, slow decay
      ),
    );
    _flashOpacity = Tween(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(
        parent: _flashCtrl,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _flashCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(metronomeProvider);
    final theme = Theme.of(context);
    final isActive = state.status == EngineStatus.running;

    // 检测拍位变化，触发一次动画
    if (isActive && state.currentBeat != _lastBeat) {
      _lastBeat = state.currentBeat;
      _pulseCtrl.forward(from: 0);
      _flashCtrl.forward(from: 0);
    }
    if (!isActive) {
      _lastBeat = -1;
      _pulseCtrl.value = 0;
      _flashCtrl.value = 0;
    }

    final accent = isActive
        ? state.config.signature.accents[state.currentBeat]
        : null;
    final accentColor = _accentColor(accent, theme);

    return SizedBox(
      width: 240,
      height: 240,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseCtrl, _flashCtrl]),
        builder: (context, _) {
          return CustomPaint(
            painter: _BeatRingPainter(
              isActive: isActive,
              pulseScale: _pulseScale.value,
              flashOpacity: _flashOpacity.value,
              accentColor: accentColor,
              inactiveColor: theme.colorScheme.surfaceVariant,
              outlineColor: theme.colorScheme.outline,
            ),
            size: const Size(240, 240),
          );
        },
      ),
    );
  }

  Color _accentColor(BeatAccent? accent, ThemeData theme) {
    return switch (accent) {
      BeatAccent.strong => theme.colorScheme.primary,
      BeatAccent.weak => theme.colorScheme.primary.withOpacity(0.35),
      BeatAccent.subStrong => theme.colorScheme.primary.withOpacity(0.6),
      BeatAccent.silent || null => Colors.transparent,
    };
  }
}

/// 禅意同心圆绘制器
class _BeatRingPainter extends CustomPainter {
  final bool isActive;
  final double pulseScale;
  final double flashOpacity;
  final Color accentColor;
  final Color inactiveColor;
  final Color outlineColor;

  _BeatRingPainter({
    required this.isActive,
    required this.pulseScale,
    required this.flashOpacity,
    required this.accentColor,
    required this.inactiveColor,
    required this.outlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width / 2 - 4;

    // --- 层 1: 外层固定装饰环 (始终可见) ---
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = outlineColor;
    canvas.drawCircle(center, baseR * 0.82, outerPaint);
    canvas.drawCircle(center, baseR * 0.92, outerPaint);

    // --- 层 2: 中层活跃环 (随拍跳动) ---
    if (isActive) {
      final activeR = baseR * 0.72 * (0.95 + pulseScale * 0.05);
      final activePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = accentColor.withOpacity(0.4 + pulseScale * 0.6);
      canvas.drawCircle(center, activeR, activePaint);

      // 辉光外扩环
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = accentColor.withOpacity(0.15 * (1.0 - pulseScale));
      final glowR = activeR + 16 * pulseScale;
      canvas.drawCircle(center, glowR, glowPaint);
    }

    // --- 层 3: 内层拍点 (击拍瞬间闪烁) ---
    if (isActive && flashOpacity > 0.01) {
      // 中心实心小圆
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = accentColor.withOpacity(flashOpacity * 0.8)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          12 * flashOpacity,
        );
      canvas.drawCircle(center, baseR * 0.18 * flashOpacity, dotPaint);

      // 实心小点（无模糊、亮）
      final corePaint = Paint()
        ..style = PaintingStyle.fill
        ..color = accentColor.withOpacity(flashOpacity);
      canvas.drawCircle(center, baseR * 0.06 * flashOpacity, corePaint);
    }

    // --- 层 4: 闲置静态环 ---
    if (!isActive && flashOpacity == 0) {
      final idlePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = inactiveColor.withOpacity(0.6);
      canvas.drawCircle(center, baseR * 0.72, idlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BeatRingPainter old) => true;
}
