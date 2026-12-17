import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('PixelDevilApp launches cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const PixelDevilApp());
    expect(find.text('PIXEL DEVIL TROLL'), findsOneWidget);
  });
}