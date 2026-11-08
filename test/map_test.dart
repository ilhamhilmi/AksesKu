import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/map/geo.dart';
import 'package:hci_flutter/core/map/osrm_client.dart';
import 'package:hci_flutter/models/route.dart';

void main() {
  const start = Coordinate(latitude: -6.210000, longitude: 106.900000);
  const middle = Coordinate(latitude: -6.215000, longitude: 106.904000);
  const end = Coordinate(latitude: -6.221655, longitude: 106.907398);

  group('geo', () {
    test('haversineMeters menghitung jarak dua titik', () {
      final distance = haversineMeters(start, end);

      expect(distance, greaterThan(1300));
      expect(distance, lessThan(1600));
    });

    test('locateOnRoute menempelkan titik di garis sebagai jarak nol', () {
      final location = locateOnRoute(middle, [start, middle, end]);

      expect(location, isNotNull);
      expect(location!.distanceToRouteMeters, lessThan(1));
      expect(location.distanceAlongMeters, greaterThan(0));
      expect(location.remainingMeters, greaterThan(0));
    });

    test('titik di luar rute punya jarak ke garis dan sisa jarak', () {
      const offRoute = Coordinate(latitude: -6.214000, longitude: 106.906000);
      final location = locateOnRoute(offRoute, [start, middle, end]);

      expect(location, isNotNull);
      expect(location!.distanceToRouteMeters, greaterThan(50));
      expect(
        location.remainingMeters,
        greaterThan(location.distanceToRouteMeters),
      );
    });

    test('rute kosong mengembalikan null', () {
      expect(locateOnRoute(start, const []), isNull);
    });

    test('bearingDegrees memberi arah mata angin utama', () {
      const north = Coordinate(latitude: -6.209000, longitude: 106.900000);
      const east = Coordinate(latitude: -6.210000, longitude: 106.901000);
      const south = Coordinate(latitude: -6.211000, longitude: 106.900000);

      expect(bearingDegrees(start, north), closeTo(0, 0.5));
      expect(bearingDegrees(start, east), closeTo(90, 0.5));
      expect(bearingDegrees(start, south), closeTo(180, 0.5));
    });

    test('destinationPoint memindahkan titik sesuai jarak', () {
      final moved = destinationPoint(start, 90, 1000);

      expect(haversineMeters(start, moved), closeTo(1000, 1));
      expect(bearingDegrees(start, moved), closeTo(90, 0.5));
    });

    test('metersPerPixel mengecil saat zoom bertambah', () {
      final zoom16 = metersPerPixel(0, 16);
      final zoom18 = metersPerPixel(0, 18);

      expect(zoom16, greaterThan(1));
      expect(zoom16, lessThan(3));
      expect(zoom18, closeTo(zoom16 / 4, 0.001));
    });

    test('routeBearingAhead mengikuti arah segmen berikutnya', () {
      final bearing = routeBearingAhead(start, [start, middle, end]);

      expect(bearing, isNotNull);
      expect(bearing!, greaterThan(100));
      expect(bearing, lessThan(170));
    });
  });

  group('format rute', () {
    test('jarak memakai meter di bawah 1 km', () {
      expect(formatRouteDistance(0), '0 m');
      expect(formatRouteDistance(950), '950 m');
      expect(formatRouteDistance(1250), '1,3 km');
      expect(formatRouteDistance(15000), '15 km');
    });

    test('durasi minimal satu menit', () {
      expect(formatRouteDuration(20), '1 menit');
      expect(formatRouteDuration(1200), '20 menit');
      expect(formatRouteDuration(3600), '60 menit');
    });
  });
}
