import '../config/browse_location.dart';
import 'location_service.dart';

/// Filter lokasi yang siap dikirim ke repository.
class BrowseFeedFilter {
  const BrowseFeedFilter({
    this.latitude,
    this.longitude,
    this.radiusKm,
    this.areaCode,
  });

  final double? latitude;
  final double? longitude;
  final double? radiusKm;
  final String? areaCode;

  bool get isFiltered => radiusKm != null || areaCode != null;
}

/// Terjemahkan preferensi jelajah menjadi parameter server.
///
/// Mengembalikan `null` untuk mode sekitar bila izin atau posisi belum
/// tersedia, supaya pemanggil menampilkan empty state alih-alih semua post.
Future<BrowseFeedFilter?> resolveBrowseFeedFilter(
  BrowseLocation location,
  LocationService service,
) async {
  switch (location.scope) {
    case BrowseLocationScope.everywhere:
      return const BrowseFeedFilter();
    case BrowseLocationScope.area:
      return BrowseFeedFilter(areaCode: location.areaCode);
    case BrowseLocationScope.nearby:
      try {
        final access = await service.checkAccess(request: true);
        if (access != LocationAccess.granted) return null;
        final fix = await service.readCurrentPosition();
        return BrowseFeedFilter(
          latitude: fix.coordinate.latitude,
          longitude: fix.coordinate.longitude,
          radiusKm: location.radiusKm?.toDouble(),
        );
      } catch (_) {
        return null;
      }
  }
}
