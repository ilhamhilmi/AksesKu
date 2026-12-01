/// Koordinat geografis dalam derajat.
class Coordinate {
  const Coordinate({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  /// Format untuk ditampilkan, mis. `-6.22165, 106.90740`.
  String get label =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}

/// Titik tujuan navigasi.
class RouteDestination {
  const RouteDestination({required this.label, required this.coordinate});

  final String label;
  final Coordinate coordinate;
}

/// Satu langkah petunjuk arah dari OSRM.
class RouteStep {
  const RouteStep({
    required this.instruction,
    this.englishInstruction,
    required this.distanceMeters,
    this.maneuver = '',
    this.location,
  });

  /// Instruksi siap baca, mis. "Belok kiri ke Jalan Melati."
  final String instruction;
  final String? englishInstruction;

  String instructionFor(String language) =>
      language == 'en' ? englishInstruction ?? instruction : instruction;

  /// Panjang langkah ini.
  final int distanceMeters;

  /// Jenis manuver OSRM (`turn`, `arrive`, …), dipakai untuk ikon.
  final String maneuver;

  /// Titik awal manuver di peta, bila tersedia.
  final Coordinate? location;
}

/// Hasil perhitungan rute OSRM.
class WalkingRoute {
  const WalkingRoute({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
  });

  final int distanceMeters;
  final int durationSeconds;

  /// Garis rute berurutan dari titik awal ke tujuan.
  final List<Coordinate> geometry;

  final List<RouteStep> steps;
}
