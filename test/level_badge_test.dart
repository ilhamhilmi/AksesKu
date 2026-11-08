import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/widgets/level_badge.dart';

Future<void> pumpBadge(WidgetTester tester, int totalLikes) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(child: LevelBadge(totalLikes: totalLikes)),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('belum ada badge di bawah 25 like', (tester) async {
    await pumpBadge(tester, 24);

    expect(find.byIcon(Icons.workspace_premium_rounded), findsNothing);
  });

  testWidgets('level naik di 25, 50, dan 100 like', (tester) async {
    for (final (likes, level) in [(25, 1), (50, 2), (100, 3)]) {
      await pumpBadge(tester, likes);

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, startsWith('Level $level '));
    }
  });
}
