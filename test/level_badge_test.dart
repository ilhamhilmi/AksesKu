import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/widgets/level_badge.dart';

Future<void> pumpBadge(
  WidgetTester tester,
  int totalLikes, {
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Center(child: LevelBadge(totalLikes: totalLikes)),
        ),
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
      final medal = tester.widget<Icon>(
        find.byIcon(Icons.workspace_premium_rounded),
      );
      for (final sparkle in tester.widgetList<Icon>(
        find.byIcon(Icons.auto_awesome),
      )) {
        expect(sparkle.color, medal.color);
      }
    }
  });

  testWidgets('sparkle terus bergerak setelah siklus pertama', (tester) async {
    await pumpBadge(tester, 100);
    await tester.pump(const Duration(milliseconds: 2300));
    final sparkle = find
        .descendant(of: find.byType(LevelBadge), matching: find.byType(Opacity))
        .first;
    final before = tester.widget<Opacity>(sparkle).opacity;
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.widget<Opacity>(sparkle).opacity, isNot(before));
  });

  testWidgets('sparkle diam jika animasi dinonaktifkan', (tester) async {
    await pumpBadge(tester, 100, disableAnimations: true);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
