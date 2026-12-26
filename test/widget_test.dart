import 'package:flutter_test/flutter_test.dart';
import 'package:sillage_wardrobe/main.dart';

void main() {
  testWidgets('SillageApp builds cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const SillageApp());
    expect(find.byType(SillageApp), findsOneWidget);
  });
}
