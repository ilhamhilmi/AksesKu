import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/create/create_page.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(theme: AppTheme.light, home: child);

  testWidgets('Create menampilkan judul, galeri, dan tombol ambil foto', (
    WidgetTester tester,
  ) async {
    // active: false supaya kamera tidak diinisialisasi di lingkungan test.
    await tester.pumpWidget(wrap(const CreatePage(active: false)));

    expect(find.text('Buat Postingan'), findsOneWidget);
    expect(find.byTooltip('Buka galeri'), findsOneWidget);
    expect(find.bySemanticsLabel('Ambil foto'), findsOneWidget);
    final frame = tester.getSize(find.byType(AspectRatio));
    expect(frame.width, frame.height);
    // Tidak ada kamera, jadi tidak ada pratinjau.
    expect(find.bySemanticsLabel('Pratinjau kamera'), findsNothing);
  });

  testWidgets('Create jatuh ke status "kamera tidak tersedia" tanpa kamera', (
    WidgetTester tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    // Izin kamera sudah diberikan.
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => switch (call.method) {
        'requestPermissions' => <int, int>{1: 1},
        'checkPermissionStatus' => 1,
        _ => null,
      },
    );
    // Perangkat tidak punya kamera.
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/camera'),
      (call) async => <Map<dynamic, dynamic>>[],
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        null,
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/camera'),
        null,
      );
    });

    await tester.pumpWidget(wrap(const CreatePage()));
    await tester.pumpAndSettle();

    expect(find.text('Kamera tidak tersedia'), findsOneWidget);
    // Galeri tetap bisa dipakai.
    expect(find.byTooltip('Buka galeri'), findsOneWidget);
  });
}
