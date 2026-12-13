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
    _locate();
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
    if (_locating) return strings.fetchingLocation;
    if (_locationError case final message?) return message;
    return switch (_locationAccess) {
      LocationAccess.granted => strings.postLocationReady,
      LocationAccess.blocked =>
        kIsWeb
            ? strings.postLocationBrowserBlocked
            : strings.locationPermissionPermanent,
      _ => strings.postLocationPermissionNeeded,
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

  Future<void> _submit() async {
    final preview = _point;
    if (_submitting || _locating || preview == null) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    final category = _category;
    if (category == null) {
      setState(() => _showCategoryError = true);
      return;
    }
    if (!formValid) return;

    FocusScope.of(context).unfocus();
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
            Text(label, style: theme.textTheme.bodyMedium),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !mounted) return;
        if (!await _confirmLeave()) return;
        if (!context.mounted) return;
        Navigator.of(context).pop(false);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          title: Text(context.strings.postDetails),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxxl,
            ),
            children: [
              _buildLocationNotice(theme),
              const SizedBox(height: AppSpacing.xl),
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
              const SizedBox(height: AppSpacing.xl),
              if (_point case final point?) ...[
                Text(
                  context.strings.location,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildLocationPreview(theme, point),
                const SizedBox(height: AppSpacing.xxl),
              ],
              FilledButton(
                onPressed: _submitting || _locating || _point == null
                    ? null
                    : _submit,
                child: _submitting
                    ? SkeletonBlock(
                        width: 70,
                        height: 16,
                        label: context.strings.publishingPost,
                      )
                    : Text(context.strings.publishPost),
              ),
            ],
          ),
        ),
      ),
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
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary700,
              ),
              child: Text(action),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationPreview(ThemeData theme, LatLng point) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: 150,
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
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.location_on,
                        size: 36,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: IconButton.filledTonal(
                onPressed: _locating || _submitting ? null : _locate,
                tooltip: context.strings.refreshLocation,
                icon: const Icon(Icons.my_location_rounded),
              ),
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
