# Model Data & Kontrak API

> **Status:** target MVP. Skema mengikuti backend web Rangkul dengan delta yang
> ditandai.
> **Terakhir diperbarui:** 2 November 2026
> **Arsitektur:** [`architecture.md`](./architecture.md) · **Produk:** [`about.md`](./about.md)

Dokumen ini adalah sumber kebenaran untuk entitas yang dipakai Rangkul Mobile,
aturan validasi, RLS, dan kontrak API. Mobile **tidak** memiliki tabel sendiri;
ia memakai subset skema backend bersama.

---

## 1. Prinsip

1. **Satu postingan = satu baris `places` = satu lokasi.**
2. ID memakai `uuid`; `slug` opsional untuk deep link.
3. Waktu disimpan UTC (`timestamptz`), ditampilkan `Asia/Jakarta`.
4. Koordinat `numeric(9,6)`.
5. Semua konten pengguna melewati validasi server.
6. Mobile hanya membaca data publik + data milik sendiri.
7. Jangan menambah kolom khusus mobile tanpa memperbarui dokumen ini.

---

## 2. Entitas yang Dipakai

| Entitas | Tabel | Akses mobile |
|---|---|---|
| Profil | `profiles` | Baca profil sendiri; nama pemosting lewat relasi |
| Postingan | `places` | Baca `PUBLISHED`; buat/ubah/hapus milik sendiri |
| Foto | `place_photos` | Baca publik; tambah/hapus lewat server |
| Like | `place_likes` | Baca jumlah; toggle milik sendiri |
| Feed | `place_feed` (view) | Baca publik |

Tidak dipakai mobile: `communities`, `volunteer_events`, `event_registrations`,
`verification_requests`, `notifications`.

---

## 3. Enum & Konstanta

### 3.1 `PlaceCategory`

| Database | Kode aplikasi | Label |
|---|---|---|
| `WISATA` | `wisata` | Wisata |
| `KULINER` | `kuliner` | Kuliner |
| `TRANSPORTASI` | `transportasi` | Transportasi |
| `IBADAH` | `ibadah` | Ibadah |
| `FASILITAS_UMUM` | `fasilitas-umum` | Fasilitas Umum |
| `KESEHATAN` | `fasilitas-kesehatan` | Fasilitas Kesehatan |
| `SHOPPING` | `pusat-perbelanjaan` | Pusat Perbelanjaan |
| `LAINNYA` | `lainnya` | Lainnya |

> `SHOPPING` adalah **delta mobile**. Backend web saat ini belum memilikinya.
> Lihat §11.

### 3.2 `ContentStatus`

`PENDING`, `PUBLISHED`, `REJECTED`, `ARCHIVED`.

### 3.3 `FacilityKey`

`ramp`, `lift`, `accessible-toilet`, `guiding-block`, `accessible-parking`,
`automatic-door`, `wide-entrance`.

Disimpan sebagai `text[]` di `places.facilities`.

### 3.4 Urutan feed

| Nilai API | Label | Arti |
|---|---|---|
| `newest` | Terbaru | `created_at DESC` |
| `helpful` | Paling membantu | `like_count DESC, created_at DESC` |

### 3.5 Status like

Tidak ada enum; keberadaan baris `place_likes` = sudah ditandai.

---

## 4. Skema Tabel

### 4.1 `profiles`

| Kolom | Tipe | Null | Default | Constraint |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | PK, sama dengan `auth.users.id` |
| `email` | `text` | tidak | — | unik |
| `name` | `text` | tidak | — | 1–80 karakter |
| `avatar_url` | `text` | ya | — | URL storage |
| `bio` | `text` | ya | — | maks. 500 |
| `role` | `UserRole` | tidak | `USER` | tidak dipakai untuk otorisasi client |
| `created_at` | `timestamptz` | tidak | `now()` | — |
| `updated_at` | `timestamptz` | tidak | `now()` | trigger |

Mobile hanya membaca `id`, `name`, `avatar_url`, `created_at`. Jangan menampilkan
`email` pengguna lain.

### 4.2 `places`

| Kolom | Tipe | Null | Default | Constraint | Mobile |
|---|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | PK | baca |
| `slug` | `text` | tidak | — | unik, `^[a-z0-9]+(-[a-z0-9]+)*$` | baca |
| `name` | `text` | tidak | — | 2–120 | baca/tulis |
| `category` | `PlaceCategory` | tidak | — | — | baca/tulis |
| `description` | `text` | tidak | — | 20–2000 (mobile) | baca/tulis |
| `address` | `text` | ya | — | 5–300 | baca/tulis opsional |
| `city` | `text` | ya | — | — | baca/tulis opsional |
| `province` | `text` | ya | — | — | baca/tulis opsional |
| `latitude` | `numeric(9,6)` | tidak | — | `-90..90` | baca/tulis |
| `longitude` | `numeric(9,6)` | tidak | — | `-180..180` | baca/tulis |
| `poster_rating` | `smallint` | tidak | — | `1..5` | baca/tulis |
| `facilities` | `text[]` | tidak | `'{}'` | subset key | baca/tulis |
| `status` | `ContentStatus` | tidak | `PENDING` | — | baca |
| `created_by` | `uuid` | tidak | — | FK `profiles(id)` | baca |
| `moderation_note` | `text` | ya | — | — | tidak ditampilkan mentah |
| `moderated_at` | `timestamptz` | ya | — | — | baca status |
| `published_at` | `timestamptz` | ya | — | wajib saat `PUBLISHED` | baca |
| `archived_at` | `timestamptz` | ya | — | soft delete | baca |
| `created_at` | `timestamptz` | tidak | `now()` | — | baca |
| `updated_at` | `timestamptz` | tidak | `now()` | trigger | — |

Kolom legacy web (`rating_avg`, `review_count`, `default_origin_*`) **tidak
dipakai mobile**.

### 4.3 `place_photos`

| Kolom | Tipe | Null | Default | Constraint |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | PK |
| `place_id` | `uuid` | tidak | — | FK `places(id)` `ON DELETE CASCADE` |
| `url` | `text` | tidak | — | URL publik bucket `place-photos` |
| `alt` | `text` | tidak | `''` | teks alternatif |
| `sort_order` | `integer` | tidak | `0` | `>= 0`; 0 = sampul |
| `created_by` | `uuid` | ya | — | FK `profiles(id)` |
| `created_at` | `timestamptz` | tidak | `now()` | — |

Aturan: minimal 1, maksimal **7** foto per postingan (mobile). Format
JPEG/PNG/WebP, maksimal 5 MB per file.

### 4.4 `place_likes`

| Kolom | Tipe | Null | Default | Constraint |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | PK |
| `place_id` | `uuid` | tidak | — | FK `places(id)` `ON DELETE CASCADE` |
| `user_id` | `uuid` | tidak | — | FK `profiles(id)` `ON DELETE CASCADE` |
| `created_at` | `timestamptz` | tidak | `now()` | — |

Unik `(place_id, user_id)`. Jumlah like dihitung `COUNT(*)`, bukan kolom
denormalisasi.

### 4.5 View `place_feed`

View ini menyatukan data yang dibutuhkan kartu feed agar mobile tidak melakukan
N+1 query.

```sql
create or replace view place_feed as
select
  p.id,
  p.slug,
  p.name,
  p.category,
  p.description,
  p.address,
  p.city,
  p.province,
  p.latitude,
  p.longitude,
  p.poster_rating,
  p.facilities,
  p.published_at,
  p.created_at,
  p.created_by,
  pr.name as poster_name,
  pr.avatar_url as poster_avatar_url,
  (
    select ph.url
    from place_photos ph
    where ph.place_id = p.id
    order by ph.sort_order asc
    limit 1
  ) as cover_url,
  (
    select count(*)
    from place_photos ph
    where ph.place_id = p.id
  ) as photo_count,
  (
    select count(*)
    from place_likes pl
    where pl.place_id = p.id
  ) as like_count
from places p
join profiles pr on pr.id = p.created_by
where p.status = 'PUBLISHED'
  and p.archived_at is null;
```

Catatan:

- View hanya berisi postingan publik.
- Jangan menambahkan kolom sensitif.
- View melakukan join ke `profiles`. Agar bisa dibaca anon tanpa membuka seluruh
  tabel `profiles`, buat view dengan `security_invoker = false` (security
  definer) dan `search_path = public, pg_temp`, lalu grant `SELECT` hanya ke
  view tersebut. Alternatifnya, buat kolom publik terbatas dan grant `SELECT`
  kolom itu saja. Jangan membuka `profiles.email`.
- Jika performa menurun, ganti subquery dengan `lateral join` atau materialized
  view + refresh berkala.

### 4.6 View `place_pins`

View ringan untuk layar Peta. Hanya memuat data yang dibutuhkan pin dan popup
card, agar peta tidak menarik seluruh detail postingan.

```sql
create or replace view place_pins as
select
  p.id,
  p.name,
  p.category,
  p.latitude,
  p.longitude,
  p.poster_rating,
  left(p.description, 220) as excerpt,
  (
    select ph.url
    from place_photos ph
    where ph.place_id = p.id
    order by ph.sort_order asc
    limit 1
  ) as cover_url,
  (
    select count(*)
    from place_likes pl
    where pl.place_id = p.id
  ) as like_count
from places p
where p.status = 'PUBLISHED'
  and p.archived_at is null;
```

Aturan:

- Pin hanya dari postingan `PUBLISHED`.
- `excerpt` dipakai kartu popup yang sama dengan timeline; deskripsi penuh hanya
  diambil saat masuk Detail.
- Jangan menambahkan kolom sensitif atau detail berat lain ke view ini.
- MVP mengambil **semua** pin `PUBLISHED`; belum difilter per viewport. Jika
  jumlah pin sangat besar, tambahkan bounding box (`lat`/`lng` viewport) atau
  RPC yang mengembalikan pin di area peta saja.

### 4.7 Notifikasi

Skema notifikasi **belum ditentukan**. Jangan membuat tabel/kolom baru sebelum
jenis notifikasi disepakati. Layar Notifikasi boleh tampil dengan empty state
sampai sumber data jelas.

---

## 5. Aturan Validasi

| Field | Aturan | Client | Server |
|---|---|---|---|
| `name` | 2–120 karakter, wajib | ya | ya |
| `category` | salah satu enum | ya | ya |
| `description` | 20–2000 karakter, wajib | ya | ya |
| `posterRating` | 1–5, wajib | ya | ya |
| `facilities` | subset 7 key, boleh kosong | ya | ya |
| `photos` | 1–7 file, ≤ 5 MB, JPEG/PNG/WebP | ya | ya |
| `latitude` | `-90..90`, wajib | ya | ya |
| `longitude` | `-180..180`, wajib | ya | ya |
| `address` | opsional, 5–300 | ya | ya |
| `city`/`province` | opsional | tidak | ya |
| `alt` foto | opsional; default netral | ya | ya |

Pesan error contoh:

- "Nama tempat minimal 2 karakter."
- "Cerita minimal 20 karakter."
- "Pilih rating 1–5."
- "Tambahkan minimal satu foto."
- "Maksimal 7 foto."
- "Foto maksimal 5 MB."
- "Aktifkan lokasi untuk menandai titik tempat."

---

## 6. RLS (Ringkas)

| Tabel/View | Anon | Authenticated | Pemilik |
|---|---|---|---|
| `place_feed` | `SELECT` | `SELECT` | — |
| `places` | `SELECT` `PUBLISHED` | `SELECT` `PUBLISHED` | `SELECT` semua milik sendiri; update/delete terbatas |
| `place_photos` | `SELECT` bila place publik | sama | insert/delete milik sendiri |
| `place_likes` | `SELECT` | `SELECT`, insert/delete milik sendiri | — |
| `profiles` | tidak | `SELECT` kolom publik yang diperlukan | update `name`, `bio`, `avatar_url` sendiri |

Aturan:

- Jangan membuka `profiles.email` ke pengguna lain.
- Jangan mengizinkan client mengubah `places.status`.
- Jangan mengizinkan client menulis `created_by` selain `auth.uid()`.
- Semua mutasi `places` lewat Edge Function/RPC dengan validasi.

---

## 7. Kontrak API

Base URL: `https://<project-ref>.supabase.co`.

Header:

```http
apikey: <SUPABASE_ANON_KEY>
Authorization: Bearer <access_token>   # wajib untuk aksi login
Content-Type: application/json
```

### 7.1 `GET /rest/v1/place_feed`

Query params:

| Param | Contoh | Catatan |
|---|---|---|
| `select` | `*` | — |
| `order` | `created_at.desc` | `newest` |
| `category` | `eq.KULINER` | opsional |
| `name` | `ilike.*kopi*` | pencarian nama |
| `description` | `ilike.*ramp*` | pencarian cerita |
| `facilities` | `cs.{ramp,lift}` | **belum dipakai MVP** |
| `created_by` | `neq.<uid>` | Beranda: keluarkan postingan sendiri |
| `limit` | `20` | maks. 50 |
| `offset` | `0` | atau cursor |

Untuk Beranda, client yang login mengirim `created_by=neq.<uid>` agar postingan
sendiri tidak muncul. Guest tidak mengirim parameter ini.

Contoh respons:

```json
[
  {
    "id": "8b1c...",
    "slug": "kopi-baik-bandung",
    "name": "Kopi Baik Bandung",
    "category": "KULINER",
    "description": "Masuk lewat samping, ada ramp landai...",
    "address": "Jl. Braga No. 12",
    "city": "Bandung",
    "province": "Jawa Barat",
    "latitude": -6.917464,
    "longitude": 107.619123,
    "poster_rating": 4,
    "facilities": ["ramp", "accessible-toilet"],
    "published_at": "2026-11-01T08:00:00+00:00",
    "created_at": "2026-11-01T08:00:00+00:00",
    "created_by": "3f2a...",
    "poster_name": "Ilham",
    "poster_avatar_url": null,
    "cover_url": "https://.../place-photos/.../foto.jpg",
    "photo_count": 3,
    "like_count": 12
  }
]
```

Untuk kebutuhan mendatang, `helpful` dapat memakai RPC
`get_place_feed_helpful(limit, offset, category)` yang mengurutkan
`like_count DESC, created_at DESC`. MVP Beranda memakai `newest` saja.

### 7.2 `GET /rest/v1/place_pins`

Dipakai layar Peta. MVP mengambil **semua** pin `PUBLISHED`, bukan hanya yang
ada di viewport. Peta kemudian berpusat di lokasi pengguna. Jika jumlah pin
sangat besar, optimasi bounding box bisa ditambahkan tanpa mengubah bentuk
respons.

```http
GET /rest/v1/place_pins?select=*
```

Jika backend membatasi jumlah baris, lakukan pagination sampai semua pin
termuat.

Contoh respons:

```json
[
  {
    "id": "8b1c...",
    "name": "Kopi Baik Bandung",
    "category": "KULINER",
    "latitude": -6.917464,
    "longitude": 107.619123,
    "poster_rating": 4,
    "excerpt": "Masuk lewat samping, ada ramp landai...",
    "cover_url": "https://.../foto.jpg",
    "like_count": 12
  }
]
```

Saat pin ditekan, buka popup memakai data ini. Detail lengkap diambil dari
`places` hanya jika pengguna menekan **Lihat Detail**.

### 7.3 `GET /rest/v1/places`

Detail memakai `id` atau `slug`:

```http
GET /rest/v1/places?id=eq.<uuid>&select=*,place_photos(*),profiles(name,avatar_url)
```

Respons detail:

```json
{
  "id": "8b1c...",
  "name": "Kopi Baik Bandung",
  "category": "KULINER",
  "description": "...",
  "latitude": -6.917464,
  "longitude": 107.619123,
  "poster_rating": 4,
  "facilities": ["ramp"],
  "status": "PUBLISHED",
  "created_at": "2026-11-01T08:00:00+00:00",
  "profiles": { "name": "Ilham", "avatar_url": null },
  "place_photos": [
    {
      "id": "a1...",
      "url": "https://...",
      "alt": "Ramp masuk di sisi kiri",
      "sort_order": 0
    }
  ]
}
```

### 7.4 `POST /functions/v1/create-place`

Body:

```json
{
  "name": "Kopi Baik Bandung",
  "category": "KULINER",
  "description": "Masuk lewat samping, ada ramp landai...",
  "address": "Jl. Braga No. 12",
  "city": "Bandung",
  "province": "Jawa Barat",
  "latitude": -6.917464,
  "longitude": 107.619123,
  "posterRating": 4,
  "facilities": ["ramp", "accessible-toilet"],
  "photos": [
    { "path": "3f2a.../foto-1.jpg", "alt": "Ramp masuk" }
  ]
}
```

Respons `201`:

```json
{
  "id": "8b1c...",
  "status": "PUBLISHED",
  "message": "Postingan berhasil dibuat."
}
```

Aturan server:

1. Verifikasi JWT; ambil `user_id`.
2. Validasi skema (Zod/Deno validasi).
3. Pastikan `photos.length` 1–7 dan path milik user.
4. Moderasi AI bila aktif.
5. Insert `places` + `place_photos` dalam transaksi.
6. Kembalikan status akhir.
7. Jika insert gagal, hapus foto (best-effort).

Kode status:

| HTTP | Arti |
|---|---|
| `201` | Dibuat |
| `400` | Validasi gagal |
| `401` | Belum login |
| `413` | File terlalu besar |
| `422` | Moderasi menolak |
| `500` | Gagal server |

### 7.5 `POST /rest/v1/rpc/toggle_place_like`

Body:

```json
{ "p_place_id": "8b1c..." }
```

Respons:

```json
{ "liked": true, "like_count": 13 }
```

Aturan: hanya untuk `PUBLISHED`, `user_id` dari JWT, unik per pasangan.

### 7.6 `GET /rest/v1/places?created_by=eq.<uid>`

Daftar postingan sendiri, termasuk `PENDING`/`REJECTED`/`ARCHIVED`. Urut
`created_at DESC`.

### 7.7 `POST /functions/v1/delete-place`

Body: `{ "id": "8b1c..." }`

Aturan: hanya pemilik atau admin. Soft delete (`archived_at`) untuk postingan
publik; hapus baris hanya jika memang kebijakan retensi.

### 7.8 Upload foto

```http
POST /storage/v1/object/place-photos/{userId}/{uuid}.jpg
Authorization: Bearer <access_token>
Content-Type: image/jpeg
```

Kembalikan path (`{userId}/{uuid}.jpg`). URL publik dibentuk dari path.

### 7.9 Auth

Memakai Supabase Auth SDK:

- `signUp({ email, password, data: { name } })`
- `signInWithPassword({ email, password })`
- `signOut()`
- `authStateChanges`

Profil dibuat oleh trigger/Edge Function setelah sign-up. Jika belum ada,
client menampilkan state "melengkapi profil".

---

## 8. Error Codes

Edge Function/RPC mengembalikan:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Cerita minimal 20 karakter.",
    "fields": { "description": "Cerita minimal 20 karakter." }
  }
}
```

| Code | Arti |
|---|---|
| `UNAUTHENTICATED` | Tidak ada sesi |
| `FORBIDDEN` | Bukan pemilik |
| `VALIDATION_ERROR` | Input tidak valid |
| `PHOTO_LIMIT` | Foto > 7 |
| `PHOTO_TOO_LARGE` | Foto > 5 MB |
| `MODERATION_REJECTED` | Ditolak moderasi |
| `NOT_FOUND` | Postingan tidak ada |
| `RATE_LIMITED` | Terlalu banyak permintaan |
| `INTERNAL` | Error tak terduga |

Client memetakan code ke pesan Indonesia. Jangan menampilkan `message` mentah
dari server jika mengandung detail internal.

---

## 9. Pencarian, Urutan, Pagination

- **Pencarian:** server-side `ILIKE` pada `name` dan `description`, debounce
  350 ms, minimal 2 karakter.
- **Filter kategori:** satu nilai; "Semua" = tanpa filter.
- **Filter fasilitas:** semua key yang dipilih harus ada (`@>`), bukan salah
  satu.
- **Pagination:** cursor `(created_at, id)` untuk `newest`; untuk `helpful`
  gunakan `(like_count, created_at, id)`. Jangan offset besar.
- **Jarak:** dihitung di client dengan Haversine dari lokasi pengguna; bukan
  filter server untuk MVP.

---

## 10. Model Dart

Model UI mengikuti `lib/models/place_category.dart` (sudah ada). Model ini
membawa label, ikon, dan warna untuk kartu kategori:

```dart
enum PlaceCategory {
  wisata('Wisata', Icons.landscape_rounded, ...),
  kuliner('Kuliner', Icons.restaurant_rounded, ...),
  transportasi('Transportasi', Icons.directions_bus_filled_rounded, ...),
  ibadah('Ibadah', Icons.self_improvement_rounded, ...),
  fasilitasUmum('Fasilitas Umum', Icons.location_city_rounded, ...),
  fasilitasKesehatan('Fasilitas Kesehatan', Icons.local_hospital_rounded, ...),
  pusatPerbelanjaan('Pusat Perbelanjaan', Icons.shopping_bag_rounded, ...),
  lainnya('Lainnya', Icons.more_horiz_rounded, ...);

  const PlaceCategory(this.label, this.icon, this.softColor, this.strongColor);
  final String label;
  final IconData icon;
  final Color softColor;
  final Color strongColor;
}
```

Mapping database **tidak** ditaruh di enum UI. Taruh di data layer:

```dart
extension PlaceCategoryApi on PlaceCategory {
  String get dbValue => switch (this) {
        PlaceCategory.wisata => 'WISATA',
        PlaceCategory.kuliner => 'KULINER',
        PlaceCategory.transportasi => 'TRANSPORTASI',
        PlaceCategory.ibadah => 'IBADAH',
        PlaceCategory.fasilitasUmum => 'FASILITAS_UMUM',
        PlaceCategory.fasilitasKesehatan => 'KESEHATAN',
        PlaceCategory.pusatPerbelanjaan => 'SHOPPING',
        PlaceCategory.lainnya => 'LAINNYA',
      };

  static PlaceCategory fromDb(String value) => switch (value) {
        'WISATA' => PlaceCategory.wisata,
        'KULINER' => PlaceCategory.kuliner,
        'TRANSPORTASI' => PlaceCategory.transportasi,
        'IBADAH' => PlaceCategory.ibadah,
        'FASILITAS_UMUM' => PlaceCategory.fasilitasUmum,
        'KESEHATAN' => PlaceCategory.fasilitasKesehatan,
        'SHOPPING' => PlaceCategory.pusatPerbelanjaan,
        _ => PlaceCategory.lainnya,
      };
}
```

```dart
class PlaceSummary {
  const PlaceSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.posterRating,
    required this.facilities,
    required this.posterName,
    required this.coverUrl,
    required this.photoCount,
    required this.likeCount,
    required this.createdAt,
  });

  final String id;
  final String name;
  final PlaceCategory category;
  final String description;
  final double latitude;
  final double longitude;
  final int posterRating;
  final List<String> facilities;
  final String posterName;
  final String? coverUrl;
  final int photoCount;
  final int likeCount;
  final DateTime createdAt;

  factory PlaceSummary.fromJson(Map<String, dynamic> json) {
    return PlaceSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      category: PlaceCategoryApi.fromDb(json['category'] as String),
      description: json['description'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      posterRating: json['poster_rating'] as int,
      facilities: List<String>.from(json['facilities'] as List? ?? const []),
      posterName: json['poster_name'] as String? ?? 'Pengguna',
      coverUrl: json['cover_url'] as String?,
      photoCount: json['photo_count'] as int? ?? 0,
      likeCount: json['like_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
```

Aturan model:

- Model `domain` tidak boleh bergantung pada Supabase/Dio.
- Konversi `snake_case` → `camelCase` hanya di `data`.
- Jangan memakai `Map<String, dynamic>` di layer presentasi.
- Nilai enum yang tidak dikenal harus fallback ke `lainnya`, bukan crash.

---

## 11. Delta Skema vs Web

| Perubahan | Dampak | Migrasi yang dibutuhkan |
|---|---|---|
| Enum `SHOPPING` | Kategori baru | `ALTER TYPE "PlaceCategory" ADD VALUE 'SHOPPING'` |
| `description` min 20 | Validasi lebih longgar | Ubah validasi server/check constraint bila ada |
| Foto maks. 7 | Validasi & UI | Ubah validasi `create-place` + copy |
| View `place_feed` | Feed mobile | Buat view/RPC baru |
| View `place_pins` | Pin peta | Buat view ringan |
| Filter `created_by=neq.<uid>` | Beranda hanya postingan orang lain | Tidak perlu migrasi; parameter query |
| RPC `toggle_place_like` | Like | Buat fungsi SQL |
| Edge Function `create-place` | Tulis | Deploy function |
| Edge Function `delete-place` | Hapus | Deploy function |

Jika backend tidak boleh diubah, gunakan fallback:

- `SHOPPING` → `FASILITAS_UMUM`.
- `description` min 40.
- Foto maks. 4.

Keputusan ini harus dicatat di `about.md` §13 sebelum implementasi.

---

## 12. Data Uji

Gunakan data fiktif, tanpa PII nyata:

| Nama | Kategori | Rating | Fasilitas |
|---|---|---|---|
| Kopi Baik Bandung | Kuliner | 4 | ramp, toilet aksesibel |
| Taman Kota Malang | Wisata | 5 | ramp, parkir aksesibel, guiding block |
| Stasiun Solo Balapan | Transportasi | 4 | lift, toilet aksesibel, pintu lebar |
| Masjid Al-Hikmah | Ibadah | 5 | ramp, toilet aksesibel |
| Mall Sejahtera | Pusat Perbelanjaan | 3 | lift, parkir aksesibel |

Seed harus idempoten (upsert berdasarkan `id`/`slug`).

---

## 13. Keputusan Terbuka

| Topik | Status | Catatan |
|---|---|---|
| Enum `SHOPPING` | Terbuka | Perlu persetujuan backend |
| View `place_feed` | Terbuka | Bisa diganti RPC jika butuh sorting `helpful` |
| View `place_pins` | Terbuka | Perlu dibuat untuk Peta; sudah termasuk `excerpt` |
| Data notifikasi | Terbuka | Jenis & sumber belum diputuskan |
| Moderasi AI | Terbuka | Aktif/tidak mengikuti backend |
| Upload langsung vs lewat function | Terbuka | Langsung lebih cepat; function lebih aman |
| Rate limiting | Terbuka | Belum ada |
| Laporan konten | Ditunda | Tidak ada di MVP |
| Retensi foto | Terbuka | Belum ada job pembersih |
