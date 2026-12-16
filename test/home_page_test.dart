import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/help/help_center_page.dart';
import 'package:hci_flutter/features/home/home_page.dart';
import 'package:hci_flutter/features/notifications/notifications_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';
import 'package:hci_flutter/widgets/post_card.dart';
import 'package:hci_flutter/widgets/skeleton.dart';

import 'fakes/fake_place_repository.dart';

class _PendingFeed extends FakePlaceRepository {
  var response = Completer<List<Post>>();
  int requests = 0;

  @override
  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories = const {},
    Set<Facility> facilities = const {},
    String? query,
    PostSort sort = PostSort.newest,
    int limit = 20,
    int offset = 0,
    String? userId,
  }) {
    requests++;
    return response.future;
  }
}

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
  testWidgets('tarikan yang cukup memicu water drop sampai refresh selesai', (
    tester,
  ) async {
    final repository = _PendingFeed()..response.complete([samplePost]);
    await pumpHome(tester, repository: repository);
    repository.response = Completer<List<Post>>();
    final feed = find.byType(ListView).first;
    final loading = find.bySemanticsLabel('Memperbarui beranda');
    final spinner = find.byType(SpinKitFadingFour);
    await tester.drag(feed, const Offset(0, 35));
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(loading, findsNothing);

    await tester.drag(feed, const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(repository.requests, 2);
    expect(loading, findsOneWidget);
    expect(tester.widget<SpinKitFadingFour>(spinner).color, Colors.white);
    final dots = find.descendant(
      of: spinner,
      matching: find.byType(FadeTransition),
    );
    expect(dots, findsNWidgets(4));
    final firstOpacity = tester
        .widget<FadeTransition>(dots.first)
        .opacity
        .value;
    expect(find.byType(PostCard), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(loading, findsOneWidget);
    expect(
      tester.widget<FadeTransition>(dots.first).opacity.value,
      isNot(firstOpacity),
    );

    repository.response.complete([samplePost]);
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(spinner, findsNothing);
    expect(find.byType(PostCard), findsOneWidget);
  });

  testWidgets('skeleton beranda diganti kartu saat hasil tersedia', (
    tester,
  ) async {
    final repository = _PendingFeed();
    await pumpHome(tester, repository: repository);
    expect(find.byType(PostSkeleton), findsWidgets);
    expect(find.byType(PostCard), findsNothing);

    repository.response.complete([samplePost]);
    await tester.pumpAndSettle();
    expect(find.byType(PostSkeleton), findsNothing);
    expect(find.byType(PostCard), findsOneWidget);
  });

  testWidgets('menampilkan header dan kartu timeline', (tester) async {
    await pumpHome(tester);

    expect(find.byKey(const ValueKey('brand-wordmark')), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    expect(tester.getCenter(find.byTooltip('Notifikasi')).dx, greaterThan(300));
    expect(find.byType(PostCard), findsWidgets);
    expect(find.text('Taman Suropati'), findsOneWidget);
  });

  testWidgets('pintasan bantuan sejajar dengan lonceng dan membuka FAQ', (
    tester,
  ) async {
    await pumpHome(tester);

    final help = find.byTooltip('Pusat Bantuan');
    final helpCenter = tester.getCenter(help);
    final bellCenter = tester.getCenter(find.byTooltip('Notifikasi'));
    final brandCenter = tester.getCenter(
      find.byKey(const ValueKey('brand-wordmark')),
    );
    expect(helpCenter.dx, lessThan(brandCenter.dx));
    expect(helpCenter.dy, bellCenter.dy);
    expect(
      brandCenter.dx - helpCenter.dx,
      closeTo(bellCenter.dx - brandCenter.dx, 0.1),
    );
    expect(tester.getSize(help), const Size(48, 48));

    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.byType(HelpCenterPage), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(help, findsOneWidget);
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
    await tester.scrollUntilVisible(
      find.text('Laporkan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Laporkan'), findsOneWidget);
  });

  testWidgets('tema global memakai primary dan font baru', (tester) async {
    await pumpHome(tester);

    final theme = Theme.of(tester.element(find.byType(PostCard).first));
    expect(theme.colorScheme.primary, const Color(0xFF0B439F));
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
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
