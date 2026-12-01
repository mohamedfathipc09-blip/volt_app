import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volt_app/app.dart';

void main() {
  testWidgets('VOLT App launches and renders Dashboard modules', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: VoltApp(),
      ),
    );
    await tester.pumpAndSettle();

    // التأكد من ظهور شعار التطبيق في الشريط العلوي
    expect(find.text('VOLT'), findsOneWidget);
  });
}