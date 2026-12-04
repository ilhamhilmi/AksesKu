# Arsitektur AksesKu

## Stack dan struktur

- Flutter/Dart; versi SDK dan dependensi aktual ada di `pubspec.yaml`.
- Supabase Auth, PostgREST/RPC, Storage, dan Realtime melalui
  `supabase_flutter`. Aplikasi menggunakan kunci publishable/anon, bukan
  `service_role`.
- `flutter_map`, tile peta dan OSRM untuk peta/rute; `geolocator` dan
  `sensors_plus` untuk lokasi dan arah; `flutter_tts` untuk panduan suara.
- `camera`, `image_picker`, dan `crop_your_image` untuk foto.
- Lokalisasi Flutter ARB (`lib/l10n/`), `shared_preferences` untuk bahasa,
  bahasa suara, dan mode gelap.

`lib/main.dart` menginisialisasi Supabase bila konfigurasi tersedia,
preferensi, tema, lokalisasi, dan `AuthGate`. `AuthGate` mengarahkan sesi ke
masuk atau aplikasi. `DockShell` menggunakan `IndexedStack` dan state lokal
untuk lima tab; halaman turunan menggunakan `Navigator`/`MaterialPageRoute`.
Repo ini tidak memakai Riverpod atau go_router untuk alur tersebut.

| Lokasi | Tanggung jawab |
|---|---|
| `lib/features/` | Layar auth, home, search, create, map, detail, navigation, profile, menu, notifications, activity, shell |
| `lib/core/data/place_repository.dart` | Kontrak repository dan implementasi Supabase |
| `lib/core/auth/` | Bootstrap profil |
| `lib/core/location/`, `lib/core/map/` | Lokasi, heading, peta, geometri dan OSRM |
| `lib/core/config/` | Konfigurasi dan preferensi lokal |
| `lib/models/`, `lib/widgets/` | Model dan komponen bersama |
| `lib/design_system/`, `lib/l10n/` | Tema/token dan terjemahan |
| `supabase/migrations/` | Perubahan backend yang tersedia di repo |
| `test/` | Unit dan widget test, termasuk fake repository |

Repository membaca `place_feed`, foto, profil, komentar dan notifikasi;
operasi tertentu memakai RPC. Foto diunggah ke Storage sebelum RPC membuat
postingan. Detail kontrak dan keterbatasan migrasi ada di
[data-model.md](data-model.md). Ini bukan arsitektur Edge Function yang
pernah direncanakan.

## Konfigurasi dan pengembangan

```bash
flutter pub get
cp config/dev.example.json config/dev.json
# Isi SUPABASE_URL dan SUPABASE_ANON_KEY di config/dev.json.
flutter run --dart-define-from-file=config/dev.json
flutter analyze
flutter test
```

Lihat [config/README.md](../config/README.md) untuk troubleshooting. Jangan
commit konfigurasi privat atau memakai `service_role` di klien. Migrasi dalam
repo bukan skema dasar yang lengkap; verifikasi dependensi dan koordinasikan
sebelum diterapkan pada database bersama.

## Batas operasional

Lokasi dan kamera memerlukan izin perangkat; layar menangani kegagalan dan
membuka pengaturan bila relevan. Rute OSRM bukan jaminan aksesibilitas.
Realtime notifikasi bergantung pada konfigurasi server dan koneksi. Tidak ada
jaminan dukungan offline penuh, deep link, atau kompatibilitas semua platform
hanya karena direktori platform Flutter tersedia.
