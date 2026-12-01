import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hci_flutter/features/profile/profile_page.dart';

import 'fakes/fake_place_repository.dart';

void main() {
  testWidgets(
    'edit menolak username duplikat dan memperbarui profil setelah simpan',
    (tester) async {
      final repository = FakePlaceRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProfilePage(repository: repository)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Dinda Baru');
      await tester.enterText(find.byType(TextFormField).last, 'rani');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Username sudah dipakai.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, 'dinda.baru');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('@dinda.baru'), findsOneWidget);
      expect(find.text('Dinda Baru'), findsOneWidget);
    },
  );
}
