import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';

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

class _CreatePostPageState extends State<CreatePostPage> {
  static const _maxPhotos = 3;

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
  double? _latitude;
  double? _longitude;
  bool _locating = true;
  bool _submitting = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _photos.add(widget.initialPhoto);
    _locate();
  }

  @override
  void dispose() {
    _name.dispose();
    _story.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });

    try {
      await _location.ensurePermission();
      final fix = await _location.watchPosition().first.timeout(
        const Duration(seconds: 15),
      );
      if (!mounted) return;
      setState(() {
        _latitude = fix.coordinate.latitude;
        _longitude = fix.coordinate.longitude;
        _locating = false;
      });
    } on LocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError =
            'Lokasi belum tersedia. Pastikan GPS menyala lalu coba lagi.';
      });
    }
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= _maxPhotos) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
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
      _showMessage('Gagal mengambil foto.');
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    final category = _category;
    if (category == null) {
      setState(() => _showCategoryError = true);
      return;
    }
    if (!formValid) return;

    final latitude = _latitude;
    final longitude = _longitude;
    if (latitude == null || longitude == null) {
      _showMessage('Lokasi belum terkunci. Coba perbarui lokasi.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.repository.createPost(
        name: _name.text.trim(),
        category: category,
        description: _story.text.trim(),
        facilities: _facilities,
        latitude: latitude,
        longitude: longitude,
        photos: _photos,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthRequiredException {
      if (!mounted) return;
      _showMessage('Sesi berakhir. Silakan masuk lagi.');
    } on PlaceDataException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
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
        title: const Text('Tinggalkan postingan?'),
        content: const Text(
          'Foto dan isian yang sudah kamu masukkan akan hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Lanjut mengisi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  String get _facilitySummary {
    if (_facilities.isEmpty) return 'Belum dipilih';
    return [
      for (final facility in Facility.values)
        if (_facilities.contains(facility)) facility.label,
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
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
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
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted),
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
          title: 'Kategori Tempat',
          onConfirm: () => Navigator.of(context).pop(draft),
          children: [
            for (final category in _categories)
              ListTile(
                leading: Icon(category.icon, color: category.strongColor),
                title: Text(category.label),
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
          title: 'Fasilitas Disabilitas',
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
                title: Text(facility.label),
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
                child: const Text('Pilih'),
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
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title: const Text('Detail Postingan'),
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
              _buildPhotos(),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Foto pertama jadi sampul. Maksimal 3 foto.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama tempat',
                  hintText: 'Contoh: Taman Suropati',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Nama tempat wajib diisi.';
                  if (text.length > 120) return 'Maksimal 120 karakter.';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _story,
                maxLines: 5,
                minLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Cerita, Detail Jalur / Tempat',
                  hintText: 'Bagaimana aksesibilitas tempat ini?',
                  alignLabelWithHint: true,
                ),
                validator: (value) => (value?.trim() ?? '').isEmpty
                    ? 'Cerita wajib diisi.'
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildPickerRow(
                label: 'Kategori Tempat',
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
                              _category!.label,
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
                    'Pilih kategori tempat.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.danger600,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              _buildPickerRow(
                label: 'Fasilitas Disabilitas',
                value: Text(
                  _facilitySummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: _facilities.isEmpty
                        ? AppColors.inkMuted
                        : AppColors.ink,
                  ),
                ),
                onTap: _pickFacilities,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Lokasi', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              _buildLocation(theme),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Posting'),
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
                    semanticLabel: 'Foto ${i + 1}',
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.surfaceMuted,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.inkMuted,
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
                      tooltip: 'Hapus foto',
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
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.add_a_photo_outlined,
                color: AppColors.primary700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLocation(ThemeData theme) {
    if (_locating) {
      return _locationBox(
        const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Mengambil titik lokasi kamu saat ini…')),
          ],
        ),
      );
    }

    if (_locationError != null) {
      return _locationBox(
        Row(
          children: [
            const Icon(
              Icons.location_off_outlined,
              size: 18,
              color: AppColors.danger600,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                _locationError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.danger600,
                ),
              ),
            ),
            TextButton(onPressed: _locate, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final point = LatLng(_latitude!, _longitude!);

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
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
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
                      child: const Icon(
                        Icons.location_on,
                        size: 36,
                        color: AppColors.primary700,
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
                onPressed: _locate,
                tooltip: 'Perbarui lokasi',
                icon: const Icon(Icons.my_location_rounded),
              ),
            ),
            Positioned(
              left: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    'Lokasi kamu',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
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

  Widget _locationBox(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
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
