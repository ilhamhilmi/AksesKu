import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_place_repository.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/detail/place_detail_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';

final post = Post(
  id: 'test',
  placeName: 'Taman Suropati',
  posterName: 'Dinda Prameswari',
  category: PlaceCategory.wisata,
  story:
      'Jalur masuk landai dan guiding block tersedia dari trotoar sampai '
      'area taman. Toilet aksesibel ada di sisi utara.',
  coverImageUrl: 'https://example.com/foto-1.jpg',
  imageUrls: [
    'https://example.com/foto-2.jpg',
    'https://example.com/foto-3.jpg',
  ],
  likeCount: 12,
  facilities: [Facility.ramp, Facility.lift, Facility.accessibleToilet],
  postedAt: DateTime(2026, 11, 2),
);

Future<void> pumpDetail(
  WidgetTester tester, {
  bool initiallyLiked = false,
  FakePlaceRepository? repository,
  void Function(bool liked, int likeCount)? onLikeChanged,
}) async {
  tester.view.physicalSize = const Size(1170, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PlaceDetailPage(
        post: post,
        repository: repository,
        initiallyLiked: initiallyLiked,
        onLikeChanged: onLikeChanged,
      ),
    ),
  );
}

void main() {
  testWidgets('menampilkan informasi tempat, fasilitas, dan komentar', (
    tester,
  ) async {
    await pumpDetail(tester);

    expect(find.text('Detail Tempat'), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
    expect(find.text('Dinda Prameswari'), findsOneWidget);
    expect(find.text('Wisata'), findsOneWidget);
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Wisata'),
                  matching: find.byType(Container),
                )
                .first,
          )
          .width,
      lessThan(200),
    );
    expect(find.text('Diposting 2 Nov 2026'), findsOneWidget);
    expect(find.text(post.story), findsOneWidget);
    expect(find.text('Ramp landai'), findsOneWidget);
    expect(find.text('Lift aksesibel'), findsOneWidget);
    expect(find.text('Toilet aksesibel'), findsOneWidget);
    expect(find.text('Laporkan'), findsOneWidget);
    expect(find.text('Komentar'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('tombol carousel berpindah foto', (tester) async {
    await pumpDetail(tester);

    expect(find.text('1/3'), findsOneWidget);
    final carousel = tester.getSize(find.byType(PageView));
    expect(carousel.width, carousel.height);

    await tester.tap(find.byTooltip('Foto berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);

    await tester.tap(find.byTooltip('Foto sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('like menambah jumlah dan meneruskan state', (tester) async {
    final changes = <bool>[];
    await pumpDetail(tester, onLikeChanged: (liked, _) => changes.add(liked));

    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.byTooltip('Suka'));
    await tester.pump();
    expect(find.text('13'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_alt_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Batalkan suka'));
    await tester.pump();
    expect(find.text('12'), findsOneWidget);
    expect(changes, [true, false]);
  });

  testWidgets('like awal mengikuti state dari kartu', (tester) async {
    await pumpDetail(tester, initiallyLiked: true);

    expect(find.text('12'), findsOneWidget);
    expect(find.byTooltip('Batalkan suka'), findsOneWidget);
  });

  testWidgets('Laporkan membuka pilihan alasan dan keterangan opsional', (
    tester,
  ) async {
    final repository = FakePlaceRepository();
    await pumpDetail(tester, repository: repository);

    await tester.tap(find.text('Laporkan'));
    await tester.pumpAndSettle();

    expect(find.text('Laporkan postingan'), findsOneWidget);
    expect(find.text('Informasi tidak akurat'), findsOneWidget);
    expect(find.text('Konten tidak pantas'), findsOneWidget);
    expect(find.text('Keterangan tambahan (opsional)'), findsOneWidget);

    final submit = find.widgetWithText(FilledButton, 'Kirim laporan');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.tap(find.text('Informasi tidak akurat'));
    await tester.tap(find.text('Konten tidak pantas'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Keterangan tambahan (opsional)'),
      'Foto tidak sesuai dengan tempatnya.',
    );
    await tester.pump();

    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Laporan terkirim. Terima kasih.'), findsOneWidget);
    expect(find.text('Laporkan postingan'), findsNothing);
    expect(repository.lastReport?.reasons, [
      'incorrect_information',
      'inappropriate_content',
    ]);
  });

  testWidgets('komentar dibatasi tingginya dan bisa di-scroll', (tester) async {
    await pumpDetail(tester, repository: FakePlaceRepository());
    await tester.pumpAndSettle();
    final send = find.byTooltip('Kirim komentar');

    for (var i = 0; i < 6; i++) {
      await tester.enterText(
        find.byType(TextField),
        'Komentar tambahan nomor $i',
      );
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pump();
    }

    final scrollbar = tester.widget<Scrollbar>(find.byType(Scrollbar));
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.controller!.position.maxScrollExtent, greaterThan(0));

    final commentList = find.descendant(
      of: find.byType(Scrollbar),
      matching: find.byType(ListView),
    );
    expect(tester.getSize(commentList).height, lessThanOrEqualTo(320));
    expect(
      tester.widget<ListView>(commentList).childrenDelegate.estimatedChildCount,
      11,
    );
  });

  testWidgets(
    'komentar gagal mempertahankan draf dan sukses tampil saat dibuka ulang',
    (tester) async {
      final repository = FakePlaceRepository()..failCommentSend = true;
      await pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Aksesnya memang mudah.');
      await tester.tap(find.byTooltip('Kirim komentar'));
      await tester.pump();
      expect(find.text('Komentar gagal dikirim. Coba lagi.'), findsOneWidget);
      expect(find.byType(Scrollbar), findsNothing);

      repository.failCommentSend = false;
      await tester.tap(find.byTooltip('Kirim komentar'));
      await tester.pump();
      expect(find.text('Aksesnya memang mudah.'), findsOneWidget);
      expect(find.text('28 Nov 2026'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();
      expect(find.text('Aksesnya memang mudah.'), findsOneWidget);
    },
  );
}
