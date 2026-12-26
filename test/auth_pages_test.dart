import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/auth/auth_validators.dart';
import 'package:hci_flutter/features/auth/login_page.dart';
import 'package:hci_flutter/features/auth/register_page.dart';
import 'package:hci_flutter/widgets/living_blob.dart';
import 'package:hci_flutter/widgets/living_blob_hero.dart';

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(390, 1400),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
}

TextField fieldAt(WidgetTester tester, int index) =>
    tester.widget<TextField>(find.byType(TextField).at(index));

void main() {
  test('username menerima underscore dan titik di antara karakter valid', () {
    for (final value in ['_a_', '__a.2', 'a._.b', '42_', 'a.2']) {
      expect(validateUsername(value), isNull, reason: value);
    }
    for (final value in ['.abc', 'abc.', 'a..b', 'Abc', 'a-b', 'ab']) {
      expect(validateUsername(value), isNotNull, reason: value);
    }
  });

  testWidgets('halaman Masuk menampilkan bahasa, branding, dan form', (
    tester,
  ) async {
    await pumpPage(tester, const LoginPage());

    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    expect(find.byKey(const ValueKey('brand-wordmark')), findsOneWidget);
    final hero = find.byType(LivingBlobHero);
    expect(tester.widget<LivingBlobHero>(hero).amber, isFalse);
    expect(
      find.descendant(of: hero, matching: find.text('Selamat datang')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hero, matching: find.byType(LivingBlob)),
      findsOneWidget,
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Buat akun baru'),
      findsOneWidget,
    );
  });

  testWidgets('ikon mata menampilkan dan menyembunyikan kata sandi', (
    tester,
  ) async {
    await pumpPage(tester, const LoginPage());

    expect(fieldAt(tester, 1).obscureText, isTrue);

    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();

    expect(fieldAt(tester, 1).obscureText, isFalse);
    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);

    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pump();

    expect(fieldAt(tester, 1).obscureText, isTrue);
  });

  testWidgets('form Masuk menolak input kosong dan tidak valid', (
    tester,
  ) async {
    await pumpPage(tester, const LoginPage());

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Masukkan email.'), findsOneWidget);
    expect(find.text('Masukkan kata sandi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'bukan-email');
    await tester.enterText(find.byType(TextField).at(1), 'pendek');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Format email tidak valid.'), findsOneWidget);
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Database belum dikonfigurasi.'), findsNothing);
  });

  testWidgets('tombol Google tampil dan memberi tahu bila Supabase kosong', (
    tester,
  ) async {
    await pumpPage(tester, const LoginPage());

    final button = find.widgetWithText(OutlinedButton, 'Lanjut dengan Google');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Database belum dikonfigurasi.'), findsOneWidget);
  });

  testWidgets('halaman Daftar menampilkan tombol Google', (tester) async {
    await pumpPage(tester, const RegisterPage());

    final button = find.widgetWithText(OutlinedButton, 'Lanjut dengan Google');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Database belum dikonfigurasi.'), findsOneWidget);
  });

  testWidgets('footer Masuk membuka halaman Daftar', (tester) async {
    await pumpPage(tester, const LoginPage());

    await tester.tap(find.widgetWithText(OutlinedButton, 'Buat akun baru'));
    await tester.pumpAndSettle();

    final hero = find.byType(LivingBlobHero);
    expect(tester.widget<LivingBlobHero>(hero).amber, isTrue);
    expect(
      find.descendant(of: hero, matching: find.text('Buat akun')),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Daftar'), findsOneWidget);
    expect(find.text('Nama lengkap'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Gunakan akun yang sudah ada'),
      findsOneWidget,
    );
  });

  testWidgets('form Daftar wajib setuju kebijakan sebelum dikirim', (
    tester,
  ) async {
    await pumpPage(tester, const RegisterPage());

    await tester.enterText(find.byType(TextField).at(0), 'Dinda Prameswari');
    await tester.enterText(find.byType(TextField).at(1), 'dinda.p');
    await tester.enterText(find.byType(TextField).at(2), 'dinda@contoh.com');
    await tester.enterText(find.byType(TextField).at(3), 'rahasia123');
    await tester.enterText(find.byType(TextField).at(4), 'rahasia123');

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();

    expect(
      find.text('Setujui kebijakan privasi dan ketentuan untuk melanjutkan.'),
      findsOneWidget,
    );
    expect(find.text('Database belum dikonfigurasi.'), findsNothing);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();

    expect(find.text('Database belum dikonfigurasi.'), findsOneWidget);
  });

  testWidgets('konfirmasi kata sandi harus sama', (tester) async {
    await pumpPage(tester, const RegisterPage());

    await tester.enterText(find.byType(TextField).at(3), 'rahasia123');
    await tester.enterText(find.byType(TextField).at(4), 'rahasia456');

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();

    expect(find.text('Kata sandi tidak sama.'), findsOneWidget);
  });

  testWidgets('footer Daftar kembali ke halaman Masuk', (tester) async {
    await pumpPage(tester, const RegisterPage());

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Gunakan akun yang sudah ada'),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });
}
