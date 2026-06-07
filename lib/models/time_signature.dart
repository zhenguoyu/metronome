import 'package:metronome/models/beat_accent.dart';

/// 拍号定义，包含分子、分母和每拍的强弱规则
class TimeSignature {
  final int numerator;
  final int denominator;
  final List<BeatAccent> accents;

  const TimeSignature._internal({
    required this.numerator,
    required this.denominator,
    required this.accents,
  });

  /// Creates a [TimeSignature] with runtime validation.
  ///
  /// The [accents] list must have the same length as [numerator].
  /// For const creation use the predefined presets (e.g., [common44]).
  factory TimeSignature({
    required int numerator,
    required int denominator,
    required List<BeatAccent> accents,
  }) {
    assert(accents.length == numerator,
        'accents length (${accents.length}) must equal numerator ($numerator)');
    return TimeSignature._internal(
      numerator: numerator,
      denominator: denominator,
      accents: accents,
    );
  }

  /// 4/4 一板三眼: 强-弱-次强-弱
  static const common44 = TimeSignature._internal(
    numerator: 4,
    denominator: 4,
    accents: [
      BeatAccent.strong,
      BeatAccent.weak,
      BeatAccent.subStrong,
      BeatAccent.weak,
    ],
  );

  /// 2/4 一板一眼: 强-弱
  static const common24 = TimeSignature._internal(
    numerator: 2,
    denominator: 4,
    accents: [BeatAccent.strong, BeatAccent.weak],
  );

  /// 3/4: 强-弱-弱
  static const common34 = TimeSignature._internal(
    numerator: 3,
    denominator: 4,
    accents: [BeatAccent.strong, BeatAccent.weak, BeatAccent.weak],
  );

  /// 6/8: 强-弱-弱-次强-弱-弱
  static const common68 = TimeSignature._internal(
    numerator: 6,
    denominator: 8,
    accents: [
      BeatAccent.strong,
      BeatAccent.weak,
      BeatAccent.weak,
      BeatAccent.subStrong,
      BeatAccent.weak,
      BeatAccent.weak,
    ],
  );

  /// 所有预设拍号的列表（用于 UI 选择）
  static const List<TimeSignature> presets = [
    common24,
    common34,
    common44,
    common68,
  ];

  /// 显示名称，如 "4/4"
  String get displayName => '$numerator/$denominator';

  /// 中文节拍描述
  String get chineseName {
    if (numerator == 4 && denominator == 4) return '一板三眼';
    if (numerator == 2 && denominator == 4) return '一板一眼';
    if (numerator == 3 && denominator == 4) return '三拍子';
    if (numerator == 6 && denominator == 8) return '六拍子';
    return '$numerator/$denominator';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimeSignature &&
          numerator == other.numerator &&
          denominator == other.denominator &&
          _listEquals(accents, other.accents);

  @override
  int get hashCode => Object.hash(numerator, denominator, Object.hashAll(accents));

  /// Helper to compare List equality
  bool _listEquals(List<dynamic> a, List<dynamic> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
