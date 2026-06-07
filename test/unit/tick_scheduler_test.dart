import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/engine/tick_scheduler.dart';

void main() {
  group('RealTickScheduler', () {
    test('calls callback at expected interval', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 10),
        () => calls.add(calls.length),
      );
      // Wait for ~3 ticks
      await Future.delayed(const Duration(milliseconds: 35));
      scheduler.stop();
      expect(calls.length, greaterThanOrEqualTo(2));
      expect(calls.length, lessThanOrEqualTo(5));
    });

    test('updateInterval changes tick speed', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 50),
        () => calls.add(calls.length),
      );
      await Future.delayed(const Duration(milliseconds: 30));
      scheduler.updateInterval(const Duration(milliseconds: 10));
      await Future.delayed(const Duration(milliseconds: 35));
      scheduler.stop();
      // First tick was slow (50ms), then faster (10ms)
      expect(calls.length, greaterThanOrEqualTo(2));
    });

    test('stop prevents further callbacks', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 10),
        () => calls.add(calls.length),
      );
      await Future.delayed(const Duration(milliseconds: 25));
      scheduler.stop();
      final countAfterStop = calls.length;
      await Future.delayed(const Duration(milliseconds: 30));
      // No more callbacks after stop
      expect(calls.length, countAfterStop);
    });

    test('start resets beat counter', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 100),
        () => calls.add(1),
      );
      await Future.delayed(const Duration(milliseconds: 50));
      // Restart with new interval
      scheduler.start(
        const Duration(milliseconds: 50),
        () => calls.add(2),
      );
      await Future.delayed(const Duration(milliseconds: 120));
      scheduler.stop();
      expect(calls.length, greaterThanOrEqualTo(2));
    });
  });
}
