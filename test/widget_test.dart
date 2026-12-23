import 'package:day_to_day_assistant/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the app opens and shows the shop', (tester) async {
    tester.view
      ..physicalSize = const Size(1000, 2600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DayToDayApp());
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Look around first'));
    await tester.pumpAndSettle();
    expect(find.text('Mealie meal, small'), findsWidgets);
    expect(find.text('Profile'), findsOneWidget);
  });
}
