import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:shaun/main.dart';
import 'package:shaun/state/app_state.dart';

void main() {
  testWidgets('Shows splash before boot completes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const ShaunApp(),
      ),
    );

    expect(find.text('Shaun'), findsOneWidget);
    expect(find.text('VERIFIED IMPACT LEDGER'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
