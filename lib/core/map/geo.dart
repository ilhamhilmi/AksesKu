import 'dart:math' as math;

import '../../models/route.dart';

const _metersPerDegreeLatitude = 110574.0;
const _metersPerDegreeLongitude = 111320.0;

/// Posisi titik terhadap sebuah garis rute.
class RouteLocation {
  const RouteLocation({
    required this.distanceToRouteMeters,
    required this.distanceAlongMeters,
    required this.remainingMeters,
    required this.segmentIndex,
  });

  /// Jarak titik ke garis rute.
  final double distanceToRouteMeters;

  /// Jarak dari awal rute ke titik terdekat di rute.
  final double distanceAlongMeters;

  /// Sisa jarak menuju ujung rute, termasuk jarak kembali ke rute.
  final double remainingMeters;

  /// Indeks segmen rute terdekat.
  final int segmentIndex;
}

double _toRadians(double degrees) => degrees * math.pi / 180;

/// Jarak dua koordinat di permukaan bumi (meter).
double haversineMeters(Coordinate a, Coordinate b) {
  const earthRadius = 6371000.0;
  final deltaLat = _toRadians(b.latitude - a.latitude);
  final deltaLon = _toRadians(b.longitude - a.longitude);
  final lat1 = _toRadians(a.latitude);
  final lat2 = _toRadians(b.latitude);

  final h =
      math.pow(math.sin(deltaLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(deltaLon / 2), 2);

  return 2 * earthRadius * math.asin(math.min(1, math.sqrt(h)));
}

({double distance, double ratio, double length}) _segmentMetrics(
  Coordinate point,
  Coordinate from,
  Coordinate to,
) {
  final referenceLatitude = ((from.latitude + to.latitude) / 2) * math.pi / 180;
  final metersPerLongitude =
      _metersPerDegreeLongitude * math.cos(referenceLatitude);

  final bx = (to.longitude - from.longitude) * metersPerLongitude;
  final by = (to.latitude - from.latitude) * _metersPerDegreeLatitude;
  final px = (point.longitude - from.longitude) * metersPerLongitude;
  final py = (point.latitude - from.latitude) * _metersPerDegreeLatitude;

  final length = math.sqrt(bx * bx + by * by);
  if (length == 0) {
    return (distance: math.sqrt(px * px + py * py), ratio: 0.0, length: 0.0);
  }

  final ratio = ((px * bx + py * by) / (length * length)).clamp(0.0, 1.0);
  final nearestX = ratio * bx;
  final nearestY = ratio * by;

  return (
    distance: math.sqrt(
      math.pow(px - nearestX, 2) + math.pow(py - nearestY, 2),
    ),
    ratio: ratio,
    length: length,
  );
}

/// Cari posisi titik terhadap rute: jarak ke garis, jarak dari awal rute, dan
/// sisa jarak. Dipakai untuk progres navigasi live.
RouteLocation? locateOnRoute(Coordinate point, List<Coordinate> geometry) {
  if (geometry.isEmpty) return null;

  if (geometry.length == 1) {
    final only = geometry.first;
    return RouteLocation(
      distanceToRouteMeters: haversineMeters(point, only),
      distanceAlongMeters: 0,
      remainingMeters: 0,
      segmentIndex: 0,
    );
  }

  var cumulative = 0.0;
  var bestDistance = double.infinity;
  var bestAlong = 0.0;
  var bestSegment = 0;

  for (var index = 0; index < geometry.length - 1; index++) {
    final metrics = _segmentMetrics(
      point,
      geometry[index],
      geometry[index + 1],
    );

    if (metrics.distance < bestDistance) {
      bestDistance = metrics.distance;
      bestAlong = cumulative + metrics.ratio * metrics.length;
      bestSegment = index;
    }

    cumulative += metrics.length;
  }

  return RouteLocation(
    distanceToRouteMeters: bestDistance,
    distanceAlongMeters: bestAlong,
    remainingMeters: math.max(0, cumulative - bestAlong) + bestDistance,
    segmentIndex: bestSegment,
  );
}

/// Jarak dari awal rute ke titik terdekat, dipakai untuk memilih langkah aktif.
double distanceAlongRoute(Coordinate point, List<Coordinate> geometry) {
  return locateOnRoute(point, geometry)?.distanceAlongMeters ?? 0;
}

/// Arah awal dari [from] ke [to] dalam derajat (0 = utara, searah jarum jam).
double bearingDegrees(Coordinate from, Coordinate to) {
  final lat1 = _toRadians(from.latitude);
  final lat2 = _toRadians(to.latitude);
  final deltaLon = _toRadians(to.longitude - from.longitude);

  final y = math.sin(deltaLon) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(deltaLon);

  final degrees = math.atan2(y, x) * 180 / math.pi;
  return (degrees % 360 + 360) % 360;
}

/// Titik sejauh [distanceMeters] dari [from] pada arah [bearingDegrees].
Coordinate destinationPoint(
  Coordinate from,
  double bearingDegrees,
  double distanceMeters,
) {
  const earthRadius = 6371000.0;
  final angular = distanceMeters / earthRadius;
  final theta = _toRadians(bearingDegrees);
  final lat1 = _toRadians(from.latitude);
  final lon1 = _toRadians(from.longitude);

  final lat2 = math.asin(
    math.sin(lat1) * math.cos(angular) +
        math.cos(lat1) * math.sin(angular) * math.cos(theta),
  );
  final lon2 =
      lon1 +
      math.atan2(
        math.sin(theta) * math.sin(angular) * math.cos(lat1),
        math.cos(angular) - math.sin(lat1) * math.sin(lat2),
      );

  return Coordinate(
    latitude: lat2 * 180 / math.pi,
    longitude: (lon2 * 180 / math.pi + 540) % 360 - 180,
  );
}

/// Perkiraan ukuran satu piksel peta dalam meter pada [zoom] tertentu.
double metersPerPixel(double latitude, double zoom) {
  const earthCircumference = 40075016.686;
  return earthCircumference *
      math.cos(_toRadians(latitude)) /
      (256 * math.pow(2, zoom));
}

/// Arah rute beberapa meter di depan [point], untuk memutar peta saat kompas
/// tidak tersedia. `null` bila rute terlalu pendek.
double? routeBearingAhead(
  Coordinate point,
  List<Coordinate> geometry, {
  double lookAheadMeters = 25,
}) {
  if (geometry.length < 2) return null;

  final location = locateOnRoute(point, geometry);
  if (location == null) return null;

  final targetAlong = location.distanceAlongMeters + lookAheadMeters;
  var cumulative = 0.0;

  for (var index = 0; index < geometry.length - 1; index++) {
    final segmentLength = haversineMeters(geometry[index], geometry[index + 1]);
    if (segmentLength <= 0) continue;

    if (cumulative + segmentLength >= targetAlong) {
      final ratio = ((targetAlong - cumulative) / segmentLength).clamp(
        0.0,
        1.0,
      );
      final target = Coordinate(
        latitude:
            geometry[index].latitude +
            (geometry[index + 1].latitude - geometry[index].latitude) * ratio,
        longitude:
            geometry[index].longitude +
            (geometry[index + 1].longitude - geometry[index].longitude) * ratio,
      );
      return bearingDegrees(point, target);
    }

    cumulative += segmentLength;
  }

  return bearingDegrees(geometry[geometry.length - 2], geometry.last);
}
