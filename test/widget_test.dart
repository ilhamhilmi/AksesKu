import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/main.dart';

void main() {
  testWidgets('Dock switches the active tab', (WidgetTester tester) async {
    await tester.pumpWidget(const RangkulApp());

    IndexedStack shell() =>
        tester.widget<IndexedStack>(find.byType(IndexedStack));

    expect(shell().index, 0);

    await tester.tap(find.byKey(const ValueKey('dock-item-1')));
    await tester.pumpAndSettle();
    expect(shell().index, 1);
    expect(find.text('Jelajahi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dock-item-3')));
    await tester.pumpAndSettle();
    expect(shell().index, 3);

    await tester.tap(find.byKey(const ValueKey('dock-item-2')));
    await tester.pumpAndSettle();
    expect(shell().index, 2);

    await tester.tap(find.byKey(const ValueKey('dock-item-0')));
    await tester.pumpAndSettle();
    expect(shell().index, 0);
  });
}
