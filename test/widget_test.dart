import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/main.dart';

void main() {
  testWidgets('App renders title', (tester) async {
    await tester.pumpWidget(const MetronomeApp());
    expect(find.text('古筝节拍器 MVP'), findsOneWidget);
  });
}
