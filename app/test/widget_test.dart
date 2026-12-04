import 'package:flutter_test/flutter_test.dart';
import 'package:farmaexpress/main.dart';

void main() {
  testWidgets('La app inicia', (WidgetTester tester) async {
    await tester.pumpWidget(const FarmaExpressApp());
    expect(find.text('FarmaExpress'), findsWidgets);
  });
}
