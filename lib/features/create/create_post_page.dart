import 'dart:math' show max;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../core/map/map_tile_theme.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/photo_source_sheet.dart';
import '../../widgets/skeleton.dart';
import '../../l10n/l10n.dart';

/// Form detail postingan setelah foto diambil atau dipilih dari galeri.
///
/// Selesai menekan "Posting", halaman ditutup dengan hasil `true`.
class CreatePostPage extends StatefulWidget {
  const CreatePostPage({
    super.key,
    required this.repository,
    required this.initialPhoto,
    this.locationService,
  });

  final PlaceRepository repository;
  final PostPhoto initialPhoto;
  final LocationService? locationService;

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage>
    with WidgetsBindingObserver {
  static const _maxPhotos = 3;
  static const _maxAccuracyMeters = 50.0;
  static const _locationChangeMeters = 50.0;

  /// Enum database belum punya SHOPPING, jadi Pusat Perbelanjaan disembunyikan.
  static final _categories = [
    for (final category in PlaceCategory.values)
      if (category != PlaceCategory.pusatPerbelanjaan) category,
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _story = TextEditingController();
  final _facilities = <Facility>{};
  final _photos = <PostPhoto>[];

  late final LocationService _location =
      widget.locationService ?? const GeolocatorLocationService();

  PlaceCategory? _category;
  bool _showCategoryError = false;
  bool _showLocation = false;
  LocationAccess? _locationAccess;
  LatLng? _point;
  bool _locating = false;
  bool _submitting = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _photos.add(widget.initialPhoto);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    _story.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _showLocation &&
        _locationAccess == LocationAccess.blocked &&
        !_submitting) {
      _locate();
    }
  }

  Future<LatLng?> _locate({bool request = false}) async {
    if (_locating) return null;
    setState(() {
      _locating = true;
      _locationError = null;
    });

    LocationAccess? access;
    LatLng? point;
    String? message;
    try {
      access = await _location.checkAccess(request: request);
      if (!mounted) return null;
      // Android can report a permanent denial as denied on a plain check.
      if (!request &&
          _locationAccess == LocationAccess.blocked &&
          access == LocationAccess.requestable) {
        access = LocationAccess.blocked;
      }
      if (access == LocationAccess.granted) {
        final fix = await _location.readCurrentPosition();
        if (!mounted) return null;
        if (fix.accuracyMeters > 0 &&
            fix.accuracyMeters <= _maxAccuracyMeters) {
          point = LatLng(fix.coordinate.latitude, fix.coordinate.longitude);
        } else {
          message = context.strings.postLocationInaccurate;
        }
      }
    } on LocationException catch (error) {
      if (!mounted) return null;
      message = context.localizeMessage(error.message);
    } catch (_) {
      if (!mounted) return null;
      message = context.strings.locationNotReady;
    }
    setState(() {
      _locationAccess = access;
      _point = point;
      _locating = false;
      _locationError = message;
    });
    return point;
  }

  String get _locationStatus {
    final strings = context.strings;
    if (_locationError case final message?) return message;
    return switch (_locationAccess) {
      LocationAccess.blocked =>
        kIsWeb
            ? strings.postLocationBrowserBlocked
            : strings.locationPermissionPermanent,
      LocationAccess.requestable => strings.postLocationPermissionNeeded,
      _ => strings.locationNotReady,
    };
  }

  Future<void> _openLocationSettings() async {
    try {
      await _location.openAppSettings();
    } catch (_) {
      if (mounted) _showMessage(context.strings.locationPermissionPermanent);
    }
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= _maxPhotos) return;

    final source = await choosePhotoSource(context);
    if (source == null || !mounted) return;

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(
        () => _photos.add(
          PostPhoto(bytes: bytes, extension: photoExtensionOf(file.path)),
        ),
      );
    } catch (_) {
      _showMessage(context.strings.takePhotoFailed);
    }
  }

  void _next() {
    if (_showLocation) return;
    final invalidFields = _formKey.currentState!.validateGranularly();
    setState(() => _showCategoryError = _category == null);
    if (invalidFields.isNotEmpty) {
      Scrollable.ensureVisible(
        invalidFields.first.context,
        duration: AppMotion.base,
      );
      return;
    }
    if (_category == null) {
      _showMessage(context.strings.placeCategoryRequired);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _showLocation = true;
      _point = null;
    });
    _locate();
  }

  Future<void> _submit() async {
    final preview = _point;
    final category = _category;
    if (!_showLocation ||
        _submitting ||
        _locating ||
        preview == null ||
        category == null) {
      return;
    }

    final name = _name.text.trim();
    final description = _story.text.trim();
    final facilities = Set<Facility>.of(_facilities);
    final photos = List<PostPhoto>.of(_photos);
    setState(() => _submitting = true);
    try {
      final point = await _locate();
      if (!mounted) return;
      if (point == null) {
        _showMessage(_locationStatus);
        return;
      }
      if (const Distance().as(LengthUnit.Meter, preview, point) >
          _locationChangeMeters) {
        _showMessage(context.strings.postLocationChanged);
        return;
      }
      await widget.repository.createPost(
        name: name,
        category: category,
        description: description,
        facilities: facilities,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: photos,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthRequiredException {
      if (!mounted) return;
      _showMessage(context.strings.sessionExpired);
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _showMessage(context.localizeMessage(error.message));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _goBack() async {
    if (!mounted || _submitting) return;
    if (_showLocation) {
      setState(() => _showLocation = false);
      return;
    }
    if (await _confirmLeave() && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  /// Back membuang foto yang sudah diambil, jadi minta konfirmasi dulu.
  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.strings.leavePostTitle),
        content: Text(context.strings.leavePostBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.strings.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.strings.leaveDraft),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  String get _facilitySummary {
    if (_facilities.isEmpty) return context.strings.noSelection;
    return [
      for (final facility in Facility.values)
        if (_facilities.contains(facility)) context.facilityLabel(facility),
    ].join(', ');
  }

  Widget _buildPickerRow({
    required String label,
    required VoidCallback onTap,
    Widget? value,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: value ?? const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCategory() async {
    var draft = _category;

    final picked = await showModalBottomSheet<PlaceCategory>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => _sheet(
          title: context.strings.placeCategory,
          onConfirm: () => Navigator.of(context).pop(draft),
          children: [
            for (final category in _categories)
              ListTile(
                leading: Icon(category.icon, color: category.strongColor),
                title: Text(context.categoryLabel(category)),
                trailing: draft == category
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => setSheetState(() => draft = category),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _category = picked;
      _showCategoryError = false;
    });
  }

  Future<void> _pickFacilities() async {
    final draft = {..._facilities};

    final picked = await showModalBottomSheet<Set<Facility>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => _sheet(
          title: context.strings.accessibilityFacilities,
          onConfirm: () => Navigator.of(context).pop(draft),
          children: [
            for (final facility in Facility.values)
              CheckboxListTile(
                value: draft.contains(facility),
                onChanged: (checked) => setSheetState(() {
                  if (checked == true) {
                    draft.add(facility);
                  } else {
                    draft.remove(facility);
                  }
                }),
                title: Text(context.facilityLabel(facility)),
                secondary: Icon(facility.icon, color: facility.strongColor),
                controlAffinity: ListTileControlAffinity.trailing,
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _facilities
        ..clear()
        ..addAll(picked);
    });
  }

  /// Isi panel bawah: daftar pilihan + tombol "Pilih" selebar panel.
  Widget _sheet({
    required String title,
    required List<Widget> children,
    required VoidCallback onConfirm,
  }) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            Flexible(child: ListView(shrinkWrap: true, children: children)),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: FilledButton(
                onPressed: onConfirm,
                child: Text(context.strings.choose),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.strings;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLow,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surfaceContainerLow,
          leading: _showLocation ? BackButton(onPressed: _goBack) : null,
          title: Text(_showLocation ? strings.location : strings.postDetails),
        ),
        body: _showLocation
            ? _buildLocationStep(theme)
            : _buildDetailsStep(theme),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStepProgress(theme),
              const SizedBox(height: AppSpacing.sm),
              if (_showLocation)
                FilledButton(
                  onPressed: _submitting || _locating || _point == null
                      ? null
                      : _submit,
                  child: _submitting
                      ? SkeletonBlock(
                          width: 70,
                          height: 16,
                          label: strings.publishingPost,
                        )
                      : Text(strings.publishPost),
                )
              else
                FilledButton(
                  onPressed: _next,
                  child: Text(strings.postContinueToLocation),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepProgress(ThemeData theme) {
    final strings = context.strings;
    final colors = theme.colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.slow;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            _showLocation ? strings.postLocationStep : strings.postDetailsStep,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          spacing: AppSpacing.sm,
          children: [
            for (final color in [
              _showLocation ? AppColors.success600 : colors.primary,
              _showLocation ? colors.primary : colors.onSurfaceVariant,
            ])
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeInOutCubic,
                  height: 4,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsStep(ThemeData theme) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPhotos(),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.strings.coverHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.strings.placeName,
                hintText: context.strings.placeNameExample,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return context.strings.placeNameRequired;
                if (text.length > 120) return context.strings.maxPlaceName;
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _story,
              maxLines: 5,
              minLines: 3,
              decoration: InputDecoration(
                labelText: context.strings.placeStory,
                hintText: context.strings.placeStoryHint,
                alignLabelWithHint: true,
              ),
              validator: (value) => (value?.trim() ?? '').isEmpty
                  ? context.strings.placeStoryRequired
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPickerRow(
              label: context.strings.placeCategory,
              value: _category == null
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _category!.icon,
                          size: 18,
                          color: _category!.strongColor,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            context.categoryLabel(_category!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
              onTap: _pickCategory,
            ),
            if (_showCategoryError)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  context.strings.placeCategoryRequired,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            _buildPickerRow(
              label: context.strings.accessibilityFacilities,
              value: Text(
                _facilitySummary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: _facilities.isEmpty
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
              onTap: _pickFacilities,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationStep(ThemeData theme) {
    if (_locating && _point == null) {
      final strings = context.strings;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LivingBlob(state: LivingBlobState.loading, size: 112),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  strings.fetchingLocation,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.postLocationLoadingHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(child: _buildLocationNotice(theme)),
        ),
        if (_point case final point?)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) => SliverToBoxAdapter(
                child: SizedBox(
                  height: max(
                    220.0,
                    constraints.viewportMainAxisExtent -
                        constraints.precedingScrollExtent -
                        AppSpacing.lg,
                  ),
                  child: _buildLocationPreview(theme, point),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPhotos() {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < _photos.length; i++)
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  child: Image.memory(
                    _photos[i].bytes,
                    fit: BoxFit.cover,
                    semanticLabel: context.strings.photoNumber(
                      (i + 1).toString(),
                    ),
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                if (_photos.length > 1)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton(
                      onPressed: () => setState(() => _photos.removeAt(i)),
                      tooltip: context.strings.removePhoto,
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.ink.withValues(alpha: 0.6),
                        foregroundColor: AppColors.inkInverse,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
              ],
            ),
          ),
        if (_photos.length < _maxPhotos)
          InkWell(
            onTap: _addPhoto,
            borderRadius: BorderRadius.circular(AppRadius.input),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Icon(
                Icons.add_a_photo_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLocationNotice(ThemeData theme) {
    final strings = context.strings;
    final (action, onAction) = switch (_locationAccess) {
      _ when _locating || _submitting => (null, null),
      LocationAccess.requestable => (
        strings.postLocationUse,
        () => _locate(request: true),
      ),
      LocationAccess.blocked when !kIsWeb => (
        strings.openSettings,
        _openLocationSettings,
      ),
      _ when _point == null => (strings.retry, _locate),
      _ => (null, null),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: const LinearGradient(
          colors: [AppColors.secondary50, AppColors.secondary200],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        strings.postLocationNoticeTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      strings.postLocationNoticeBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const LivingBlob(state: LivingBlobState.contribution, size: 64),
            ],
          ),
          if (_point == null) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                _locationStatus,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary700,
                foregroundColor: AppColors.inkInverse,
              ),
              child: Text(action),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationPreview(ThemeData theme, LatLng point) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            key: ValueKey(point),
            options: MapOptions(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
              initialCenter: point,
              initialZoom: 16,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.none,
              ),
            ),
            children: [
              TileLayer(
                tileBuilder: themedMapTile,
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hci_flutter',
                maxNativeZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: point,
                    width: 88,
                    height: 88,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const _LocationRadar(),
                        Transform.translate(
                          // Keep the tip of the pin on the map coordinate.
                          offset: const Offset(0, -15),
                          child: Icon(
                            Icons.location_on,
                            size: 36,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            left: AppSpacing.sm,
            bottom: AppSpacing.sm,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  context.strings.postLocationPreview,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRadar extends StatefulWidget {
  const _LocationRadar();

  @override
  State<_LocationRadar> createState() => _LocationRadarState();
}

class _LocationRadarState extends State<_LocationRadar>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ring(color, 0.35);
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            _ring(color, _pulse.value),
            _ring(color, (_pulse.value + 0.5) % 1),
          ],
        ),
      ),
    );
  }

  Widget _ring(Color color, double progress) {
    return SizedBox.square(
      dimension: 16 + 64 * progress,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.6 * (1 - progress)),
            width: 2,
          ),
        ),
      ),
    );
  }
}

String photoExtensionOf(String path) {
  final extension = path.split('.').last.toLowerCase();
  return switch (extension) {
    'png' => 'png',
    'webp' => 'webp',
    _ => 'jpg',
  };
}
