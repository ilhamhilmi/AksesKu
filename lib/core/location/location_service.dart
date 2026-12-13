import 'package:geolocator/geolocator.dart';

import '../../models/route.dart';

/// Satu pembacaan lokasi perangkat.
class LocationFix {
  const LocationFix({
    required this.coordinate,
    required this.accuracyMeters,
    this.headingDegrees,
  });

  final Coordinate coordinate;
  final double accuracyMeters;

  /// Arah gerak dari GPS, bila perangkat sedang bergerak. `null` saat diam.
  final double? headingDegrees;
}

/// Kegagalan lokasi dengan pesan siap tampil ke pengguna.
class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class LocationService {
  /// Pastikan layanan lokasi hidup dan izin diberikan.
  ///
  /// Melempar [LocationException] bila pengguna menolak atau GPS mati.
  Future<void> ensurePermission();

  Future<LocationAccess> checkAccess({bool request = false});

  /// Baca posisi terbaru tanpa meminta izin.
  Future<LocationFix> readCurrentPosition();

  /// Aliran posisi perangkat; berhenti saat langganan dibatalkan.
  Stream<LocationFix> watchPosition();

  /// Buka halaman pengaturan izin aplikasi di sistem.
  Future<void> openAppSettings();
}

enum LocationAccess { granted, requestable, blocked }

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<void> ensurePermission() async {
    await _ensureServicesEnabled();
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi, '
        'lalu coba lagi.',
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const LocationException(
        'Akses lokasi ditolak. Izinkan lokasi untuk aplikasi ini, lalu coba '
        'lagi.',
      );
    }
  }

  Future<void> _ensureServicesEnabled() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        'Layanan lokasi perangkat mati. Nyalakan GPS lalu coba lagi.',
      );
    }
  }

  @override
  Future<LocationAccess> checkAccess({bool request = false}) async {
    var permission = await Geolocator.checkPermission();
    if (request &&
        (permission == LocationPermission.denied ||
            permission == LocationPermission.unableToDetermine)) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.blocked,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationAccess.requestable,
    };
  }

  @override
  Future<LocationFix> readCurrentPosition() async {
    await _ensureServicesEnabled();
    final oldestAllowed = DateTime.now().subtract(const Duration(seconds: 5));
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    if (position.timestamp.isBefore(oldestAllowed)) {
      throw const LocationException(
        'Lokasi belum tersedia. Pastikan GPS menyala lalu coba lagi.',
      );
    }
    return LocationFix(
      coordinate: Coordinate(
        latitude: position.latitude,
        longitude: position.longitude,
      ),
      accuracyMeters: position.accuracy,
    );
  }

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Stream<LocationFix> watchPosition() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).map(
      (position) => LocationFix(
        coordinate: Coordinate(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
        accuracyMeters: position.accuracy,
        // GPS hanya punya arah saat benar-benar bergerak; saat diam nilainya
        // bisa 0 dan akan membuat peta berputar ke utara.
        headingDegrees: position.speed >= 0.6 && position.headingAccuracy >= 0
            ? position.heading
            : null,
      ),
    );
  }
}
