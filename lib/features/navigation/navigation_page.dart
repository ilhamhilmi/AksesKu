import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:latlong2/latlong.dart';

import '../../core/location/location_service.dart';
import '../../core/map/geo.dart';
import '../../core/map/osrm_client.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/place_category.dart';
import '../../models/route.dart';

/// Warna garis rute, sama dengan web Rangkul.
const _routeBlue = Color(0xFF2563EB);

/// Halaman navigasi live: peta rute OSRM dari lokasi perangkat ke tujuan.
///
/// Padanan `components/map/navigation-experience.tsx` di web, disederhanakan
/// untuk layar ponsel: peta penuh dengan panel bawah berisi petunjuk arah.
class NavigationPage extends StatefulWidget {
  const NavigationPage({
    super.key,
    required this.destination,
    this.category,
    this.locationService,
    this.osrmClient,
  });

  final RouteDestination destination;

  /// Kategori tujuan, hanya untuk ikon pin.
  final PlaceCategory? category;

  /// Bisa diganti di test.
  final LocationService? locationService;
  final OsrmClient? osrmClient;

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

enum _RouteStatus { idle, loading, ready, error }

class _NavigationPageState extends State<NavigationPage> {
  static const _locationUpdateMeters = 5.0;
  static const _routeRefreshMeters = 150.0;
  static const _offRouteMeters = 60.0;
  static const _offRouteConfirmations = 2;

  late final LocationService _location =
      widget.locationService ?? const GeolocatorLocationService();
  late final OsrmClient _osrm = widget.osrmClient ?? OsrmClient();
  final _mapController = MapController();

  StreamSubscription<LocationFix>? _positionSub;
  Timer? _locateTimeout;
  FlutterTts? _tts;

  Coordinate? _origin;
  double? _accuracyMeters;
  bool _locating = true;
  String? _locationError;

  WalkingRoute? _route;
  _RouteStatus _routeStatus = _RouteStatus.idle;
  int _requestId = 0;

  Coordinate? _lastRouteOrigin;
  int _offRouteStreak = 0;

  bool _followUser = true;
  bool _voice = false;
  String? _announcedStep;
  bool _mapReady = false;

  bool _tileWarning = false;
  int _tileErrors = 0;

  @override
  void initState() {
    super.initState();
    _startLocation();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _locateTimeout?.cancel();
    unawaited(_tts?.stop());
    _mapController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- lokasi

  Future<void> _startLocation() async {
    _locateTimeout?.cancel();
    await _positionSub?.cancel();
    if (!mounted) return;

    setState(() {
      _locating = true;
      _locationError = null;
    });

    try {
      await _location.ensurePermission();
    } on LocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = error.message;
      });
      return;
    }

    if (!mounted) return;

    try {
      _positionSub = _location.watchPosition().listen(
        _onFix,
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _locating = false;
            _locationError =
                'Lokasi perangkat belum tersedia. Pastikan GPS atau layanan '
                'lokasi menyala dan kamu berada di area dengan sinyal.';
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError =
            'Lokasi perangkat tidak dapat dibaca. Coba lagi di area dengan '
            'sinyal yang lebih baik.';
      });
      return;
    }

    // Jangan biarkan "Mencari lokasi…" berputar selamanya.
    _locateTimeout = Timer(const Duration(seconds: 20), () {
      if (!mounted || _origin != null) return;
      setState(() {
        _locating = false;
        _locationError =
            'Membaca lokasi terlalu lama. Coba lagi di area dengan sinyal '
            'yang lebih baik.';
      });
    });
  }

  void _onFix(LocationFix fix) {
    final previous = _origin;
    if (previous != null &&
        haversineMeters(previous, fix.coordinate) < _locationUpdateMeters) {
      return;
    }

    _locateTimeout?.cancel();
    if (!mounted) return;

    setState(() {
      _origin = fix.coordinate;
      _accuracyMeters = fix.accuracyMeters;
      _locating = false;
      _locationError = null;
    });

    if (_followUser) {
      if (_mapReady) {
        _mapController.move(
          LatLng(fix.coordinate.latitude, fix.coordinate.longitude),
          16,
        );
      }
    }

    _maybeFetchRoute();
    _syncVoice();
  }

  // ---------------------------------------------------------------- rute

  void _maybeFetchRoute() {
    final origin = _origin;
    if (origin == null) return;

    final previous = _lastRouteOrigin;
    final movedFar =
        previous == null ||
        haversineMeters(previous, origin) > _routeRefreshMeters;
    final offRoute =
        _route != null &&
        (locateOnRoute(origin, _route!.geometry)?.distanceToRouteMeters ?? 0) >
            _offRouteMeters;

    // Satu sampel GPS yang meleset tidak cukup untuk membuang rute; tunggu
    // beberapa sampel supaya garis tidak dihitung ulang terus.
    _offRouteStreak = offRoute ? _offRouteStreak + 1 : 0;
    final confirmedOffRoute = _offRouteStreak >= _offRouteConfirmations;

    if (!movedFar && !confirmedOffRoute) return;
    if (_routeStatus == _RouteStatus.loading) return;

    _offRouteStreak = 0;
    _lastRouteOrigin = origin;
    unawaited(_fetchRoute(origin));
  }

  Future<void> _fetchRoute(Coordinate origin) async {
    final requestId = ++_requestId;
    final isFirstRoute = _route == null;

    setState(() => _routeStatus = _RouteStatus.loading);

    final route = await _osrm.fetchRoute(
      origin: origin,
      destination: widget.destination,
    );

    if (!mounted || requestId != _requestId) return;

    if (route == null) {
      setState(() => _routeStatus = _RouteStatus.error);
      return;
    }

    setState(() {
      _route = route;
      _routeStatus = _RouteStatus.ready;
      if (isFirstRoute) _followUser = false;
    });

    if (isFirstRoute) _fitRoute(route);
    _syncVoice();
  }

  void _fitRoute(WalkingRoute route) {
    if (route.geometry.length < 2) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      final height = MediaQuery.sizeOf(context).height;
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: [
            for (final point in route.geometry)
              LatLng(point.latitude, point.longitude),
          ],
          // Sisakan ruang untuk panel bawah supaya rute tidak tertutup.
          padding: EdgeInsets.fromLTRB(40, 40, 40, height * 0.52),
          maxZoom: 17,
        ),
      );
    });
  }

  void _followLocation() {
    final origin = _origin;
    if (origin == null) {
      unawaited(_startLocation());
      return;
    }

    setState(() => _followUser = true);
    if (_mapReady) {
      _mapController.move(LatLng(origin.latitude, origin.longitude), 16);
    }
  }

  // ---------------------------------------------------------------- progres

  _NavigationProgress? get _progress {
    final origin = _origin;
    final route = _route;
    if (origin == null || route == null) return null;
    return _buildProgress(origin, route);
  }

  _NavigationProgress? _buildProgress(Coordinate origin, WalkingRoute route) {
    final location = locateOnRoute(origin, route.geometry);
    if (location == null) return null;

    final stepDistances = <double?>[];
    for (var index = 0; index < route.steps.length; index++) {
      final point = route.steps[index].location;
      stepDistances.add(
        point == null
            ? (index == 0 ? 0 : null)
            : distanceAlongRoute(point, route.geometry),
      );
    }

    var activeStepIndex = 0;
    for (var index = 0; index < stepDistances.length; index++) {
      final distance = stepDistances[index];
      if (distance == null) continue;
      activeStepIndex = index;
      if (distance >= location.distanceAlongMeters + 3) break;
    }

    final activeDistance = stepDistances.isEmpty
        ? null
        : stepDistances[activeStepIndex];
    final distanceToNextManeuver = activeDistance == null
        ? location.remainingMeters
        : math.max(0.0, activeDistance - location.distanceAlongMeters);

    final remainingRatio = route.distanceMeters > 0
        ? (location.remainingMeters / route.distanceMeters).clamp(0.0, 1.0)
        : 0.0;

    return _NavigationProgress(
      activeStepIndex: activeStepIndex,
      activeStep: route.steps.isEmpty ? null : route.steps[activeStepIndex],
      distanceToNextManeuver: distanceToNextManeuver,
      remainingMeters: location.remainingMeters,
      remainingSeconds: math.max(
        0,
        (route.durationSeconds * remainingRatio).round(),
      ),
    );
  }

  // ---------------------------------------------------------------- suara

  Future<void> _toggleVoice() async {
    if (_voice) {
      await _tts?.stop();
      if (mounted) setState(() => _voice = false);
      return;
    }

    try {
      final tts = _tts ??= FlutterTts();
      await tts.setLanguage('id-ID');
      await tts.setSpeechRate(0.45);
      await tts.setVolume(1);
      if (!mounted) return;
      setState(() {
        _voice = true;
        _announcedStep = null;
      });
      _syncVoice();
    } catch (_) {
      if (!mounted) return;
      _showMessage('Panduan suara belum tersedia di perangkat ini.');
    }
  }

  void _syncVoice() {
    if (!_voice) return;
    final progress = _progress;
    final step = progress?.activeStep;
    if (progress == null || step == null) return;
    final key = '${progress.activeStepIndex}:${step.instruction}';
    if (_announcedStep == key) return;

    _announcedStep = key;
    unawaited(_tts?.speak(step.instruction) ?? Future<void>.value());
    SemanticsService.sendAnnouncement(
      View.of(context),
      step.instruction,
      TextDirection.ltr,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Navigasi'),
            Text(
              widget.destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final panelHeight = math.min(constraints.maxHeight * 0.54, 460.0);
          return Stack(
            children: [
              Positioned.fill(child: _buildMap()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: panelHeight,
                child: _buildPanel(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap() {
    final destination = widget.destination.coordinate;
    final origin = _origin;
    final route = _route;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(destination.latitude, destination.longitude),
            initialZoom: 16,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _mapReady = true;
              final origin = _origin;
              if (_followUser && origin != null) {
                _mapController.move(
                  LatLng(origin.latitude, origin.longitude),
                  16,
                );
              }
            },
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && _followUser) {
                setState(() => _followUser = false);
              }
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.hci_flutter',
              maxNativeZoom: 19,
              errorTileCallback: (tile, error, stackTrace) {
                _tileErrors++;
                if (_tileErrors == 3 && mounted) {
                  setState(() => _tileWarning = true);
                }
              },
            ),
            if (route != null && route.geometry.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [
                      for (final point in route.geometry)
                        LatLng(point.latitude, point.longitude),
                    ],
                    strokeWidth: 5,
                    color: _routeBlue,
                    borderStrokeWidth: 4,
                    borderColor: AppColors.white,
                  ),
                ],
              ),
            if (origin != null &&
                _accuracyMeters != null &&
                _accuracyMeters! < 200)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: LatLng(origin.latitude, origin.longitude),
                    radius: _accuracyMeters!,
                    useRadiusInMeter: true,
                    color: _routeBlue.withValues(alpha: 0.08),
                    borderColor: _routeBlue.withValues(alpha: 0.35),
                    borderStrokeWidth: 1,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(destination.latitude, destination.longitude),
                  width: 48,
                  height: 48,
                  child: Semantics(
                    label: 'Lokasi tujuan, ${widget.destination.label}',
                    child: _DestinationPin(category: widget.category),
                  ),
                ),
                if (origin != null)
                  Marker(
                    point: LatLng(origin.latitude, origin.longitude),
                    width: 36,
                    height: 36,
                    child: Semantics(
                      label: 'Lokasi Anda',
                      child: const _UserDot(),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          left: AppSpacing.md,
          top: AppSpacing.md,
          child: _StatusChip(
            live: _origin != null,
            locating: _locating,
            failed: _locationError != null && _origin == null,
          ),
        ),
        if (_origin != null && !_followUser)
          Positioned(
            right: AppSpacing.md,
            top: AppSpacing.md,
            child: _FollowButton(onPressed: _followLocation),
          ),
      ],
    );
  }

  Widget _buildPanel() {
    final theme = Theme.of(context);
    final progress = _progress;
    final route = _route;

    final remainingLabel = progress != null
        ? formatRouteDistance(progress.remainingMeters)
        : route != null
        ? formatRouteDistance(route.distanceMeters)
        : '—';
    final durationLabel = progress != null
        ? formatRouteDuration(progress.remainingSeconds)
        : route != null
        ? formatRouteDuration(route.durationSeconds)
        : '—';

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text('Navigasi live', style: theme.textTheme.titleLarge),
              ),
              if (_accuracyMeters != null && _origin != null)
                Text(
                  'Akurasi ±${_accuracyMeters!.round()} m',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (_locationError != null && _origin == null)
            _buildLocationError(theme)
          else
            _buildManeuverCard(theme, progress),

          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.route_rounded,
                  label: 'Jarak tersisa',
                  value: progress != null || route != null
                      ? remainingLabel
                      : '—',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatTile(
                  icon: Icons.schedule_rounded,
                  label: 'Estimasi',
                  value: progress != null || route != null
                      ? durationLabel
                      : '—',
                ),
              ),
            ],
          ),

          if (_locationError != null && _origin != null) ...[
            const SizedBox(height: AppSpacing.md),
            _WarningCard(message: _locationError!),
          ],

          if (_routeStatus == _RouteStatus.error) ...[
            const SizedBox(height: AppSpacing.md),
            _WarningCard(
              message:
                  'Rute gagal dihitung. Periksa koneksi internet, lalu coba '
                  'lagi.',
              actionLabel: 'Hitung ulang rute',
              onAction: () {
                _lastRouteOrigin = null;
                final origin = _origin;
                if (origin != null) unawaited(_fetchRoute(origin));
              },
            ),
          ],

          if (_tileWarning) ...[
            const SizedBox(height: AppSpacing.md),
            _WarningCard(
              message:
                  'Peta tidak dapat memuat gambar jalan. Petunjuk arah teks '
                  'tetap bisa dipakai. Koordinat tujuan: '
                  '${widget.destination.coordinate.label}.',
            ),
          ],

          const SizedBox(height: AppSpacing.sm),
          Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _voice,
              onChanged: (_) => unawaited(_toggleVoice()),
              secondary: Icon(
                _voice ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                color: AppColors.primary700,
              ),
              title: Text('Panduan suara', style: theme.textTheme.titleSmall),
              subtitle: Text(
                'Langkah baru dibacakan otomatis.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),
          Text('Petunjuk arah', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),

          if (route != null && route.steps.isNotEmpty)
            for (var index = 0; index < route.steps.length; index++)
              _StepTile(
                index: index,
                step: route.steps[index],
                active: progress?.activeStepIndex == index,
                done: progress != null && index < progress.activeStepIndex,
                distanceToNext: progress?.distanceToNextManeuver,
              )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'Petunjuk arah muncul setelah lokasi perangkat terbaca dan '
                'rute berhasil dihitung.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ),

          const SizedBox(height: AppSpacing.lg),
          Text(
            'Peta © OpenStreetMap contributors · rute OSRM',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.inkMuted,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationError(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warning50,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.warning600),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_off_rounded,
                size: 20,
                color: AppColors.warning700,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _locationError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              OutlinedButton.icon(
                onPressed: () => unawaited(_startLocation()),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppColors.warning700,
                  side: const BorderSide(color: AppColors.warning600),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('Coba baca lokasi lagi'),
              ),
              TextButton.icon(
                onPressed: () => unawaited(_location.openAppSettings()),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppColors.warning700,
                ),
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('Buka pengaturan'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManeuverCard(ThemeData theme, _NavigationProgress? progress) {
    final step = progress?.activeStep;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: _routeBlue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: _routeBlue.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: _routeBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.navigation_rounded,
              color: AppColors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: step != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress!.distanceToNextManeuver < 15
                            ? 'Sekarang'
                            : '${formatRouteDistance(progress.distanceToNextManeuver)} lagi',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _routeBlue,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        step.instruction,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      if (_locating || _routeStatus == _RouteStatus.loading)
                        const Padding(
                          padding: EdgeInsets.only(right: AppSpacing.sm),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary700,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          _locating
                              ? 'Meminta lokasi perangkat…'
                              : _routeStatus == _RouteStatus.loading
                              ? 'Menghitung rute…'
                              : 'Petunjuk arah akan muncul setelah rute '
                                    'berhasil dihitung.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ model

class _NavigationProgress {
  const _NavigationProgress({
    required this.activeStepIndex,
    required this.activeStep,
    required this.distanceToNextManeuver,
    required this.remainingMeters,
    required this.remainingSeconds,
  });

  final int activeStepIndex;
  final RouteStep? activeStep;
  final double distanceToNextManeuver;
  final double remainingMeters;
  final int remainingSeconds;
}

// ---------------------------------------------------------------- widgets

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.live,
    required this.locating,
    required this.failed,
  });

  final bool live;
  final bool locating;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final color = live
        ? AppColors.success600
        : failed
        ? AppColors.danger600
        : AppColors.warning600;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        boxShadow: AppShadows.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            live
                ? 'Lokasi live'
                : failed
                ? 'Lokasi tidak aktif'
                : locating
                ? 'Mencari lokasi…'
                : 'Lokasi belum aktif',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ikuti lokasi saya',
      child: Material(
        color: AppColors.surface,
        elevation: 2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 18,
                  color: AppColors.primary700,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  'Ikuti lokasi',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: AppColors.primary700, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DestinationPin extends StatelessWidget {
  const _DestinationPin({this.category});

  final PlaceCategory? category;

  @override
  Widget build(BuildContext context) {
    final accent = category?.strongColor ?? AppColors.primary700;

    return Container(
      decoration: BoxDecoration(
        color: accent,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        category?.icon ?? Icons.place_rounded,
        color: AppColors.white,
        size: 22,
      ),
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: _routeBlue,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0x332563EB), blurRadius: 8, spreadRadius: 2),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary700),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.inkMuted,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warning50,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.warning600),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: AppColors.warning700,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning700,
                  ),
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: AppColors.warning700,
                side: const BorderSide(color: AppColors.warning600),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.index,
    required this.step,
    required this.active,
    required this.done,
    this.distanceToNext,
  });

  final int index;
  final RouteStep step;
  final bool active;
  final bool done;
  final double? distanceToNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: active ? _routeBlue.withValues(alpha: 0.06) : null,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: active
            ? Border.all(color: _routeBlue.withValues(alpha: 0.25))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active
                  ? _routeBlue
                  : done
                  ? AppColors.success50
                  : AppColors.surface,
              shape: BoxShape.circle,
              border: active || done ? null : Border.all(color: AppColors.line),
            ),
            child: done
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.success700,
                  )
                : Text(
                    '${index + 1}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: active ? AppColors.white : AppColors.inkMuted,
                      fontSize: 12,
                      letterSpacing: 0,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.instruction,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: done ? AppColors.inkMuted : AppColors.ink,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (active && distanceToNext != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      distanceToNext! < 15
                          ? 'Lakukan sekarang'
                          : '${formatRouteDistance(distanceToNext!)} lagi',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _routeBlue,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
