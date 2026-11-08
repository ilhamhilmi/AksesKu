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

  /// Aliran posisi perangkat; berhenti saat langganan dibatalkan.
  Stream<LocationFix> watchPosition();

  /// Buka halaman pengaturan izin aplikasi di sistem.
  Future<void> openAppSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        'Layanan lokasi perangkat mati. Nyalakan GPS lalu coba lagi.',
      );
    }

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
