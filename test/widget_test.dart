import 'package:flutter_test/flutter_test.dart';
import 'package:fire_tv_retro_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NightstationApp());
  });
}
