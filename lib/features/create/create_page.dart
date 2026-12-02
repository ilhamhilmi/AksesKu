import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/data/place_repository.dart';
import '../../core/location/location_service.dart';
import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/living_blob.dart';
import '../../widgets/skeleton.dart';
import 'create_post_page.dart';
import '../../l10n/l10n.dart';

/// Halaman Buat Postingan (tab "+").
///
/// Kamera belakang langsung aktif saat tab dibuka. Izin kamera hanya diminta
/// kalau belum diberikan. Setelah foto diambil/dipilih, form detail postingan
/// dibuka; batal = foto dibuang dan kamera kembali aktif.
class CreatePage extends StatefulWidget {
  const CreatePage({
    super.key,
    this.active = true,
    this.repository,
    this.locationService,
    this.onPosted,
  });

  /// Tab sedang terlihat. Kamera dimatikan saat tab ditinggalkan.
  final bool active;

  final PlaceRepository? repository;
  final LocationService? locationService;

  /// Dipanggil setelah postingan berhasil dibuat.
  final VoidCallback? onPosted;

  @override
  State<CreatePage> createState() => _CreatePageState();
}

enum _CameraStatus {
  loading,
  ready,
  denied,
  permanentlyDenied,
  unavailable,
  error,
}

class _CreatePageState extends State<CreatePage> with WidgetsBindingObserver {
  final _picker = ImagePicker();
  final List<CameraDescription> _cameras = [];

  CameraController? _controller;
  int _cameraIndex = 0;
  _CameraStatus _status = _CameraStatus.loading;
  XFile? _picked;
  bool _starting = false;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) _startCamera();
  }

  @override
  void didUpdateWidget(CreatePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;

    if (!widget.active) {
      _controller?.dispose();
      _controller = null;
      _status = _CameraStatus.loading;
    } else if (_picked == null) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.active) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _controller?.dispose();
      _controller = null;
      if (mounted) setState(() => _status = _CameraStatus.loading);
    } else if (state == AppLifecycleState.resumed &&
        !_picking &&
        _picked == null &&
        _status == _CameraStatus.loading) {
      _startCamera(resetToBack: false);
    }
  }

  Future<void> _startCamera({bool resetToBack = true}) async {
    if (_starting || !widget.active || !mounted) return;
    _starting = true;

    try {
      // request() tidak memunculkan dialog lagi kalau izin sudah diberikan.
      final permission = await Permission.camera.request();
      if (!mounted || !widget.active) return;

      if (!permission.isGranted) {
        setState(() {
          _status = permission.isPermanentlyDenied
              ? _CameraStatus.permanentlyDenied
              : _CameraStatus.denied;
        });
        return;
      }

      if (_cameras.isEmpty) {
        _cameras.addAll(await availableCameras());
      }
      if (!mounted || !widget.active) return;

      if (_cameras.isEmpty) {
        setState(() => _status = _CameraStatus.unavailable);
        return;
      }

      if (resetToBack) {
        final back = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
        );
        _cameraIndex = back >= 0 ? back : 0;
      }

      final controller = CameraController(
        _cameras[_cameraIndex],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted || !widget.active) {
        await controller.dispose();
        return;
      }

      final previous = _controller;
      _controller = controller;
      await previous?.dispose();
      setState(() => _status = _CameraStatus.ready);
    } on CameraException {
      if (mounted) setState(() => _status = _CameraStatus.error);
    } catch (_) {
      // Termasuk plugin tidak tersedia (mis. di desktop/test).
      if (mounted) setState(() => _status = _CameraStatus.error);
    } finally {
      _starting = false;
    }
  }

  Future<void> _flipCamera() async {
    final target = _oppositeCameraIndex;
    if (target < 0 || _status != _CameraStatus.ready) return;

    final controller = _controller;
    setState(() {
      _controller = null;
      _status = _CameraStatus.loading;
    });
    await controller?.dispose();

    _cameraIndex = target;
    await _startCamera(resetToBack: false);
  }

  /// Kamera depan jika sekarang belakang, atau sebaliknya.
  ///
  /// Hanya menukar arah lensa supaya tombol putar tidak berpindah ke kamera
  /// belakang lain (mis. ultrawide) di perangkat dengan banyak kamera.
  int get _oppositeCameraIndex {
    if (_cameras.isEmpty) return -1;
    final current = _cameras[_cameraIndex].lensDirection;
    final target = current == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    return _cameras.indexWhere((camera) => camera.lensDirection == target);
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || _status != _CameraStatus.ready) return;

    final XFile photo;
    try {
      photo = await controller.takePicture();
    } catch (_) {
      if (mounted) _showMessage(context.strings.takePhotoFailed);
      return;
    }

    if (!mounted) return;
    setState(() {
      _picked = photo;
      _controller = null;
      _status = _CameraStatus.loading;
    });
    await controller.dispose();
    await _openForm(photo);
  }

  Future<void> _pickFromGallery() async {
    if (_picking) return;
    _picking = true;

    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        imageQuality: 90,
      );
      if (!mounted) return;

      if (photo != null) {
        final controller = _controller;
        setState(() {
          _picked = photo;
          _controller = null;
          _status = _CameraStatus.loading;
        });
        await controller?.dispose();
        await _openForm(photo);
      } else if (_controller == null && _picked == null) {
        await _startCamera(resetToBack: false);
      }
    } catch (_) {
      if (mounted) _showMessage(context.strings.openGalleryFailed);
    } finally {
      _picking = false;
    }
  }

  /// Buka form detail untuk [file]; batal = buang foto, kembali ke kamera.
  Future<void> _openForm(XFile file) async {
    final repository = widget.repository;
    if (repository == null) {
      _showMessage(context.strings.databaseNotConfigured);
      setState(() => _picked = null);
      await _startCamera(resetToBack: false);
      return;
    }

    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreatePostPage(
          repository: repository,
          initialPhoto: PostPhoto(
            bytes: bytes,
            extension: photoExtensionOf(file.path),
          ),
          locationService: widget.locationService,
        ),
      ),
    );
    if (!mounted) return;

    setState(() => _picked = null);
    if (posted == true) {
      widget.onPosted?.call();
    } else {
      await _startCamera(resetToBack: false);
    }
  }

  void _clearPickedPhoto() {
    setState(() => _picked = null);
    _startCamera(resetToBack: false);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;
    final canCapture = _status == _CameraStatus.ready && controller != null;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.strings.createPost,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          context.strings.createPostPhotoHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const LivingBlob(
                    state: LivingBlobState.contribution,
                    size: 52,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    // 4:3 dalam orientasi portrait.
                    aspectRatio: 3 / 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: ColoredBox(
                        color: Theme.of(context).colorScheme.onSurface,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_picked != null)
                              _PickedPhoto(path: _picked!.path)
                            else if (canCapture)
                              _CameraPreview(controller: controller)
                            else if (widget.active)
                              _buildStatus()
                            else
                              const SizedBox.expand(),
                            if (_picked != null)
                              Positioned(
                                top: AppSpacing.sm,
                                right: AppSpacing.sm,
                                child: IconButton(
                                  onPressed: _clearPickedPhoto,
                                  tooltip: context.strings.removePhoto,
                                  style: IconButton.styleFrom(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.55),
                                    foregroundColor: AppColors.inkInverse,
                                  ),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CircleAction(
                    icon: Icons.photo_library_outlined,
                    tooltip: context.strings.openGallery,
                    onPressed: _pickFromGallery,
                  ),
                  _ShutterButton(
                    onPressed: canCapture && _picked == null
                        ? _takePhoto
                        : null,
                  ),
                  _CircleAction(
                    icon: Icons.cameraswitch_outlined,
                    tooltip: context.strings.switchCamera,
                    onPressed:
                        canCapture &&
                            _picked == null &&
                            _oppositeCameraIndex >= 0
                        ? _flipCamera
                        : null,
                  ),
                ],
              ),
              // Ruang untuk dock supaya tombol tidak tertutup.
              SizedBox(height: 120 + MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatus() {
    final theme = Theme.of(context);

    final (icon, title, message, actionLabel, action) = switch (_status) {
      _CameraStatus.denied => (
        Icons.no_photography_outlined,
        context.strings.cameraAccessRequired,
        context.strings.cameraAccessReason,
        context.strings.allowCamera,
        _startCamera,
      ),
      _CameraStatus.permanentlyDenied => (
        Icons.no_photography_outlined,
        context.strings.cameraPermissionOff,
        context.strings.cameraPermissionSettings,
        context.strings.openSettings,
        openAppSettings,
      ),
      _CameraStatus.unavailable => (
        Icons.videocam_off_outlined,
        context.strings.cameraUnavailable,
        context.strings.noCameraMessage,
        null,
        null,
      ),
      _CameraStatus.error => (
        Icons.error_outline_rounded,
        context.strings.cameraFailed,
        context.strings.cameraRetry,
        context.strings.retry,
        _startCamera,
      ),
      _ => (null, null, null, null, null),
    };

    if (icon == null) {
      return Center(
        child: FractionallySizedBox(
          widthFactor: 0.65,
          heightFactor: 0.65,
          child: SkeletonBlock(
            color: AppColors.primary800,
            radius: AppRadius.card,
            label: context.strings.preparingCamera,
          ),
        ),
      );
    }

    // Bingkai kamera bisa pendek di layar kecil; biarkan status bisa digulir
    // daripada overflow.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppColors.inkInverse),
            const SizedBox(height: AppSpacing.md),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.inkInverse,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkInverse.withValues(alpha: 0.75),
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton(onPressed: action, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pratinjau kamera yang dipotong mengikuti bingkai 3:4 (4:3 portrait).
class _CameraPreview extends StatelessWidget {
  const _CameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize;
    if (size == null) return const SizedBox.expand();

    return Semantics(
      label: context.strings.cameraPreview,
      image: true,
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _PickedPhoto extends StatelessWidget {
  const _PickedPhoto({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      semanticLabel: context.strings.selectedPhoto,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Text(
          context.strings.photoUnavailable,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.inkInverse),
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      iconSize: 26,
      style: IconButton.styleFrom(
        minimumSize: const Size(56, 56),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        disabledForegroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      icon: Icon(icon),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: context.strings.takePhoto,
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.4,
          duration: AppMotion.fast,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.18),
                width: 4,
              ),
            ),
            child: Center(
              child: Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
