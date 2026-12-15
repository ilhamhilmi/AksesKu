import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/help/help_center_page.dart';
import 'package:hci_flutter/l10n/app_localizations.dart';
import 'package:hci_flutter/l10n/l10n.dart';

void main() {
  for (final (language, title, question) in [
    (
      'id',
      'Pusat Bantuan',
      'Bagaimana cara mencari tempat dengan fasilitas tertentu?',
    ),
    ('en', 'Help Center', 'How do I find places with specific facilities?'),
  ]) {
    testWidgets('FAQ $language bisa dibuka dan dibaca dengan teks 200%', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const HelpCenterPage(),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HelpCenterPage));
      final answer = find.text(context.strings.faqFindPlacesAnswer);
      final nextQuestion = find.text(context.strings.faqFacilityInfoQuestion);
      final nextAnswer = find.text(context.strings.faqFacilityInfoAnswer);
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      expect(answer, findsNothing);

      await tester.tap(find.text(question));
      await tester.pumpAndSettle();
      expect(answer, findsOneWidget);

      await tester.scrollUntilVisible(nextQuestion, 100);
      await tester.pumpAndSettle();
      await tester.tap(nextQuestion);
      await tester.pumpAndSettle();
      expect(nextAnswer, findsOneWidget);

      await tester.scrollUntilVisible(find.text(question), -100);
      await tester.pumpAndSettle();
      expect(answer, findsOneWidget);
      await tester.tap(find.text(question));
      await tester.pumpAndSettle();
      expect(answer, findsNothing);
      await tester.scrollUntilVisible(nextAnswer, 100);
      await tester.pumpAndSettle();
      expect(nextAnswer, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
