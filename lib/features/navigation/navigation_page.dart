import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/app_preferences.dart';
import '../../core/location/heading_service.dart';
import '../../core/location/location_service.dart';
import '../../core/map/geo.dart';
import '../../core/map/map_tile_theme.dart';
import '../../core/map/osrm_client.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';
import '../../models/place_category.dart';
import '../../models/route.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/skeleton.dart';
import 'route_notice_dialog.dart';

/// Warna garis rute, sama dengan web Rangkul.
const _routeBlue = Color(0xFF2563EB);
const _fullPanelRatio = 0.98;

({Color background, Color foreground, Color border}) _warningColors(
  ThemeData theme,
) => theme.brightness == Brightness.dark
    ? (
        background: const Color(0xFF392B14),
        foreground: const Color(0xFFFFDA91),
        border: const Color(0xFFAA8749),
      )
    : (
        background: AppColors.warning50,
        foreground: AppColors.warning700,
        border: AppColors.warning600,
      );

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
    this.headingService,
  });

  final RouteDestination destination;

  /// Kategori tujuan, hanya untuk ikon pin.
  final PlaceCategory? category;

  /// Bisa diganti di test.
  final LocationService? locationService;
  final OsrmClient? osrmClient;
  final HeadingService? headingService;

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

enum _RouteStatus { idle, loading, ready, error }

/// Tiga posisi berhenti panel bawah.
enum _SheetAnchor { peek, compact, full }

class _NavigationPageState extends State<NavigationPage>
    with SingleTickerProviderStateMixin {
  static const _locationUpdateMeters = 5.0;
  static const _routeRefreshMeters = 150.0;
  static const _offRouteMeters = 60.0;
  static const _offRouteConfirmations = 2;
  static const _arrivalMeters = 15.0;
  static const _followZoom = 16.0;
  static const _handleHeight = 48.0;
  static const _sheetDuration = Duration(milliseconds: 240);

  late final LocationService _location =
      widget.locationService ?? const GeolocatorLocationService();
  late final OsrmClient _osrm = widget.osrmClient ?? OsrmClient();
  late final HeadingService _headingService =
      widget.headingService ?? CompassHeadingService();
  final _mapController = MapController();
  late final Ticker _rotationTicker = createTicker(_onRotationTick);

  StreamSubscription<LocationFix>? _positionSub;
  StreamSubscription<double>? _headingSub;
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
  bool _voiceBusy = false;
  String? _announcedStep;
  bool _mapReady = false;

  bool _tileWarning = false;
  int _tileErrors = 0;

  // Peta mengikuti arah jalan (heading-up) selama pengguna mengikuti lokasi.
  bool _headingUp = true;
  double? _compassHeading;
  DateTime? _compassAt;
  double? _gpsHeading;
  double? _routeBearing;
  double _displayHeading = 0;
  Duration _lastTick = Duration.zero;
  final _headingNotifier = ValueNotifier<double?>(null);
  final _rotationNotifier = ValueNotifier<double>(0);

  // Panel bawah: peek (kartu manuver), ringkas (sampai switch suara), penuh.
  _SheetAnchor _anchor = _SheetAnchor.compact;
  final _panelScroll = ScrollController();
  final _summaryKey = GlobalKey();
  final _peekKey = GlobalKey();
  final _sheetKey = GlobalKey();
  double _peekHeight = 0;
  double _compactHeight = 0;
  double _fullHeight = 0;
  double _dragHeight = 0;
  bool _draggingSheet = false;
  double _mapViewportHeight = 0;

  @override
  void initState() {
    super.initState();
    _headingSub = _headingService.headings.listen(_onHeading, onError: (_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      await showDialog<void>(
        context: context,
        useRootNavigator: false,
        barrierDismissible: false,
        builder: (_) => const RouteNoticeDialog(),
      );
      if (mounted) await _startLocation();
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _headingSub?.cancel();
    _headingService.dispose();
    _locateTimeout?.cancel();
    _rotationTicker.dispose();
    _panelScroll.dispose();
    _headingNotifier.dispose();
    _rotationNotifier.dispose();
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
            _locationError = 'Lokasi perangkat belum tersedia. Pastikan GPS atau layanan lokasi menyala dan kamu berada di area dengan sinyal.';
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = 'Lokasi perangkat tidak dapat dibaca. Coba lagi di area dengan sinyal yang lebih baik.';
      });
      return;
    }

    // Jangan biarkan "Mencari lokasi…" berputar selamanya.
    _locateTimeout = Timer(const Duration(seconds: 20), () {
      if (!mounted || _origin != null) return;
      setState(() {
        _locating = false;
        _locationError = 'Membaca lokasi terlalu lama. Coba lagi di area dengan sinyal yang lebih baik.';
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

    _gpsHeading = fix.headingDegrees;
    _updateRouteBearing(fix.coordinate);
    _refreshHeadingNotifier();

    if (_followUser) _recenterOnUser();
    _syncTicker();

    _maybeFetchRoute();
    _syncVoice();
  }

  // ---------------------------------------------------------------- arah peta

  void _onHeading(double heading) {
    _compassHeading = heading;
    _compassAt = DateTime.now();
    _refreshHeadingNotifier();
    _syncTicker();
  }

  void _refreshHeadingNotifier() {
    _headingNotifier.value = _effectiveHeading;
  }

  /// Arah yang harus menghadap atas layar.
  ///
  /// Kompas diutamakan karena tetap bekerja saat pengguna berhenti dan
  /// memutar ponsel. GPS dipakai bila kompas tidak ada/basi, lalu arah rute
  /// sebagai cadangan terakhir supaya peta tetap mengikuti jalur.
  double? get _effectiveHeading {
    final compass = _compassHeading;
    final compassAt = _compassAt;
    if (compass != null &&
        compassAt != null &&
        DateTime.now().difference(compassAt) < const Duration(seconds: 5)) {
      return compass;
    }

    if (_gpsHeading != null) return _gpsHeading;
    return _routeBearing;
  }

  void _updateRouteBearing(Coordinate origin) {
    final geometry = _route?.geometry;
    _routeBearing = geometry == null || geometry.length < 2
        ? null
        : routeBearingAhead(origin, geometry);
  }

  /// Jarak vertikal titik pengguna dari tengah peta (negatif = di atas).
  ///
  /// Panel bawah menutupi bagian bawah peta, jadi pengguna diletakkan di
  /// sekitar 62% area peta yang terlihat. Patokannya tinggi anchor terkecil
  /// supaya peta tidak melompat saat panel dinaikkan.
  double get _anchorOffsetY {
    final height = _mapViewportHeight;
    if (height <= 0) return -80;

    final collapsed = _peekHeight > 0 ? _peekHeight : height * 0.32;
    final visible = math.max(140.0, height - collapsed);
    return visible * 0.62 - height / 2;
  }

  double get _behindPixels => math.max(0.0, -_anchorOffsetY);

  void _recenterOnUser() {
    final origin = _origin;
    if (origin == null || !_mapReady) return;

    final heading = _effectiveHeading;
    if (_headingUp && heading != null) {
      final center = destinationPoint(
        origin,
        heading + 180,
        _behindPixels * metersPerPixel(origin.latitude, _followZoom),
      );
      _mapController.move(
        LatLng(center.latitude, center.longitude),
        _followZoom,
      );
      _applyRotation();
    } else {
      _mapController.move(
        LatLng(origin.latitude, origin.longitude),
        _followZoom,
      );
    }
  }

  void _applyRotation() {
    if (!_mapReady) return;

    // flutter_map memakai rotasi searah jarum jam; agar arah jalan menghadap
    // atas, peta diputar sebesar negatif arah tersebut.
    final rotation = -_displayHeading;
    _rotationNotifier.value = rotation;
    _mapController.rotateAroundPoint(
      rotation,
      offset: Offset(0, _anchorOffsetY),
    );
  }

  void _syncTicker() {
    final needed =
        _mapReady && _followUser && _headingUp && _effectiveHeading != null;
    if (needed && !_rotationTicker.isActive) {
      _lastTick = Duration.zero;
      _rotationTicker.start();
    }
  }

  void _stopTicker() {
    if (_rotationTicker.isActive) _rotationTicker.stop();
    _lastTick = Duration.zero;
  }

  void _onRotationTick(Duration elapsed) {
    final deltaSeconds = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (deltaSeconds <= 0) return;

    final heading = _effectiveHeading;
    if (heading == null || !_followUser || !_headingUp || !_mapReady) {
      _stopTicker();
      return;
    }

    final difference = (heading - _displayHeading + 540) % 360 - 180;
    if (difference.abs() < 0.15) {
      _displayHeading = heading;
      _applyRotation();
      _stopTicker();
      return;
    }

    // Low-pass per frame supaya jarum kompas tidak membuat peta bergetar.
    final factor = 1 - math.exp(-deltaSeconds / 0.18);
    _displayHeading = (_displayHeading + difference * factor + 360) % 360;
    _applyRotation();
  }

  void _toggleHeadingMode() {
    final enabling = !_headingUp;
    setState(() {
      _headingUp = enabling;
      if (enabling) _followUser = true;
    });

    if (!_mapReady) return;

    if (enabling) {
      _recenterOnUser();
      _syncTicker();
      return;
    }

    _stopTicker();
    _displayHeading = 0;
    _mapController.rotate(0);
    _rotationNotifier.value = 0;
    _recenterOnUser();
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
    });

    _updateRouteBearing(origin);
    _refreshHeadingNotifier();

    if (isFirstRoute && !_followUser) {
      _fitRoute(route);
    } else if (_followUser) {
      _recenterOnUser();
    }
    _syncTicker();
    _syncVoice();
  }

  void _fitRoute(WalkingRoute route) {
    if (route.geometry.length < 2) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      final height = MediaQuery.sizeOf(context).height;
      final bottom = (_compactHeight > 0 ? _compactHeight : height * 0.44) + 16;
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: [
            for (final point in route.geometry)
              LatLng(point.latitude, point.longitude),
          ],
          // Sisakan ruang untuk panel bawah supaya rute tidak tertutup.
          padding: EdgeInsets.fromLTRB(40, 40, 40, bottom),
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
    _recenterOnUser();
    _syncTicker();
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

  String get _voiceLanguage =>
      AppPreferences.of(context)?.voiceLanguage ?? 'id';

  Future<void> _updateVoice({String? language}) async {
    if (_voiceBusy || language == _voiceLanguage) return;
    final preferences = AppPreferences.of(context);
    final wasEnabled = _voice;
    final enable = language == null ? !wasEnabled : wasEnabled;
    setState(() {
      _voiceBusy = true;
      _voice = false;
    });
    try {
      if (language != null) await preferences?.setVoiceLanguage(language);
      if (wasEnabled) await _tts?.stop();
      if (!enable || !mounted) return;
      final tts = _tts ??= FlutterTts();
      final locale = (language ?? _voiceLanguage) == 'en' ? 'en-US' : 'id-ID';
      if (await tts.isLanguageAvailable(locale) != true) {
        if (mounted) _showMessage(context.strings.voiceUnavailable);
        return;
      }
      await tts.setLanguage(locale);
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
      _showMessage(context.strings.voiceUnavailable);
    } finally {
      if (mounted) setState(() => _voiceBusy = false);
    }
  }

  void _syncVoice() {
    if (!_voice) return;
    final progress = _progress;
    final step = progress?.activeStep;
    if (progress == null || step == null) return;
    final language = _voiceLanguage;
    final instruction = step.instructionFor(language);
    final key = '${progress.activeStepIndex}:$language:$instruction';
    if (_announcedStep == key) return;

    _announcedStep = key;
    unawaited(_tts?.speak(instruction) ?? Future<void>.value());
    SemanticsService.sendAnnouncement(
      View.of(context),
      step.instructionFor(context.strings.localeName),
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
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: context.strings.back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.strings.navigation),
            Text(
              widget.destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Tinggi body dipakai untuk menempatkan titik pengguna di area peta
          // yang tidak tertutup panel.
          _mapViewportHeight = constraints.maxHeight;

          return Stack(
            children: [
              Positioned.fill(child: _buildMap()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildPanel(constraints.maxHeight * _fullPanelRatio),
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
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
            initialCenter: LatLng(destination.latitude, destination.longitude),
            initialZoom: 16,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _mapReady = true;
              _recenterOnUser();
              _syncTicker();
            },
            onPositionChanged: (camera, hasGesture) {
              if (!hasGesture || !_followUser) return;

              _stopTicker();
              setState(() => _followUser = false);
            },
          ),
          children: [
            TileLayer(
              tileBuilder: themedMapTile,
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
                    label: context.strings.destinationLocation(
                      widget.destination.label,
                    ),
                    child: _DestinationPin(category: widget.category),
                  ),
                ),
                if (origin != null)
                  Marker(
                    point: LatLng(origin.latitude, origin.longitude),
                    width: 44,
                    height: 44,
                    child: Semantics(
                      label: context.strings.userLocation,
                      child: _UserDot(heading: _headingNotifier),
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
        Positioned(
          right: AppSpacing.md,
          top: AppSpacing.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (_origin != null && !_followUser) ...[
                _FollowButton(onPressed: _followLocation),
                const SizedBox(height: AppSpacing.sm),
              ],
              _CompassButton(
                headingUp: _headingUp,
                rotation: _rotationNotifier,
                onPressed: _toggleHeadingMode,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(double maxHeight) {
    final theme = Theme.of(context);
    final progress = _progress;
    final route = _route;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    _fullHeight = maxHeight;

    final remainingLabel = progress != null
        ? formatRouteDistance(
            progress.remainingMeters,
            language: context.strings.localeName,
          )
        : route != null
        ? formatRouteDistance(
            route.distanceMeters,
            language: context.strings.localeName,
          )
        : '—';
    final durationLabel = progress != null
        ? formatRouteDuration(
            progress.remainingSeconds,
            language: context.strings.localeName,
          )
        : route != null
        ? formatRouteDuration(
            route.durationSeconds,
            language: context.strings.localeName,
          )
        : '—';

    _scheduleSummaryMeasure();

    return AnimatedContainer(
      key: _sheetKey,
      duration: _draggingSheet ? Duration.zero : _sheetDuration,
      curve: Curves.easeOutCubic,
      height: _sheetHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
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
      child: Column(
        children: [
          _buildHandle(),
          Expanded(
            // Panel ikut memperlihatkan konten selagi digeser; daftar langkah
            // baru bisa di-scroll saat panel di anchor penuh.
            child: SingleChildScrollView(
              controller: _panelScroll,
              physics: _sheetScrollable
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: AppSpacing.xl + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSummary(
                    theme,
                    progress,
                    route,
                    remainingLabel,
                    durationLabel,
                  ),
                  // Tetap menempati ruang walau disembunyikan supaya tinggi
                  // anchor tidak berubah saat daftar langkah muncul/hilang.
                  Visibility(
                    visible: _showSteps,
                    maintainSize: true,
                    maintainState: true,
                    maintainAnimation: true,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.md,
                        AppSpacing.page,
                        0,
                      ),
                      child: _buildSteps(theme, progress, route),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double get _sheetHeight =>
      _draggingSheet ? _dragHeight : _anchorHeight(_anchor);

  bool get _sheetScrollable =>
      !_draggingSheet &&
      (_anchor == _SheetAnchor.full ||
          (_anchor == _SheetAnchor.compact && _compactHeight >= _fullHeight));

  /// Bagian ringkas (statistik, warning, switch suara) tampil setelah panel
  /// naik dari peek. Tetap menempati ruang supaya tinggi anchor stabil.
  bool get _showCompactSections =>
      _draggingSheet || _anchor != _SheetAnchor.peek;

  /// Daftar langkah baru tampil saat panel penuh atau sedang digeser.
  bool get _showSteps => _draggingSheet || _anchor == _SheetAnchor.full;

  double _anchorHeight(_SheetAnchor anchor) {
    final full = _fullHeight > 0
        ? _fullHeight
        : _mapViewportHeight * _fullPanelRatio;
    final peek = _peekHeight > 0 ? _peekHeight : full * 0.34;
    final compact = _compactHeight > 0 ? _compactHeight : full * 0.5;

    return switch (anchor) {
      _SheetAnchor.peek => math.min(peek, full),
      _SheetAnchor.compact => math.min(compact, full),
      _SheetAnchor.full => full,
    };
  }

  void _startSheetDrag(DragStartDetails details) {
    final box = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    setState(() {
      _draggingSheet = true;
      _dragHeight = box != null && box.hasSize
          ? box.size.height
          : _anchorHeight(_anchor);
    });
  }

  void _updateSheetDrag(DragUpdateDetails details) {
    final min = _anchorHeight(_SheetAnchor.peek);
    final max = _anchorHeight(_SheetAnchor.full);
    setState(() {
      _dragHeight = (_dragHeight - details.delta.dy).clamp(min, max).toDouble();
    });

    if (!_showSteps && _panelScroll.hasClients && _panelScroll.offset != 0) {
      _panelScroll.jumpTo(0);
    }
  }

  /// Lepas drag: berhenti di anchor terdekat dari tinggi terakhir.
  void _snapSheet() {
    // Tap biasa juga memicu onVerticalDragCancel; abaikan bila tidak ada
    // drag yang benar-benar dimulai.
    if (!_draggingSheet) return;

    final height = _dragHeight;
    var nearest = _SheetAnchor.compact;
    var best = double.infinity;

    for (final anchor in _SheetAnchor.values) {
      final distance = (_anchorHeight(anchor) - height).abs();
      if (distance < best) {
        best = distance;
        nearest = anchor;
      }
    }

    if (nearest != _SheetAnchor.full && _panelScroll.hasClients) {
      _panelScroll.jumpTo(0);
    }
    setState(() {
      _draggingSheet = false;
      _anchor = nearest;
    });
  }

  /// Ketuk strip: naik satu anchor, dari penuh kembali ke peek.
  void _cycleSheet() {
    final next = switch (_anchor) {
      _SheetAnchor.peek => _SheetAnchor.compact,
      _SheetAnchor.compact => _SheetAnchor.full,
      _SheetAnchor.full => _SheetAnchor.peek,
    };

    if (next != _SheetAnchor.full && _panelScroll.hasClients) {
      _panelScroll.jumpTo(0);
    }
    setState(() {
      _draggingSheet = false;
      _anchor = next;
    });
  }

  Widget _buildSummary(
    ThemeData theme,
    _NavigationProgress? progress,
    WalkingRoute? route,
    String remainingLabel,
    String durationLabel,
  ) {
    return Padding(
      key: _summaryKey,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bagian yang tetap terlihat di anchor peek.
          Column(
            key: _peekKey,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      context.strings.liveNavigation,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (_accuracyMeters != null && _origin != null)
                    Text(
                      context.strings.locationAccuracy(
                        (_accuracyMeters!.round()).toString(),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              if (_locationError != null && _origin == null)
                _buildLocationError(theme)
              else
                _buildManeuverCard(theme, progress),
            ],
          ),

          // Statistik, warning, dan switch suara; disembunyikan (tetap
          // menempati ruang) saat panel berada di anchor peek.
          Visibility(
            visible: _showCompactSections,
            maintainSize: true,
            maintainState: true,
            maintainAnimation: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.route_rounded,
                        label: context.strings.remainingDistance,
                        value: progress != null || route != null
                            ? remainingLabel
                            : '—',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.schedule_rounded,
                        label: context.strings.estimatedTime,
                        value: progress != null || route != null
                            ? durationLabel
                            : '—',
                      ),
                    ),
                  ],
                ),

                if (_locationError != null && _origin != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _WarningCard(
                    message: context.localizeMessage(_locationError!),
                  ),
                ],

                if (_routeStatus == _RouteStatus.error) ...[
                  const SizedBox(height: AppSpacing.md),
                  _WarningCard(
                    message: context.strings.routeFailed,
                    actionLabel: context.strings.recalculateRoute,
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
                    message: context.strings.mapNotLoading(
                      widget.destination.coordinate.label,
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _voice,
                    onChanged: _voiceBusy
                        ? null
                        : (_) => unawaited(_updateVoice()),
                    secondary: Icon(
                      _voice
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      context.strings.voiceGuidance,
                      style: theme.textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      context.strings.voiceGuidanceHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.translate_rounded),
                  title: Text(
                    context.strings.voiceLanguage,
                    style: theme.textTheme.titleSmall,
                  ),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'id',
                        label: Text('ID', semanticsLabel: 'Bahasa Indonesia'),
                      ),
                      ButtonSegment(
                        value: 'en',
                        label: Text('EN', semanticsLabel: 'English'),
                      ),
                    ],
                    selected: {_voiceLanguage},
                    onSelectionChanged:
                        _voiceBusy || AppPreferences.of(context) == null
                        ? null
                        : (selection) => unawaited(
                            _updateVoice(language: selection.single),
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

  Widget _buildSteps(
    ThemeData theme,
    _NavigationProgress? progress,
    WalkingRoute? route,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.strings.directions, style: theme.textTheme.titleMedium),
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
              context.strings.directionsPending,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),

        const SizedBox(height: AppSpacing.lg),
        Text(
          context.strings.navigationAttribution,
          style: theme.textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildHandle() {
    final label = switch (_anchor) {
      _SheetAnchor.peek => context.strings.showNavigationSummary,
      _SheetAnchor.compact => context.strings.showDirections,
      _SheetAnchor.full => context.strings.hideDirections,
    };

    return Semantics(
      button: true,
      label: label,
      hint: context.strings.navigationSheetHint,
      child: GestureDetector(
        key: const ValueKey('navigation-sheet-handle'),
        behavior: HitTestBehavior.opaque,
        onTap: _cycleSheet,
        onVerticalDragStart: _startSheetDrag,
        onVerticalDragUpdate: _updateSheetDrag,
        onVerticalDragCancel: _snapSheet,
        onVerticalDragEnd: (_) => _snapSheet(),
        child: SizedBox(
          height: _handleHeight,
          child: Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ukur tinggi anchor peek dan ringkas supaya panel berhenti tepat di
  /// kontennya, berapa pun tinggi kartu error/warning saat itu.
  void _scheduleSummaryMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final summaryBox =
          _summaryKey.currentContext?.findRenderObject() as RenderBox?;
      final peekBox = _peekKey.currentContext?.findRenderObject() as RenderBox?;
      if (summaryBox == null || !summaryBox.hasSize) return;
      if (peekBox == null || !peekBox.hasSize) return;

      final inset = MediaQuery.paddingOf(context).bottom;
      final compact = math.min(
        summaryBox.size.height + _handleHeight + AppSpacing.lg + inset,
        _fullHeight > 0 ? _fullHeight : double.infinity,
      );
      final peek = math.min(
        peekBox.size.height + _handleHeight + AppSpacing.sm + inset,
        compact,
      );

      if ((compact - _compactHeight).abs() < 1 &&
          (peek - _peekHeight).abs() < 1) {
        return;
      }

      setState(() {
        _compactHeight = compact;
        _peekHeight = peek;
      });
      if (_followUser) _recenterOnUser();
    });
  }

  Widget _buildLocationError(ThemeData theme) {
    final warning = _warningColors(theme);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: warning.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: warning.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LivingBlob(
                state: LivingBlobState.locationUnavailable,
                size: 42,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.localizeMessage(_locationError!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: warning.foreground,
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
                  foregroundColor: warning.foreground,
                  backgroundColor: warning.background,
                  side: BorderSide(color: warning.border),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: Text(context.strings.retryLocation),
              ),
              TextButton.icon(
                onPressed: () => unawaited(_location.openAppSettings()),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: warning.foreground,
                ),
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: Text(context.strings.openSettings),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManeuverCard(ThemeData theme, _NavigationProgress? progress) {
    final step = progress?.activeStep;
    final origin = _origin;
    final accuracy = _accuracyMeters;
    final arrived =
        step?.maneuver == 'arrive' &&
        progress!.activeStepIndex == (_route?.steps.length ?? 0) - 1 &&
        _routeStatus == _RouteStatus.ready &&
        _locationError == null &&
        origin != null &&
        accuracy != null &&
        accuracy > 0 &&
        accuracy <= _arrivalMeters &&
        haversineMeters(origin, widget.destination.coordinate) <=
            _arrivalMeters;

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
            child: arrived
                ? const LivingBlob(state: LivingBlobState.arrival, size: 44)
                : const Icon(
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
                            ? context.strings.now
                            : context.strings.distanceAway(
                                (formatRouteDistance(
                                  progress.distanceToNextManeuver,
                                  language: context.strings.localeName,
                                )).toString(),
                              ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        step.instructionFor(context.strings.localeName),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      if (_locating || _routeStatus == _RouteStatus.loading)
                        const Padding(
                          padding: EdgeInsets.only(right: AppSpacing.sm),
                          child: SkeletonBlock(width: 16, height: 16),
                        ),
                      Expanded(
                        child: Text(
                          _locating
                              ? context.strings.requestingLocation
                              : _routeStatus == _RouteStatus.loading
                              ? context.strings.calculatingRoute
                              : context.strings.upcomingDirections,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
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
        ? Theme.of(context).colorScheme.error
        : AppColors.warning600;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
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
                ? context.strings.liveLocation
                : failed
                ? context.strings.locationInactive
                : locating
                ? context.strings.lookingForLocation
                : context.strings.locationNotActiveYet,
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
      label: context.strings.followMyLocation,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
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
                Icon(
                  Icons.my_location_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  context.strings.followLocation,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompassButton extends StatelessWidget {
  const _CompassButton({
    required this.headingUp,
    required this.rotation,
    required this.onPressed,
  });

  final bool headingUp;
  final ValueListenable<double> rotation;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = headingUp
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      label: headingUp
          ? context.strings.headingModeActive
          : context.strings.northModeActive,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 2,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: ValueListenableBuilder<double>(
                valueListenable: rotation,
                builder: (context, degrees, _) => Transform.rotate(
                  angle: degrees * math.pi / 180,
                  child: Icon(Icons.explore_rounded, size: 22, color: color),
                ),
              ),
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
    final accent =
        category?.strongColor ?? Theme.of(context).colorScheme.primary;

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

/// Titik pengguna: bulatan biru dengan panah arah hadap.
///
/// Panah hanya perlu diputar sebesar arah hadap karena flutter_map sudah
/// memutar seluruh layer penanda mengikuti rotasi peta. Hasilnya, saat peta
/// mode arah jalan, panah selalu menghadap atas layar.
class _UserDot extends StatelessWidget {
  const _UserDot({required this.heading});

  /// Arah hadap pengguna dalam derajat (0 = utara).
  final ValueListenable<double?> heading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _routeBlue.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: ValueListenableBuilder<double?>(
            valueListenable: heading,
            builder: (context, headingDegrees, _) => Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: _routeBlue,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x332563EB),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: headingDegrees == null
                  ? null
                  : Transform.rotate(
                      angle: headingDegrees * math.pi / 180,
                      child: const Icon(
                        Icons.navigation_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
                    ),
            ),
          ),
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
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    final warning = _warningColors(theme);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: warning.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: warning.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: warning.foreground,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: warning.foreground,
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
                foregroundColor: warning.foreground,
                backgroundColor: warning.background,
                side: BorderSide(color: warning.border),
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
                  : Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              border: active || done
                  ? null
                  : Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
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
                      color: active
                          ? AppColors.white
                          : Theme.of(context).colorScheme.onSurfaceVariant,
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
                  step.instructionFor(context.strings.localeName),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: done
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (active && distanceToNext != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      distanceToNext! < 15
                          ? context.strings.actNow
                          : context.strings.distanceAway(
                              (formatRouteDistance(
                                distanceToNext!,
                                language: context.strings.localeName,
                              )).toString(),
                            ),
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
