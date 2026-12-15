import 'package:flutter_test/flutter_test.dart';
import 'package:coldguard_mobile/main.dart';

void main() {
  testWidgets('app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const ColdGuardApp());
    await tester.pump();
    expect(find.byType(ColdGuardApp), findsOneWidget);
  });
}
