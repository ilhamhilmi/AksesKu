import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../models/route.dart';

/// Klien rute OSRM, padanan `lib/map/osrm.ts` di web Rangkul.
///
/// Memakai server `routed-foot` supaya rute mengikuti jalur pejalan kaki, bukan
/// jalan mobil. Hasil disimpan sementara 5 menit agar GPS yang bergerak
/// beberapa meter tidak memicu request baru.
class OsrmClient {
  OsrmClient({http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      _baseUrl = (baseUrl ?? defaultBaseUrl).replaceAll(RegExp(r'/+$'), '');

  static const defaultBaseUrl =
      'https://routing.openstreetmap.de/routed-foot/route/v1/foot';

  static const _timeout = Duration(seconds: 8);
  static const _cacheTtl = Duration(minutes: 5);

  final http.Client _http;
  final String _baseUrl;
  final _cache = <String, _CachedRoute>{};

  /// Hitung rute dari [origin] ke [destination]. `null` bila gagal.
  Future<WalkingRoute?> fetchRoute({
    required Coordinate origin,
    required RouteDestination destination,
  }) async {
    final key = _cacheKey(origin, destination.coordinate);
    final cached = _cache[key];
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return cached.route;
    }

    var payload = await _request(_buildUrl(origin, destination.coordinate));
    var route = _parse(payload);

    // Titik di dalam kompleks/gang kadang tidak tersambung ke jaringan jalan.
    // snapping=any tetap menempel ke sisi terdekat supaya tujuan masih tercapai.
    if (route == null) {
      payload = await _request(
        _buildUrl(origin, destination.coordinate, snapAny: true),
      );
      route = _parse(payload);
    }

    if (route == null) return null;

    final now = DateTime.now();
    _cache.removeWhere((_, value) => value.expiresAt.isBefore(now));
    _cache[key] = _CachedRoute(route, now.add(_cacheTtl));
    return route;
  }

  String _cacheKey(Coordinate origin, Coordinate destination) => [
    origin.latitude.toStringAsFixed(5),
    origin.longitude.toStringAsFixed(5),
    destination.latitude.toStringAsFixed(5),
    destination.longitude.toStringAsFixed(5),
  ].join(':');

  Uri _buildUrl(
    Coordinate origin,
    Coordinate destination, {
    bool snapAny = false,
  }) {
    final coordinates = [
      '${origin.longitude},${origin.latitude}',
      '${destination.longitude},${destination.latitude}',
    ].join(';');

    return Uri.parse('$_baseUrl/$coordinates').replace(
      queryParameters: {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'true',
        'alternatives': 'false',
        if (snapAny) 'snapping': 'any',
      },
    );
  }

  Future<Map<String, dynamic>?> _request(Uri url) async {
    try {
      final response = await _http
          .get(url, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
      if (response.statusCode != 200) {
        debugPrint('OSRM status ${response.statusCode} for $url');
        return null;
      }
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (error) {
      debugPrint('OSRM request failed: $error');
      return null;
    }
  }

  WalkingRoute? _parse(Map<String, dynamic>? payload) {
    if (payload == null || payload['code'] != 'Ok') return null;

    final routes = payload['routes'];
    if (routes is! List || routes.isEmpty) return null;

    final route = routes.first;
    if (route is! Map) return null;

    final geometry = <Coordinate>[];
    final geometryJson = route['geometry'];
    if (geometryJson is Map && geometryJson['coordinates'] is List) {
      for (final point in geometryJson['coordinates'] as List) {
        if (point is List && point.length >= 2) {
          geometry.add(
            Coordinate(
              latitude: (point[1] as num).toDouble(),
              longitude: (point[0] as num).toDouble(),
            ),
          );
        }
      }
    }

    final steps = <RouteStep>[];
    final legs = route['legs'];
    if (legs is List && legs.isNotEmpty && legs.first is Map) {
      final leg = legs.first as Map;
      final rawSteps = leg['steps'];
      if (rawSteps is List) {
        for (final raw in rawSteps) {
          if (raw is! Map) continue;
          final maneuver = raw['maneuver'];
          final type = maneuver is Map ? '${maneuver['type'] ?? ''}' : '';
          final distance = (raw['distance'] as num?)?.round() ?? 0;

          // Langkah "arrive" tetap dipakai supaya pengguna melihat "Tiba di
          // tujuan." di akhir daftar.
          if (type == 'arrive' && distance > 0) continue;

          Coordinate? location;
          if (maneuver is Map && maneuver['location'] is List) {
            final point = maneuver['location'] as List;
            if (point.length >= 2) {
              location = Coordinate(
                latitude: (point[1] as num).toDouble(),
                longitude: (point[0] as num).toDouble(),
              );
            }
          }

          final modifier = maneuver is Map
              ? '${maneuver['modifier'] ?? ''}'
              : '';
          final exit = maneuver is Map ? maneuver['exit'] as int? : null;
          final road = '${raw['name'] ?? ''}';
          steps.add(
            RouteStep(
              instruction: _describeStep(
                type: type,
                modifier: modifier,
                exit: exit,
                road: road,
              ),
              englishInstruction: _describeEnglishStep(
                type,
                modifier,
                exit,
                road,
              ),
              distanceMeters: distance,
              maneuver: type,
              location: location,
            ),
          );
        }
      }
    }

    return WalkingRoute(
      distanceMeters: (route['distance'] as num?)?.round() ?? 0,
      durationSeconds: (route['duration'] as num?)?.round() ?? 0,
      geometry: geometry,
      steps: steps,
    );
  }
}

class _CachedRoute {
  const _CachedRoute(this.route, this.expiresAt);

  final WalkingRoute route;
  final DateTime expiresAt;
}

String _describeStep({
  required String type,
  required String modifier,
  required int? exit,
  required String road,
}) {
  final name = road.trim();
  String roadName() => name.isEmpty ? 'jalan tanpa nama' : name;

  switch (type) {
    case 'depart':
      return name.isEmpty
          ? 'Mulai perjalanan dari titik ini.'
          : 'Mulai perjalanan di $name.';
    case 'arrive':
      return 'Tiba di tujuan.';
    case 'turn':
      if (modifier.contains('left')) return 'Belok kiri ke ${roadName()}.';
      if (modifier.contains('right')) return 'Belok kanan ke ${roadName()}.';
      return 'Belok ke ${roadName()}.';
    case 'new name':
      return 'Lanjutkan ke ${roadName()}.';
    case 'continue':
      return name.isEmpty ? 'Terus lurus.' : 'Terus lurus di $name.';
    case 'merge':
      return 'Gabung ke ${roadName()}.';
    case 'fork':
      if (modifier.contains('left')) {
        return 'Ambil jalur kiri ke ${roadName()}.';
      }
      if (modifier.contains('right')) {
        return 'Ambil jalur kanan ke ${roadName()}.';
      }
      return 'Ikuti jalur menuju ${roadName()}.';
    case 'end of road':
      if (modifier.contains('left')) {
        return 'Di ujung jalan, belok kiri ke ${roadName()}.';
      }
      if (modifier.contains('right')) {
        return 'Di ujung jalan, belok kanan ke ${roadName()}.';
      }
      return 'Di ujung jalan, lanjutkan ke ${roadName()}.';
    case 'roundabout':
    case 'rotary':
      return exit == null
          ? 'Masuk bundaran dan ambil jalan keluar yang sesuai.'
          : 'Masuk bundaran dan ambil jalan keluar ke-$exit.';
    case 'on ramp':
      return 'Masuk jalur ${roadName()}.';
    case 'off ramp':
      return 'Keluar menuju ${roadName()}.';
    default:
      return name.isEmpty
          ? 'Lanjutkan perjalanan.'
          : 'Lanjutkan melalui ${roadName()}.';
  }
}

String _describeEnglishStep(
  String type,
  String modifier,
  int? exit,
  String road,
) {
  final name = road.trim();
  final target = name.isEmpty ? 'the unnamed road' : name;
  final direction = modifier.contains('left')
      ? 'left'
      : modifier.contains('right')
      ? 'right'
      : '';
  return switch (type) {
    'depart' => name.isEmpty ? 'Start here.' : 'Start on $name.',
    'arrive' => 'You have arrived.',
    'turn' => 'Turn${direction.isEmpty ? '' : ' $direction'} onto $target.',
    'new name' => 'Continue onto $target.',
    'continue' =>
      name.isEmpty ? 'Continue straight.' : 'Continue straight on $name.',
    'merge' => 'Merge onto $target.',
    'fork' =>
      direction.isEmpty
          ? 'Follow the path toward $target.'
          : 'Keep $direction toward $target.',
    'end of road' =>
      direction.isEmpty
          ? 'At the end of the road, continue onto $target.'
          : 'At the end of the road, turn $direction onto $target.',
    'roundabout' || 'rotary' =>
      exit == null
          ? 'Enter the roundabout and take the appropriate exit.'
          : 'At the roundabout, take exit $exit.',
    'on ramp' => 'Take the ramp onto $target.',
    'off ramp' => 'Take the exit toward $target.',
    _ => name.isEmpty ? 'Continue ahead.' : 'Continue along $name.',
  };
}

/// Jarak dengan satuan meter/kilometer.
String formatRouteDistance(num meters, {String language = 'id'}) {
  final value = meters.round();
  final whole = NumberFormat.decimalPattern(language);
  if (value < 1000) return '${whole.format(value)} m';

  final km = value / 1000;
  final text = km >= 10
      ? whole.format(km.round())
      : NumberFormat.decimalPatternDigits(
          locale: language,
          decimalDigits: 1,
        ).format(km);
  return '$text km';
}

/// Estimasi waktu dalam menit; minimal 1 menit.
String formatRouteDuration(num seconds, {String language = 'id'}) {
  final minutes = (seconds / 60).round().clamp(1, 1 << 30);
  final unit = language == 'en'
      ? (minutes == 1 ? 'minute' : 'minutes')
      : 'menit';
  return '${NumberFormat.decimalPattern(language).format(minutes)} $unit';
}
