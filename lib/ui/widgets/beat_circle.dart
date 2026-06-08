import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 中央拍点 — 禅意同心环（人体工学版）
///
/// 设计原则：
///   - 无缩放脉冲 → 纯亮度呼吸
///   - 弱拍几乎不可察觉
///   - 强拍仅表现为轻柔的暖光亮起
///   - 所有过渡平滑缓和，无尖锐变化
class BeatCircle extends ConsumerStatefulWidget {
  const BeatCircle({super.key});

  @override
  ConsumerState<BeatCircle> createState() => _BeatCircleState();
}

class _BeatCircleState extends ConsumerState<BeatCircle>
    with TickerProviderStateMixin {
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  int _lastBeat = -1;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    // 柔和的 S 曲线：缓慢亮起 → 保持 → 缓慢消退
    _breathAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _breathCtrl,
        curve: const Cubic(0.25, 0.1, 0.25, 1.0), // ease-in-out 变体，更平滑
      ),
    );
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(metronomeProvider);
    final theme = Theme.of(context);
    final isActive = state.status == EngineStatus.running;

    // 检测拍位变化，触发一次轻柔呼吸
    if (isActive && state.currentBeat != _lastBeat) {
      _lastBeat = state.currentBeat;
      _breathCtrl.forward(from: 0);
    }
    if (!isActive) {
      _lastBeat = -1;
      _breathCtrl.value = 0;
    }

    final accent = isActive
        ? state.config.signature.accents[state.currentBeat]
        : null;

    return AnimatedBuilder(
      animation: _breathAnim,
      builder: (context, _) {
        final t = _breathAnim.value;
        // 亮度映射：强拍 0→0.35，次强拍 0→0.22，弱拍 0→0.12
        final intensity = _intensity(accent) * _easeOutBack(t);
        final ringOpacity = 0.12 + intensity * 0.6;
        final ringWidth = 1.0 + intensity * 1.2;
        final glowOpacity = intensity * 0.35;
        final dotOpacity = intensity * 0.45;

        return SizedBox(
          width: 240,
          height: 240,
          child: CustomPaint(
            painter: _GentleRingPainter(
              isActive: isActive,
              intensity: intensity,
              ringOpacity: ringOpacity,
              ringWidth: ringWidth,
              glowOpacity: glowOpacity,
              dotOpacity: dotOpacity,
              accentColor: theme.colorScheme.primary,
              inactiveColor: theme.colorScheme.surfaceVariant,
              outlineColor: theme.colorScheme.outline,
            ),
            size: const Size(240, 240),
          ),
        );
      },
    );
  }

  /// 按拍位强弱返回基础亮度
  double _intensity(BeatAccent? accent) {
    return switch (accent) {
      BeatAccent.strong => 1.0,
      BeatAccent.subStrong => 0.5,
      BeatAccent.weak => 0.25,
      _ => 0.0,
    };
  }

  /// 轻微的回弹缓出，尾部更柔和
  double _easeOutBack(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 0;
    final s = 1.2;
    final t1 = t - 1;
    return t1 * t1 * ((s + 1) * t1 + s) + 1;
  }
}

class _GentleRingPainter extends CustomPainter {
  final bool isActive;
  final double intensity;
  final double ringOpacity;
  final double ringWidth;
  final double glowOpacity;
  final double dotOpacity;
  final Color accentColor;
  final Color inactiveColor;
  final Color outlineColor;

  _GentleRingPainter({
    required this.isActive,
    required this.intensity,
    required this.ringOpacity,
    required this.ringWidth,
    required this.glowOpacity,
    required this.dotOpacity,
    required this.accentColor,
    required this.inactiveColor,
    required this.outlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width / 2 - 4;

    // --- 层 1: 外层固定装饰环 (始终静态，不受拍位影响) ---
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = outlineColor;
    canvas.drawCircle(center, baseR * 0.84, outerPaint);
    canvas.drawCircle(center, baseR * 0.93, outerPaint);

    // --- 层 2: 活跃环 (静态存在，击拍时微微亮起) ---
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..color = accentColor.withOpacity(ringOpacity);
    canvas.drawCircle(center, baseR * 0.72, activePaint);

    // --- 层 3: 外扩柔光 (击拍时从活跃环向外扩散) ---
    if (glowOpacity > 0.005) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..color = accentColor.withOpacity(glowOpacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(center, baseR * 0.72 + 8, glowPaint);
    }

    // --- 层 4: 中心柔点 (击拍时极淡地出现) ---
    if (dotOpacity > 0.005) {
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = accentColor.withOpacity(dotOpacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, baseR * 0.12, dotPaint);
    }

    // --- 闲置状态：静态暗环 ---
    if (!isActive && intensity == 0) {
      final idlePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = inactiveColor.withOpacity(0.35);
      canvas.drawCircle(center, baseR * 0.72, idlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GentleRingPainter old) => true;
}
