import 'package:flutter_test/flutter_test.dart';

import 'package:amir_os/main.dart';

void main() {
  testWidgets('the placeholder builds', (tester) async {
    await tester.pumpWidget(const SeedApp());
    expect(find.byType(SeedApp), findsOneWidget);
  });
}
