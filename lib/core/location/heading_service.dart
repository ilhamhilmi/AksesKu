import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Sumber arah hadap perangkat dalam derajat (0 = utara, searah jarum jam).
abstract interface class HeadingService {
  Stream<double> get headings;

  void dispose();
}

/// Kompas dari magnetometer + accelerometer.
///
/// Nilai magnetometer saja tidak cukup saat ponsel dimiringkan, jadi vektor
/// gravitasi dipakai untuk memproyeksikan medan magnet ke bidang datar
/// (tilt-compensated). Bila perangkat tidak punya sensor, stream tidak
/// mengeluarkan nilai dan halaman memakai arah rute sebagai cadangan.
class CompassHeadingService implements HeadingService {
  CompassHeadingService() {
    _start();
  }

  final _controller = StreamController<double>.broadcast();
  StreamSubscription<AccelerometerEvent>? _accelerometerSub;
  StreamSubscription<MagnetometerEvent>? _magnetometerSub;

  double? _ax, _ay, _az;
  double? _mx, _my, _mz;

  @override
  Stream<double> get headings => _controller.stream;

  void _start() {
    _accelerometerSub =
        accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen((event) {
              _ax = event.x;
              _ay = event.y;
              _az = event.z;
              _emit();
            }, onError: (_) {});

    _magnetometerSub =
        magnetometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen((event) {
              _mx = event.x;
              _my = event.y;
              _mz = event.z;
              _emit();
            }, onError: (_) {});
  }

  void _emit() {
    final heading = magneticHeading(
      ax: _ax,
      ay: _ay,
      az: _az,
      mx: _mx,
      my: _my,
      mz: _mz,
    );

    if (heading != null && !_controller.isClosed) {
      _controller.add(heading);
    }
  }

  @override
  void dispose() {
    unawaited(_accelerometerSub?.cancel());
    unawaited(_magnetometerSub?.cancel());
    unawaited(_controller.close());
  }
}

/// Hitung arah hadap dari vektor accelerometer dan magnetometer.
///
/// Mengembalikan `null` bila data belum lengkap atau vektornya tidak valid.
/// [ax]/[ay]/[az] adalah gravitasi (m/s²) dan [mx]/[my]/[mz] medan magnet
/// (µT) pada sumbu perangkat.
double? magneticHeading({
  required double? ax,
  required double? ay,
  required double? az,
  required double? mx,
  required double? my,
  required double? mz,
}) {
  if (ax == null || ay == null || az == null) return null;
  if (mx == null || my == null || mz == null) return null;

  final gravity = math.sqrt(ax * ax + ay * ay + az * az);
  if (gravity < 1e-3) return null;

  // Sumbu "atas" perangkat di dunia nyata.
  final ux = ax / gravity;
  final uy = ay / gravity;
  final uz = az / gravity;

  // Arah timur = medan magnet × gravitasi.
  var ex = my * uz - mz * uy;
  var ey = mz * ux - mx * uz;
  var ez = mx * uy - my * ux;

  final eastLength = math.sqrt(ex * ex + ey * ey + ez * ez);
  if (eastLength < 1e-6) return null;

  ex /= eastLength;
  ey /= eastLength;
  ez /= eastLength;

  // Arah utara = gravitasi × timur.
  final nx = uy * ez - uz * ey;
  final ny = uz * ex - ux * ez;

  if (nx.abs() < 1e-9 && ny.abs() < 1e-9) return null;

  final degrees = math.atan2(ey, ny) * 180 / math.pi;
  return (degrees % 360 + 360) % 360;
}
