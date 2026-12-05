import 'package:flutter_test/flutter_test.dart';
import 'package:distritour/main_client.dart';

void main() {
  testWidgets('App client load test', (WidgetTester tester) async {
    await tester.pumpWidget(const DistriTourClientApp());
  });
}
