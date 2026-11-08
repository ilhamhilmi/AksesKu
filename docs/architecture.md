# Arsitektur Rangkul Mobile

> **Status:** target arsitektur MVP. Sebagian belum diimplementasikan.
> **Terakhir diperbarui:** 2 November 2026
> **Dokumen produk:** [`about.md`](./about.md) · **Data:** [`data-model.md`](./data-model.md)

Dokumen ini adalah sumber kebenaran untuk keputusan teknis, struktur folder,
pola state, data layer, peta, dan konvensi kode Rangkul Mobile. Semua kontributor
wajib mengikuti aturan di sini agar tidak terjadi perbedaan pola.

---

## 1. Ringkasan

Rangkul Mobile adalah klien Flutter untuk fitur **Jelajahi**:

1. Membaca timeline postingan orang lain (bukan postingan sendiri).
2. Mencari lewat kata kunci dan kartu kategori.
3. Melihat peta penuh dengan pin dan popup card.
4. Membuka layar notifikasi dari lonceng di Beranda.
5. Membuat postingan dengan foto dan titik GPS.
6. Menavigasi dari lokasi perangkat ke titik tempat.

Aplikasi **tidak** memiliki komunitas, volunteer, dashboard admin, atau profil
pengguna penuh (ditunda). Data dibaca dari backend bersama; semua aturan penting
tetap divalidasi di server.

### Prinsip teknis

| Prinsip | Konsekuensi |
|---|---|
| Aksesibel sejak awal | Semantik, target 48 dp, text scale, kontras, alternatif peta |
| Server sumber kebenaran | Validasi & otorisasi di backend, bukan hanya di Flutter |
| Sederhana dulu | Tanpa state management berlapis-lapis, tanpa codegen berlebihan |
| Feature-first | Satu fitur = satu folder berisi data/domain/presentation |
| Offline-tolerant read | Cache feed terakhir; write tetap butuh jaringan |
| Tidak ada API key peta berbayar | Tile OSM + OSRM untuk pengembangan |
| Hemat dependensi | Setiap package harus punya alasan yang ditulis di sini |

---

## 2. Stack

| Lapisan | Teknologi | Alasan |
|---|---|---|
| Framework | Flutter (stable, Material 3) | Satu basis kode Android/iOS |
| Bahasa | Dart (SDK dari `pubspec.yaml`) | Bawaan Flutter |
| State | `flutter_riverpod` | Provider teruji, mudah dites, tidak perlu `BuildContext` |
| Routing | `go_router` | Deep link, guard auth, nested route |
| Backend | Supabase (Auth + Postgres + Storage) | Sama dengan web; RLS + SDK Flutter resmi |
| HTTP tambahan | `dio` | OSRM & Edge Function dengan timeout/interceptor |
| Peta | `flutter_map` + `latlong2` | Setara Leaflet, tanpa API key |
| Tile | OpenStreetMap | Sumber tile yang sama dengan web |
| Routing | OSRM `routed-foot` | Rute pejalan kaki, tanpa API key |
| Lokasi | `geolocator` | GPS, izin, stream posisi |
| Izin | `permission_handler` | Buka pengaturan saat izin ditolak permanen |
| Foto | `image_picker` + `flutter_image_compress` | Kamera/galeri + kompresi sebelum upload |
| Gambar jaringan | `cached_network_image` | Cache & placeholder |
| Suara navigasi | `flutter_tts` | Panduan suara opsional |
| Layar tetap menyala | `wakelock_plus` (opsional) | Hanya saat layar Navigasi aktif |
| Format | `intl` | Tanggal & angka `id-ID` |
| Penyimpanan lokal | `shared_preferences` | Onboarding, preferensi, cache feed ringan |
| Sesi aman | `flutter_secure_storage` | Token sesi bila tidak memakai penyimpanan bawaan Supabase |
| Test | `flutter_test`, `integration_test`, `mocktail` | Unit, widget, integration |
| Lint | `flutter_lints` + aturan tambahan di `analysis_options.yaml` | Konsistensi |

**Tidak dipakai:**

- Google Maps SDK (butuh API key dan biaya).
- Bloc/GetX (Riverpod sudah cukup; jangan campur dua pola state).
- `freezed`/`build_runner` untuk MVP (model manual lebih cepat dipahami).
- Library routing OSRM berat; cukup `dio` + model sendiri.
- Firebase (belum ada kebutuhan push untuk MVP).

> Versi package mengikuti versi stabil yang kompatibel dengan SDK di
> `pubspec.yaml`. Jalankan `flutter pub add <package>` agar resolusi versi
> ditangani Flutter, lalu commit `pubspec.lock`.

---

## 3. Keputusan Arsitektur

### ADR-01 — Backend memakai Supabase yang sama dengan web

**Keputusan yang diusulkan:** gunakan project Supabase yang sudah ada (Auth,
Postgres, Storage). Statusnya masih menunggu konfirmasi pemilik backend.

**Alasan:** skema `places`, `place_photos`, `place_likes`, dan `profiles` sudah
ada; tidak perlu membangun backend baru dari nol.

**Konsekuensi:** mobile harus mengikuti enum dan constraint yang ada, kecuali
delta di [`data-model.md`](./data-model.md) §11 disetujui.

### ADR-02 — Baca langsung, tulis lewat Edge Function

**Keputusan:**

- **Baca** feed/detail lewat PostgREST (Supabase client) dengan RLS.
- **Tulis** postingan, like, dan hapus lewat Supabase Edge Function atau RPC
  dengan verifikasi JWT.
- **Upload foto** langsung ke Storage dengan JWT pengguna, lalu Edge Function
  menyimpan baris `place_photos`.

**Alasan:** anon key aman dipublikasikan, tetapi moderasi, validasi, dan
penulisan multi-tabel tidak boleh dipercaya ke client.

**Konsekuensi:** butuh Edge Function `create-place`, `delete-place`, dan RPC
`toggle_place_like` (atau Edge Function serupa).

### ADR-03 — Peta memakai `flutter_map` + OSM + OSRM

**Keputusan:** tile OSM, rute OSRM profil `foot`, tanpa Google Maps.

**Alasan:** konsisten dengan web, tanpa API key, cocok untuk rute pejalan kaki.

**Konsekuensi:** tile OSM publik hanya untuk pengembangan. Produksi perlu
provider tile yang sesuai kebijakan atau self-host.

### ADR-04 — Riverpod + go_router

**Keputusan:** Riverpod untuk state, go_router untuk navigasi.

**Alasan:** keduanya ringan, populer, mudah dites, dan mendukung guard auth.

### ADR-05 — Tanpa code generation untuk model

**Keputusan:** tulis `fromJson`/`toJson` manual.

**Alasan:** jumlah model kecil (±6), codegen menambah `build_runner` dan waktu
build. Jika model bertambah banyak, evaluasi ulang.

---

## 4. Struktur Folder

```text
lib/
  main.dart                     # entry point: bootstrap + runApp
  app/
    app.dart                    # MaterialApp.router, theme, locale
    router.dart                 # go_router + guard auth
    bootstrap.dart              # inisialisasi Supabase, binding, error handler
  design_system/                # sudah ada
    app_colors.dart
    app_theme.dart
    app_tokens.dart
    app_typography.dart
  models/                       # model domain bersama (mis. PlaceCategory)
  core/
    config/
      env.dart                  # baca --dart-define
      app_config.dart           # konstanta app (nama, versi, URL tile)
    errors/
      app_failure.dart          # sealed failure
      error_mapper.dart         # exception -> pesan pengguna
    location/
      location_service.dart     # wrapper geolocator
      permission_service.dart   # wrapper permission_handler
    network/
      dio_client.dart           # Dio + timeout + interceptor
    formatting/
      date_format.dart          # intl id-ID
      distance_format.dart      # meter/km
    logging/
      app_logger.dart
  features/
    auth/
      data/                     # AuthRepository (Supabase)
      domain/                   # UserProfile, AuthState
      presentation/             # LoginPage, RegisterPage, auth_providers
    feed/
      data/                     # FeedRepository (place_feed)
      domain/                   # PlaceSummary
      presentation/             # HomePage, PlaceCard, feed_providers
    search/
      data/                     # SearchRepository
      domain/                   # SearchQuery
      presentation/             # SearchPage, CategoryCard, SearchResults
    place_detail/
      data/
      domain/
      presentation/             # PlaceDetailPage, PhotoGallery, FacilityChips
    create_place/
      data/                     # CreatePlaceRepository (Edge Function + storage)
      domain/                   # CreatePlaceDraft, validation
      presentation/             # CreatePlaceFlow + step widgets
    map/
      data/                     # MapRepository (place_pins, semua pin)
      domain/                   # PlacePin
      presentation/             # MapPage, PlacePinLayer, PlacePopupCard
    notifications/
      data/                     # sumber data TBD
      domain/                   # AppNotification (bentuk TBD)
      presentation/             # NotificationPage, bell action
    navigation/
      data/                     # OsrmClient
      domain/                   # RoutePlan, RouteStep
      presentation/             # NavigationPage, RouteMap, StepList
    profile/                    # post-MVP: placeholder dulu
      data/
      domain/
      presentation/             # ProfilePlaceholder (fitur penuh ditunda)
    shell/
      dock_shell.dart           # kerangka + bottom dock
  shared/
    widgets/                    # AppButton, AppTextField, EmptyState, ErrorState,
                                # LoadingSkeleton, AppSnackBar, ConfirmSheet
    extensions/                 # BuildContext, String, DateTime extensions
test/
  unit/
  widget/
  integration/
```

### Aturan struktur

- **Feature-first**, bukan layer-first. Semua yang khusus satu fitur tinggal di
  `features/<fitur>/`.
- `design_system/` hanya token & theme. Tidak boleh impor fitur.
- `models/` untuk model domain yang dipakai **minimal dua fitur**. Model di sini
  boleh membawa metadata presentasi (ikon, warna kategori) dan mengimpor
  `design_system`, tetapi tidak boleh mengimpor `data/`, Supabase, atau Dio.
- `shared/` hanya untuk widget/model yang dipakai **minimal dua fitur** dan
  bukan model domain inti.
- `core/` untuk layanan lintas fitur tanpa UI.
- Jangan membuat folder kosong atau `index.dart` barrel.
- Satu file = satu widget/kelas utama. Pecah file jika > 300 baris.
- Struktur saat ini masih bertahap: `features/search/search_page.dart` dan
  `models/place_category.dart` sudah ada, tetapi belum memakai subfolder
  `presentation/`. Pindahkan saat menambahkan data layer agar pola tetap
  konsisten.

---

## 5. Aturan Dependensi

Arah dependensi:

```text
presentation  →  domain  ←  data
      ↓            ↑
   shared/      core/
```

Aturan konkret:

1. `presentation` boleh impor `domain`, `shared`, `design_system`, `core`.
2. `presentation` **tidak** boleh impor `data` secara langsung. Gunakan provider
   yang menyediakan repository dari `domain`.
3. `domain` tidak boleh impor Supabase, Dio, atau `data`. Untuk aturan bisnis
   murni, jangan impor Flutter. Pengecualian: model di `lib/models/` yang perlu
   metadata presentasi (ikon/warna kategori) boleh impor Flutter dan
   `design_system`.
4. `data` mengimplementasikan interface repository dari `domain`.
5. `shared` tidak boleh impor fitur mana pun.
6. `design_system` tidak boleh impor fitur, `data`, atau `core`.
7. Antar-fitur tidak boleh saling impor `data/`. Jika butuh data bersama,
   pindahkan model ke `shared/` atau lewat route.
8. Jangan memanggil Supabase/Dio langsung dari widget. Selalu lewat repository.

---

## 6. Routing & Deep Link

| Route | Layar | Akses |
|---|---|---|
| `/` | Splash / bootstrap | Publik |
| `/onboarding` | Onboarding + izin | Publik |
| `/beranda` | Timeline postingan orang lain | Publik |
| `/cari` | Search bar + kartu kategori → hasil | Publik |
| `/tempat/:id` | Detail tempat | Publik |
| `/tempat/:id/foto` | Galeri foto | Publik |
| `/tempat/:id/navigasi` | Navigasi | Publik (butuh izin lokasi) |
| `/tambah` | Buat postingan | Login |
| `/peta` | Peta penuh + pin + popup card | Publik |
| `/notifikasi` | Notifikasi in-app | Login (auth gate untuk tamu) |
| `/masuk` | Masuk | Guest |
| `/daftar` | Daftar | Guest |
| `/profil` | Placeholder profil | Publik — placeholder, **post-MVP** |
| `/profil/postingan` | Postingan saya | Login — **post-MVP** |
| `/pengaturan` | Pengaturan & izin | Login — **post-MVP** |

Aturan:

- Route yang butuh login memakai `redirect` go_router. Jika tamu membuka,
  arahkan ke `/masuk?next=<path>` lalu kembali setelah berhasil.
- Deep link yang didukung: `rangkul://tempat/<id>` dan
  `https://rangkul.example/tempat/<id>` (app link/universal link).
- Jangan menyimpan state form di route. Gunakan `CreatePlaceDraft` di provider.
- Nama route memakai konstanta, bukan string literal berulang.
- Popup pin peta **bukan route baru**; ia state overlay di `/peta`. Jangan
  membuat route `/peta/:id` hanya untuk popup.

---

## 7. State Management

### 7.1 Pola

- Gunakan `Provider`/`FutureProvider`/`StreamProvider` untuk data.
- Gunakan `Notifier`/`AsyncNotifier` untuk state yang bisa berubah.
- UI membaca `AsyncValue` dan menangani `loading`, `data`, `error`.
- Jangan memakai `setState` untuk state lintas layar.
- Jangan membuat satu god-provider global. Provider per fitur.

### 7.2 Contoh

```dart
final feedProvider = AsyncNotifierProvider<FeedNotifier, List<PlaceSummary>>(
  FeedNotifier.new,
);

class FeedNotifier extends AsyncNotifier<List<PlaceSummary>> {
  @override
  Future<List<PlaceSummary>> build() {
    return ref.read(feedRepositoryProvider).fetchFirstPage();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(feedRepositoryProvider).fetchFirstPage(),
    );
  }
}
```

### 7.3 Aturan

- `AsyncValue` wajib ditangani lengkap: loading, error, empty, data.
- Jangan menampilkan spinner global; pakai skeleton per bagian.
- Aksi yang mengubah data harus menginvalidasi provider terkait.
- Simpan filter di `Notifier` + `shared_preferences` agar bertahan saat app
  dibuka ulang.
- Jangan menyimpan objek besar (gambar) di state; simpan URL.

---

## 8. Data Layer

### 8.1 Alur baca

```text
Widget
  └─ provider
       └─ Repository (domain interface)
            └─ Supabase client (PostgREST + RLS)
                 └─ view/table
```

- Query Beranda memakai view `place_feed` (lihat `data-model.md`) agar tidak N+1.
- Jika pengguna login, tambahkan filter `created_by=neq.<uid>` supaya postingan
  sendiri tidak muncul di Beranda.
- Pagination memakai cursor `(created_at, id)`, bukan offset besar.
- Search memakai query server dengan debounce; jangan memuat semua data ke client.
- Peta memakai view `place_pins` yang ringan, bukan `place_feed`.
- Popup peta memakai `excerpt` dari `place_pins` dan komponen `PlaceCard` yang
  sama dengan Beranda; detail lengkap diambil saat pengguna membuka Detail.
- Notifikasi belum punya sumber data yang disepakati. Jangan query tabel
  karangan; tampilkan empty state sampai skema ditentukan.
- Detail di-cache in-memory selama sesi.
- Feed terakhir di-cache di `shared_preferences` sebagai JSON kecil (maks. 20
  item) untuk tampilan awal saat offline.

### 8.2 Alur tulis

```text
Form
  └─ CreatePlaceRepository
       ├─ kompres & upload foto ke Storage (JWT pengguna)
       └─ POST Edge Function create-place
            ├─ verifikasi JWT
            ├─ validasi payload
            ├─ moderasi (opsional)
            ├─ insert places + place_photos (transaksi)
            └─ kembalikan PlaceDetail
```

- Jika Edge Function gagal setelah foto terunggah, client mencoba menghapus foto
  (best-effort) dan menampilkan error yang bisa dicoba ulang.
- Jangan mengirim base64 gambar ke JSON. Upload file terpisah.
- Jangan pernah menaruh service role key di aplikasi.

### 8.3 Mapping & error

- `data` memetakan JSON ke model `domain`.
- `data` menangkap exception Supabase/Dio dan mengubahnya menjadi `AppFailure`.
- `AppFailure` bersifat sealed:

```dart
sealed class AppFailure {
  const AppFailure(this.message);
  final String message;
}

final class NetworkFailure extends AppFailure { ... }
final class AuthFailure extends AppFailure { ... }
final class ValidationFailure extends AppFailure { ... }
final class NotFoundFailure extends AppFailure { ... }
final class UnknownFailure extends AppFailure { ... }
```

- Pesan error harus ramah pengguna dan tidak membocorkan detail internal.
- Log detail teknis ke console/logger, bukan ke UI.

---

## 9. Auth & Sesi

1. Inisialisasi `Supabase.initialize(url, publishableKey)` di `bootstrap.dart`.
2. Login/daftar memakai `supabase.auth.signInWithPassword` /
   `signUp`. Konfirmasi email mengikuti pengaturan project.
3. Sesi dipulihkan otomatis oleh SDK. Simpan sesi di penyimpanan aman bila
   memakai konfigurasi kustom.
4. `authStateChanges` menjadi sumber state login.
5. Profil aplikasi dibaca dari tabel `profiles` berdasarkan `auth.uid()`.
6. Logout memanggil `supabase.auth.signOut()` dan membersihkan provider.
7. Guard route memeriksa sesi; jangan hanya menyembunyikan tombol.

**Aturan:**

- Jangan menyimpan password.
- Jangan membaca `profiles.role` untuk otorisasi di client.
- Jangan memakai `service_role` di Flutter.
- Jika sesi kedaluwarsa saat aksi tulis, arahkan ke login lalu ulangi aksi bila
  memungkinkan.

---

## 10. Lokasi & Izin

### 10.1 Alur izin

```text
Onboarding → tap "Aktifkan lokasi" → jelaskan alasan → minta izin
  ├─ granted → simpan preferensi → lanjut
  ├─ denied → tetap bisa jelajah; minta lagi saat buka navigasi/tambah
  └─ deniedForever → tampilkan tombol "Buka pengaturan"
```

### 10.2 Aturan

- Jangan meminta izin tanpa penjelasan di layar.
- Gunakan akurasi `high` untuk navigasi, `medium` untuk jarak feed.
- Timeout 10 detik; jika gagal, tampilkan pesan + coba lagi.
- Jangan memakai lokasi terakhir yang sangat lama tanpa memberi tahu pengguna.
- Untuk feed, jarak bersifat opsional; jika izin tidak ada, sembunyikan jarak.
- Jangan mengirim lokasi pengguna ke server kecuali untuk titik postingan yang
  memang dipilih pengguna.

---

## 11. Peta & Navigasi

### 11.1 Tile & peta

- `flutter_map` dengan tile
  `https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png` dan subdomain `a`, `b`,
  `c`.
- Atribusi OSM wajib terlihat di peta.
- User-Agent aplikasi disetel (kebijakan OSM).
- Marker tempat: pin teal; marker pengguna: titik biru.
- Batasi jumlah marker yang dirender; cluster bila > 100 marker.
- Jika ≥ 3 tile gagal dimuat, tampilkan peringatan + tautan OSM.
- Layar Peta langsung menampilkan peta penuh; jangan memulai dengan daftar.
- MVP memuat **semua** pin `PUBLISHED` dari `place_pins`; jangan memfilter
  per viewport dulu. Optimasi bounding box menyusul jika jumlah pin besar.
- Kamera awal berpusat di lokasi pengguna dan menampilkan radius/area di
  sekitarnya. Jika izin tidak ada, pusat Indonesia (configurable).
- Pin berasal dari `place_pins`. Ketuk pin → set state `selectedPlaceId` dan
  tampilkan popup card overlay di atas dock.
- Popup memakai komponen kartu yang sama dengan Beranda (`PlaceCard`), bukan
  varian terpisah.
- Popup **bukan route** dan tidak boleh menutupi dock/tombol "Lokasi saya".
- Ketuk area peta kosong → `selectedPlaceId = null`.
- Sediakan tombol "Daftar tempat" (aksesibilitas) berisi pin di viewport.

### 11.2 Rute

- Endpoint default:
  `https://routing.openstreetmap.de/routed-foot/route/v1/foot/{lon},{lat};{lon},{lat}?overview=full&geometries=geojson&steps=true`
- Jangan memakai `new URL("/route/...")` yang membuang sub-path.
- Timeout 8 detik.
- Cache in-memory 5 menit per pasangan koordinat (presisi 5 desimal).
- Rute dihitung ulang bila pengguna bergerak > 150 m atau menyimpang > 60 m
  selama dua sampel berturut-turut.
- Gambar polyline apa adanya; jangan memotong mengikuti GPS.
- Tampilkan jarak, waktu, dan daftar langkah dalam teks.
- Panduan suara opsional membacakan langkah aktif saat berubah.
- Jika rute gagal: pesan + tombol "Hitung ulang rute"; jangan menggambar garis
  karangan.

### 11.3 Alternatif aksesibilitas

- Setiap peta punya ringkasan teks: alamat/koordinat, jarak, dan petunjuk arah.
- Marker punya label semantik dan bisa difokuskan.
- Jangan memakai `role="application"` (atau padanan Flutter) tanpa alasan.
- Legenda memakai bentuk + teks, bukan hanya warna.

---

## 12. Media & Storage

- Format: JPEG, PNG, WebP. **Tidak menerima SVG.**
- Maksimal 5 MB per file, maksimal 7 foto per postingan.
- Kompres di client: sisi terpanjang maksimal 2048 px, kualitas 80–85.
- Path upload: `{userId}/{uuid}.{ext}`.
- Alt text wajib untuk foto konten; jika pengguna tidak mengisi, gunakan
  deskripsi otomatis yang netral (mis. "Foto tempat oleh {nama}").
- Hapus file yatim secara berkala di backend.
- Jangan menyimpan gambar di database.

Bucket: `place-photos` (public read, authenticated write milik sendiri).

---

## 13. Offline & Cache

| Data | Perlakuan |
|---|---|
| Feed terakhir | Cache JSON 20 item di `shared_preferences` |
| Gambar | Cache `cached_network_image` |
| Detail | Cache in-memory sesi |
| Rute | Cache in-memory 5 menit |
| Create/like/delete | Butuh jaringan; tampilkan error dan coba lagi |
| Peta | Tile cache bawaan `flutter_map`; tanpa unduhan offline |

Saat offline:

- Tampilkan banner "Kamu sedang offline" di atas feed.
- Tampilkan data cache bila ada, dengan label "Data terakhir".
- Jangan menampilkan error generik jika cache masih bisa ditampilkan.

---

## 14. Error Handling & Logging

- Semua error yang diharapkan → `AppFailure` dengan pesan Indonesia.
- Error tak terduga → `UnknownFailure` + log teknis.
- Gunakan `FlutterError.onError` dan `PlatformDispatcher.instance.onError` di
  `bootstrap.dart`.
- Di MVP, log ke console. Integrasi crash reporting (Sentry/Crashlytics) ditunda.
- Jangan menampilkan stack trace ke pengguna.

---

## 15. Keamanan & Privasi

- Anon key Supabase boleh ada di client; **service role key tidak boleh**.
- RLS wajib aktif untuk semua tabel yang dibaca client.
- Validasi input di client untuk UX; validasi server sebagai sumber kebenaran.
- Jangan mempercayai `user_id` dari body request; ambil dari JWT.
- Jangan menampilkan email pengguna lain.
- Lokasi perangkat hanya dipakai untuk fitur yang diminta pengguna.
- Foto yang diunggah dapat mengandung EXIF; hapus metadata lokasi sebelum upload
  bila tidak diperlukan.
- Deep link tidak boleh membuka data privat tanpa cek sesi.

---

## 16. Performa

- Gunakan `const` widget di mana pun memungkinkan.
- `ListView.builder` + pagination; jangan render semua item.
- Gambar memakai `cacheWidth`/`cacheHeight` sesuai ukuran tampil.
- Hindari `Opacity` berlapis; gunakan warna dengan alpha.
- Peta: batasi marker, gunakan `RepaintBoundary` bila perlu.
- Ukur dengan Flutter DevTools (frame chart, memory).
- Target: feed 60 fps di perangkat menengah, cold start < 3 detik.

---

## 17. Testing

| Jenis | Cakupan |
|---|---|
| Unit | Validasi form, mapper JSON, format jarak/tanggal, perhitungan reroute |
| Widget | Kartu Beranda, header Beranda + lonceng, kartu kategori, popup peta, form step, empty/error state, auth gate |
| Integration | Alur daftar → buat postingan → lihat Beranda → buka Detail → Peta → popup pin → Navigasi |
| Accessibility | Semantics label, urutan fokus, text scale 200% |
| Manual | TalkBack, VoiceOver, izin ditolak, GPS mati, offline, tile gagal |

Aturan:

- Setiap repository punya fake/mock untuk test.
- Jangan menulis test yang bergantung pada jaringan nyata.
- Test widget tidak boleh menunggu timer panjang; gunakan `pumpAndSettle` dengan
  batas.
- Minimal satu integration test untuk alur utama sebelum rilis.

---

## 18. Environment & Perintah

### 18.1 Konfigurasi

Gunakan `--dart-define-from-file` agar tidak menaruh secret di kode:

```json
// config/dev.json (tidak di-commit)
{
  "SUPABASE_URL": "https://xxx.supabase.co",
  "SUPABASE_ANON_KEY": "eyJ...",
  "OSRM_BASE_URL": "https://routing.openstreetmap.de/routed-foot",
  "MAP_TILE_URL": "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
}
```

`lib/core/config/env.dart` membaca dengan `String.fromEnvironment`.

Aturan:

- Hanya nilai publik yang boleh masuk `--dart-define`.
- Jangan commit `config/dev.json`; sediakan `config/dev.example.json`.
- Jangan memakai `.env` package yang menaruh file di bundle tanpa enkripsi.

### 18.2 Perintah

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
flutter analyze
flutter test
flutter test integration_test
flutter build apk --release --dart-define-from-file=config/prod.json
flutter build ios --release --dart-define-from-file=config/prod.json
```

---

## 19. Konvensi Kode

| Hal | Aturan | Contoh |
|---|---|---|
| File | `snake_case` | `place_card.dart` |
| Kelas | `PascalCase` | `PlaceCard` |
| Fungsi/variabel | `camelCase` | `fetchPlaceDetail` |
| Konstanta | `lowerCamelCase` atau `SCREAMING_SNAKE_CASE` untuk benar-benar global | `maxPhotoCount` |
| Route | bahasa Indonesia | `/tempat/:id` |
| Kode | bahasa Inggris | `PlaceSummary`, `posterRating` |
| Widget | satu kelas publik per file | |
| Import | urut: dart, package, project; tanpa barrel | |

Aturan Dart:

- `const` sedapat mungkin.
- Hindari `dynamic`; gunakan tipe eksplisit atau `Object?`.
- Gunakan `sealed`/`final` class untuk state dan failure.
- Jangan memakai `print` di produksi; gunakan `AppLogger`.
- Format dengan `dart format`.
- Nama widget file harus sama dengan nama kelas utama.

---

## 20. Definition of Done

Setiap fitur dianggap selesai jika:

- [ ] `flutter analyze` tanpa error/warning baru.
- [ ] `flutter test` lolos.
- [ ] Ada state loading, empty, error, dan success.
- [ ] Bisa dipakai dengan TalkBack/VoiceOver.
- [ ] Target sentuh ≥ 48 dp.
- [ ] Teks tetap terbaca pada text scale 200%.
- [ ] Kontras memenuhi WCAG AA.
- [ ] Tidak ada data sensitif di log.
- [ ] Otorisasi dicek di server, bukan hanya UI.
- [ ] Dokumentasi diperbarui jika mengubah arsitektur, data, atau alur.
- [ ] Tidak menambah package tanpa alasan yang dicatat.

---

## 21. Risiko & Keputusan Terbuka

| Topik | Status | Catatan |
|---|---|---|
| Backend bersama vs baru | Terbuka | Diasumsikan Supabase yang sama |
| Edge Function create-place | Terbuka | Belum dibuat |
| Kategori Pusat Perbelanjaan | Terbuka | Perlu enum/migrasi |
| Batas 7 foto | Terbuka | Perlu longgarkan validasi server |
| Profil pengguna | Ditunda | Tab boleh placeholder |
| Konten tambahan Beranda/Cari | Terbuka | Belum diputuskan |
| Popup card peta | Diputuskan | Memakai kartu yang sama dengan Beranda |
| Notifikasi in-app | Terbuka | Lonceng & route ada; jenis/sumber data belum |
| Tile OSM produksi | Terbuka | Perlu provider/self-host |
| OSRM produksi | Terbuka | Rate limit & SLA |
| Crash reporting | Ditunda | Console dulu |
| Push notification | Ditunda | FCM/APNs |
| Offline write | Ditunda | Antrean lokal belum perlu |
| Dark mode | Ditunda | Light-first |
| iOS App Store | Terbuka | Perlu akun & sertifikat |
