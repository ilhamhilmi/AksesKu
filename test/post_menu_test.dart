import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';
import 'package:hci_flutter/widgets/post_menu.dart';

import 'fakes/fake_place_repository.dart';

Post _post() => Post(
  id: 'post-1',
  placeName: 'Taman Suropati',
  posterName: 'Dinda Prameswari',
  posterId: 'user-1',
  category: PlaceCategory.wisata,
  story: 'Jalur masuk landai.',
  coverImageUrl: 'https://example.com/foto.jpg',
  likeCount: 3,
  facilities: const [],
  postedAt: DateTime(2026, 11, 1),
);

Future<void> _openMenu(
  WidgetTester tester,
  FakePlaceRepository repository, {
  required VoidCallback onDeleted,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPostMenu(
              context,
              post: _post(),
              repository: repository,
              onDeleted: onDeleted,
            ),
            child: const Text('Buka menu'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka menu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pemilik bisa menghapus setelah konfirmasi', (tester) async {
    final repository = FakePlaceRepository(posts: [_post()]);
    var deleted = false;

    await _openMenu(tester, repository, onDeleted: () => deleted = true);

    expect(find.text('Hapus postingan'), findsOneWidget);
    await tester.tap(find.text('Hapus postingan'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus postingan ini?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(repository.lastDeletedId, 'post-1');
    expect(deleted, isTrue);
  });

  testWidgets('pengguna lain hanya bisa melaporkan', (tester) async {
    final repository = FakePlaceRepository(
      posts: [_post()],
      authUser: const AuthUser(
        id: 'user-2',
        name: 'Orang Lain',
        username: 'lain',
      ),
    );

    await _openMenu(tester, repository, onDeleted: () {});

    expect(find.text('Hapus postingan'), findsNothing);
    expect(find.text('Laporkan'), findsOneWidget);
    await tester.tap(find.text('Laporkan'));
    await tester.pumpAndSettle();

    expect(find.text('Laporkan postingan'), findsOneWidget);
    await tester.tap(find.text('Spam atau promosi'));
    await tester.enterText(find.byType(TextField), '  Iklan tidak terkait.  ');
    final send = find.widgetWithText(FilledButton, 'Kirim laporan');
    await tester.ensureVisible(send);

    repository.reportError = const PlaceDataException(
      'Laporan gagal dikirim. Coba lagi.',
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Laporan gagal dikirim. Coba lagi.'), findsOneWidget);
    expect(find.text('Laporan terkirim. Terima kasih.'), findsNothing);

    repository.reportError = null;
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.lastReport?.placeId, 'post-1');
    expect(repository.lastReport?.reasons, ['spam']);
    expect(repository.lastReport?.note, 'Iklan tidak terkait.');
    expect(find.text('Laporan terkirim. Terima kasih.'), findsOneWidget);
  });
}
