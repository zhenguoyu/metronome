import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/app.dart';

void main() {
  testWidgets('App renders without error', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MetronomeApp(),
      ),
    );
    expect(find.text('古筝节拍器'), findsOneWidget);
  });
}
