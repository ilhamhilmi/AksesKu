import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/facility.dart';
import '../models/place_category.dart';
import 'app_localizations.dart';

const appLocalizationDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

final _dateSymbols = initializeDateFormatting();

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get strings =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('id'));

  String dateLabel(DateTime date) {
    // intl installs the bundled symbols synchronously.
    _dateSymbols.ignore();
    return DateFormat.yMMMd(strings.localeName).format(date);
  }

  String facilityLabel(Facility facility) => switch (facility) {
    Facility.ramp => strings.ramp,
    Facility.lift => strings.accessibleLift,
    Facility.accessibleToilet => strings.accessibleToilet,
    Facility.guidingBlock => strings.guidingBlock,
    Facility.accessibleParking => strings.accessibleParking,
  };

  String categoryLabel(PlaceCategory category) => switch (category) {
    PlaceCategory.wisata => strings.attractions,
    PlaceCategory.kuliner => strings.foodAndDrink,
    PlaceCategory.transportasi => strings.transportation,
    PlaceCategory.ibadah => strings.placesOfWorship,
    PlaceCategory.fasilitasUmum => strings.publicFacilities,
    PlaceCategory.fasilitasKesehatan => strings.healthcare,
    PlaceCategory.pusatPerbelanjaan => strings.shopping,
    PlaceCategory.lainnya => strings.other,
  };

  // Services and validators still return their existing Indonesian messages.
  String localizeMessage(String message) => switch (message) {
    'Layanan lokasi perangkat mati. Nyalakan GPS lalu coba lagi.' =>
      strings.locationServicesOff,
    'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi, lalu coba lagi.' =>
      strings.locationPermissionPermanent,
    'Akses lokasi ditolak. Izinkan lokasi untuk aplikasi ini, lalu coba lagi.' =>
      strings.locationPermissionDenied,
    'Database belum dikonfigurasi.' => strings.databaseNotConfigured,
    'Lokasi tidak tersedia.' => strings.locationUnavailable,
    'Lokasi belum tersedia. Pastikan GPS menyala lalu coba lagi.' =>
      strings.locationNotReady,
    'Lokasi perangkat belum tersedia. Pastikan GPS atau layanan lokasi menyala dan kamu berada di area dengan sinyal.' =>
      strings.deviceLocationUnavailable,
    'Lokasi perangkat tidak dapat dibaca. Coba lagi di area dengan sinyal yang lebih baik.' =>
      strings.deviceLocationFailed,
    'Membaca lokasi terlalu lama. Coba lagi di area dengan sinyal yang lebih baik.' =>
      strings.deviceLocationTimeout,
    'Sesi berakhir. Silakan masuk lagi.' => strings.sessionExpired,
    'Komentar gagal dimuat.' => strings.commentsLoadFailed,
    'Komentar gagal dikirim. Coba lagi.' => strings.sendCommentFailed,
    'Gagal memuat profil. Coba lagi.' => strings.profileLoadFailed,
    'Gagal memuat profil. Periksa koneksi.' => strings.profileLoadConnection,
    'Gagal mencari pengguna. Coba lagi.' => strings.userSearchFailed,
    'Username sudah dipakai.' => strings.usernameTaken,
    'Profil gagal disimpan. Coba lagi.' => strings.profileSaveFailed,
    'Profil gagal disimpan. Periksa koneksi.' => strings.profileSaveConnection,
    'Postingan ini tidak tersedia.' => strings.postUnavailable,
    'Gagal menyimpan suka. Coba lagi.' => strings.likeSaveFailed,
    'Gagal menyimpan suka. Periksa koneksi lalu coba lagi.' =>
      strings.likeSaveConnection,
    'Gagal memuat data dari server. Coba lagi.' => strings.serverLoadFailed,
    'Gagal memuat data. Periksa koneksi lalu coba lagi.' =>
      strings.dataLoadFailed,
    'Gagal memuat notifikasi. Coba lagi.' => strings.notificationsLoadFailed,
    'Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.' =>
      strings.notificationsLoadConnection,
    'Periksa kembali isian postinganmu.' => strings.invalidPost,
    'Gagal menyimpan postingan. Coba lagi.' => strings.postSaveFailed,
    'Moderasi sedang tidak tersedia. Coba lagi.' =>
      strings.moderationUnavailable,
    'Postingan tidak tayang karena isinya tidak relevan dengan aksesibilitas tempat.' =>
      strings.postNotRelevant,
    'Laporan gagal dikirim. Coba lagi.' => strings.reportFailed,
    'Gagal mengunggah foto atau menyimpan postingan. Periksa koneksi lalu coba lagi.' =>
      strings.postSaveConnection,
    'Postingan tidak ditemukan.' => strings.postNotFound,
    'Gagal menghapus postingan. Coba lagi.' => strings.postDeleteFailed,
    'Gagal menghapus postingan. Periksa koneksi lalu coba lagi.' =>
      strings.postDeleteConnection,
    'Gagal memuat foto tempat.' => strings.postPhotosFailed,
    'Masukkan email.' => strings.emailRequired,
    'Format email tidak valid.' => strings.invalidEmail,
    'Masukkan kata sandi.' => strings.passwordRequired,
    'Kata sandi minimal 8 karakter.' => strings.passwordTooShort,
    'Masukkan nama lengkap.' => strings.fullNameRequired,
    'Nama lengkap minimal 2 karakter.' => strings.fullNameTooShort,
    'Masukkan username.' => strings.usernameRequired,
    'Gunakan 3–30 huruf kecil, angka, atau _. Titik hanya boleh di antara karakter tersebut.' =>
      strings.invalidUsername,
    _ => message,
  };

  String? validationMessage(String? message) =>
      message == null ? null : localizeMessage(message);
}
