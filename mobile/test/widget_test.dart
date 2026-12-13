import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:biopulse/main.dart';
import 'package:biopulse/state/app_state.dart';

void main() {
  testWidgets('Shows splash before boot completes', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const BioPulseApp(),
      ),
    );

    expect(find.text('BioPulse'), findsOneWidget);
    expect(find.text('VERIFIED IMPACT LEDGER'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
