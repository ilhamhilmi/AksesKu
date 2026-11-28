import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data/place_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../widgets/photo_source_sheet.dart';
import '../../widgets/skeleton.dart';
import '../auth/auth_validators.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.repository,
    required this.profile,
  });
  final PlaceRepository repository;
  final AuthUser profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.profile.name;
  late String _username = widget.profile.username;
  Uint8List? _avatar;
  bool _busy = false;
  bool _saving = false;

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick() async {
    final source = await choosePhotoSource(context);
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      // Normalisasi orientasi dan format sebelum editor (termasuk foto kamera).
      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      late final Uint8List bytes;
      try {
        final frame = await codec.getNextFrame();
        try {
          bytes = (await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
      if (!mounted) return;
      final result = await Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(builder: (_) => _CropAvatar(bytes)),
      );
      if (mounted && result != null) setState(() => _avatar = result);
    } catch (_) {
      if (mounted) {
        _message(
          'Foto tidak dapat dibuka. Periksa izin kamera atau pilih gambar lain.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _saving = _busy = true);
    try {
      await widget.repository.updateMyProfile(
        name: _name.trim(),
        username: _username.trim(),
        avatar: _avatar,
      );
      if (mounted) Navigator.pop(context, true);
    } on PlaceDataException catch (error) {
      if (mounted) _message(error.message);
    } on AuthRequiredException {
      if (mounted) _message('Sesi berakhir. Silakan masuk kembali.');
    } finally {
      if (mounted) setState(() => _saving = _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.profile.avatarUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 52,
                  foregroundImage: _avatar != null
                      ? MemoryImage(_avatar!)
                      : url != null && url.isNotEmpty
                      ? NetworkImage(url)
                      : null,
                  child: Text(
                    widget.profile.name.characters.firstOrNull ?? '?',
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Ubah foto profil'),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                initialValue: _name,
                enabled: !_busy,
                maxLength: 80,
                validator: validateName,
                onChanged: (v) => _name = v,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
              ),
              TextFormField(
                initialValue: _username,
                enabled: !_busy,
                maxLength: 30,
                validator: validateUsername,
                autocorrect: false,
                onChanged: (v) => _username = v,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixText: '@',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _saving
                    ? const SkeletonBlock(
                        width: 65,
                        height: 16,
                        label: 'Menyimpan profil',
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropAvatar extends StatefulWidget {
  const _CropAvatar(this.bytes);
  final Uint8List bytes;
  @override
  State<_CropAvatar> createState() => _CropAvatarState();
}

class _CropAvatarState extends State<_CropAvatar> {
  final _controller = CropController();
  bool _ready = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sesuaikan foto')),
    body: SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Geser dan cubit untuk menyesuaikan foto di dalam lingkaran.',
            ),
          ),
          Expanded(
            child: Crop(
              image: widget.bytes,
              controller: _controller,
              withCircleUi: true,
              interactive: true,
              fixCropRect: true,
              progressIndicator: const SkeletonBlock(
                width: 160,
                height: 160,
                label: 'Menyiapkan foto',
              ),
              onStatusChanged: (status) {
                final ready = status == CropStatus.ready;
                if (mounted && _ready != ready) setState(() => _ready = ready);
              },
              onCropped: (result) {
                if (!mounted) return;
                if (result is CropSuccess) {
                  Navigator.pop(context, result.croppedImage);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Gagal memotong foto. Coba lagi.'),
                    ),
                  );
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: FilledButton(
              onPressed: _ready ? _controller.cropCircle : null,
              child: const Text('Gunakan foto'),
            ),
          ),
        ],
      ),
    ),
  );
}
