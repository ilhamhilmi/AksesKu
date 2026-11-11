import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/home/home_page.dart';
import 'package:hci_flutter/features/notifications/notifications_page.dart';
import 'package:hci_flutter/widgets/post_card.dart';

import 'fakes/fake_place_repository.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  FakePlaceRepository? repository,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: HomePage(
          repository: repository ?? FakePlaceRepository(posts: [samplePost]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan header dan kartu timeline', (tester) async {
    await pumpHome(tester);

    expect(find.text('Rangkul'), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    expect(tester.getCenter(find.byTooltip('Notifikasi')).dx, greaterThan(300));
    expect(find.byType(PostCard), findsWidgets);
    expect(find.text('Taman Suropati'), findsOneWidget);
  });

  testWidgets('like bertambah satu saat ditekan', (tester) async {
    await pumpHome(tester);

    final firstCard = find.byType(PostCard).first;
    expect(
      find.descendant(of: firstCard, matching: find.text('128')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: firstCard,
        matching: find.byIcon(Icons.thumb_up_alt_outlined),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: firstCard, matching: find.text('129')),
      findsOneWidget,
    );
  });

  testWidgets('like yang sudah ada tidak dihitung dua kali', (tester) async {
    await pumpHome(
      tester,
      repository: FakePlaceRepository(
        posts: [samplePost],
        likedIds: {'taman-suropati'},
      ),
    );

    final firstCard = find.byType(PostCard).first;
    expect(
      find.descendant(of: firstCard, matching: find.text('128')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.byIcon(Icons.thumb_up_alt_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('menekan Lihat Detail membuka halaman detail', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.text('Lihat Detail').first);
    await tester.pumpAndSettle();

    expect(find.text('Detail Tempat'), findsOneWidget);
    expect(find.text('Laporkan'), findsOneWidget);
  });

  testWidgets('tema global memakai primary dan font baru', (tester) async {
    await pumpHome(tester);

    final theme = Theme.of(tester.element(find.byType(PostCard).first));
    expect(theme.colorScheme.primary, const Color(0xFF0B439F));
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Montserrat');
    expect(
      tester.widget<Text>(find.text('Rangkul')).style?.fontFamily,
      'Montserrat',
    );
  });

  testWidgets('lonceng membuka halaman notifikasi', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
  });

  testWidgets('badge lonceng hilang setelah notifikasi dibuka', (tester) async {
    final repository = FakePlaceRepository(
      posts: [samplePost],
      unreadNotifications: 3,
    );
    await pumpHome(tester, repository: repository);

    final badge = find.byKey(const ValueKey('notification-badge'));
    expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(repository.unreadNotifications, 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
  });

  testWidgets('badge lonceng muncul saat notifikasi realtime masuk', (
    tester,
  ) async {
    final changes = StreamController<void>.broadcast();
    addTearDown(changes.close);
    final repository = FakePlaceRepository(
      posts: [samplePost],
      notificationChanges: changes.stream,
    );
    await pumpHome(tester, repository: repository);

    final badge = find.byKey(const ValueKey('notification-badge'));
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);

    repository.unreadNotifications = 4;
    changes.add(null);
    await tester.pumpAndSettle();

    expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
  });
}
