# Peta Layar & Alur UX

> **Status:** target MVP, direvisi 2 November 2026
> **Produk:** [`about.md`](./about.md) · **Arsitektur:** [`architecture.md`](./architecture.md) · **Aksesibilitas:** [`accessibility.md`](./accessibility.md)

Dokumen ini mendefinisikan layar yang **sudah disepakati**. Hal yang masih
"belum kepikiran" ditulis di bagian **TBD**, bukan dianggap fitur jadi.

---

## 1. Information Architecture

```text
Dock utama
├── Beranda   /beranda   Timeline postingan orang lain
├── Cari      /cari      Search bar + kartu kategori → hasil
├── Tambah    /tambah    Form postingan (wajib login)
├── Peta      /peta      Peta penuh + pin + popup card
└── Profil    /profil    Placeholder — fitur ditunda

Di luar dock
├── Detail tempat        /tempat/:id
├── Galeri foto          /tempat/:id/foto
├── Navigasi             /tempat/:id/navigasi
├── Notifikasi           /notifikasi
├── Masuk                /masuk
├── Daftar               /daftar
└── Onboarding + izin    /onboarding
```

Aturan:

- **Empat fitur inti:** Beranda, Cari, Tambah, Peta.
- **Profil ditunda.** Tab boleh tetap ada sebagai placeholder, tetapi tidak
  masuk kriteria MVP.
- Detail dan Navigasi dibuka dari Beranda, Cari, dan Peta.
- Kembali dari Detail mengembalikan posisi scroll/daftar sebelumnya.
- Form Tambah adalah full-screen flow, bukan dialog.

---

## 2. Pola Global

### 2.1 Dock

Label yang disarankan: **Beranda, Cari, Tambah, Peta, Profil**.

- Tab aktif ditandai ikon + label + indikator, bukan hanya warna.
- Tombol **Tambah** di tengah lebih besar dan punya label semantik.
- Dock tetap terlihat di layar Peta; popup card tidak boleh menutupinya.
- Dock disembunyikan di layar Navigasi penuh dan saat keyboard terbuka.
- Target sentuh ≥ 48 dp.

### 2.2 App bar

- Judul memakai `headlineSmall`/`titleLarge`.
- Tombol kembali 48×48 dp, label "Kembali".
- Maksimal dua aksi kanan; sisanya masuk menu.
- **Beranda:** wordmark "Rangkul" di tengah, ikon lonceng Notifikasi di kanan.
  Layar lain memakai judul rata kiri mengikuti pola app bar biasa.

### 2.3 State wajib

| State | Tampilan |
|---|---|
| Loading | Skeleton sesuai bentuk konten |
| Empty | Judul + penjelasan + CTA |
| Error | Pesan spesifik + "Coba lagi" |
| Offline | Banner + data cache bila ada |
| Success | Konten normal |

### 2.4 Auth gate

Muncul saat tamu menekan aksi yang butuh login (Tambah, like).

```text
"Masuk untuk melanjutkan"
"Kamu perlu masuk untuk [aksi]. Data yang kamu isi tidak akan hilang."
[Masuk] [Nanti saja]
```

Setelah login, lanjutkan aksi semula.

### 2.5 Feedback

- Sukses: snackbar singkat + `SemanticsService.announce`.
- Error validasi: inline di field.
- Aksi destruktif: dialog konfirmasi.

### 2.6 Format

- Tanggal: `2 November 2026`; pendek: `2 Nov 2026`.
- Jarak: `< 1 km` / `1,2 km` (jika nanti ditampilkan).
- Rating: "4 dari 5" untuk screen reader.
- Koordinat: 6 desimal, mono.

---

## 3. Spesifikasi Layar

### 3.1 Splash / Bootstrap

**Tujuan:** menyiapkan sesi, tema, dan flag onboarding.

**Logika:**

1. Inisialisasi Supabase.
2. Pulihkan sesi.
3. Baca flag onboarding.
4. Arahkan ke `/onboarding` atau `/beranda`.

**State:** loading, gagal init + "Coba lagi", tanpa koneksi tetap lanjut.

---

### 3.2 Onboarding + Izin Lokasi

**Isi maksimal 3 slide:**

1. "Temukan tempat yang bisa kamu akses."
2. "Bagikan pengalamanmu, bantu yang lain."
3. "Aktifkan lokasi untuk melihat tempat di sekitarmu."

**Aksi:** **Aktifkan lokasi**, **Nanti saja**, **Lewati**.

| Hasil izin | Perilaku |
|---|---|
| Granted | Lanjut ke Beranda |
| Denied | Tetap bisa menjelajah; fitur lokasi diminta kontekstual |
| Denied forever | Tombol "Buka pengaturan" |

---

### 3.3 Masuk & Daftar

**Struktur** (mengikuti halaman autentikasi Instagram), dari atas ke bawah:

1. Tombol kembali di kiri atas (bila halaman dibuka dari tab lain).
2. Dropdown bahasa aplikasi di tengah horizontal, di bawah tombol kembali
   dan di atas branding.
3. Branding Rangkul: wordmark + tagline.
4. Form input.
5. Tombol utama penuh selebar layar: **Masuk** atau **Daftar**.
6. Tombol pindah halaman penuh di footer.

**Masuk:** email, kata sandi (dengan tombol tampil/sembunyikan), tombol Masuk.
Footer berlabel **"Buat akun baru"**.

**Daftar:** nama lengkap, username, email, kata sandi, konfirmasi kata sandi,
lalu checkbox **"Saya menyetujui Kebijakan Privasi dan Ketentuan Layanan
Rangkul."** Tombol Daftar nonaktif secara logika sampai checkbox dicentang.
Footer berlabel **"Gunakan akun yang sudah ada"**.

**Validasi klien:** email harus berformat benar, kata sandi minimal 8 karakter,
konfirmasi harus sama, username 3-30 karakter (huruf, angka, titik, garis
bawah). Pesan error berbahasa Indonesia.

**State:** loading, error field, error jaringan, sukses. Pesan autentikasi tidak
membocorkan apakah email atau password yang salah.

**Catatan:** profil pengguna penuh ditunda, tetapi auth tetap diperlukan untuk
membuat postingan dan like. Tab Profil membuka halaman Masuk selama profil
belum ada. Halaman masih UI-only: submit baru memvalidasi form dan belum
mengirim data ke backend.

---

### 3.4 Beranda (Timeline)

**Tujuan:** melihat postingan terbaru dari **orang lain**, seperti timeline
Instagram.

**Struktur:**

```text
AppBar: wordmark "Rangkul" di tengah + ikon lonceng di kanan
Daftar kartu postingan (scroll vertikal)
Dock
```

- Header Beranda:
  - **Tengah:** wordmark/nama project "Rangkul".
  - **Kanan:** ikon lonceng untuk membuka layar **Notifikasi**.
  - Ikon lonceng punya target sentuh ≥ 48 dp dan label semantik
    "Notifikasi". Badge jumlah belum diputuskan (lihat §7).

**Kartu postingan (minimum yang disepakati):**

```text
┌────────────────────────────┐
│ (avatar) Nama pemosting    │
│ Foto sampul (16:9)         │
│ [Kategori]                 │
├────────────────────────────┤
│ Nama tempat                │
│ Ringkasan cerita (2 baris) │
│                            │
│ 👍 12        [Lihat Detail]│
│             [Navigasi]     │
└────────────────────────────┘
```

- **Like:** ikon jempol + jumlah. Butuh login; optimistic update + rollback
  jika gagal.
- **Lihat Detail:** membuka `/tempat/:id`.
- **Navigasi:** langsung membuka `/tempat/:id/navigasi`.
- Postingan milik sendiri **tidak ditampilkan** di Beranda. Postingan sendiri
  dikelola di area profil (ditunda).
- Pull-to-refresh + infinite scroll.
- **Tidak ada** kontrol urutan atau filter kategori di Beranda untuk MVP.
- Avatar pemosting memakai inisial nama. Jarak dan rating di kartu masih
  **TBD** (lihat §7).

**State:**

- Loading awal: 3 skeleton kartu.
- Empty: "Belum ada postingan dari pengguna lain." + CTA "Tambah postingan".
- Error: "Gagal memuat postingan." + "Coba lagi".
- Offline: banner + cache.
- End of list: "Kamu sudah melihat semua postingan."

**Aksesibilitas:**

- Satu kartu = satu grup semantik dengan ringkasan.
- Like punya label "Suka, 12 orang" dan state `selected`.
- Dua CTA punya label jelas; jangan hanya ikon.

**TBD:** konten tambahan di bawah header (cerita, sorotan, dsb). Header sudah
diputuskan.

---

### 3.5 Cari

**Tujuan:** mencari postingan lewat kata kunci dan kategori.

**Struktur default:**

```text
AppBar: "Cari"
Search field + tombol Cari
Judul "Kategori"
Grid 2 kolom × 8 kartu kategori
```

**Perilaku:**

- Ketik kata kunci → tekan Cari/enter → daftar hasil.
- Ketuk kartu kategori → **langsung membuka hasil** kategori tersebut, tanpa
  langkah konfirmasi tambahan.
- Kategori aktif ditandai dan bisa dibatalkan.
- Hasil memakai kartu yang sama dengan Beranda.
- Query kosong + kategori kosong → tampilkan grid kategori.
- Empty state: "Tidak ada tempat yang cocok." + "Hapus filter".

**Tidak ada di MVP:**

- Filter fasilitas.
- Bottom sheet filter.
- Riwayat pencarian.
- Section "Paling membantu"/"Terdekat"/"Baru" — masih ide, lihat §7.

**State:** loading, empty, error, offline.

**Aksesibilitas:**

- Search field punya label persisten, bukan hanya placeholder.
- Kartu kategori punya `selected` state.
- Hasil pencarian diumumkan ("12 tempat ditemukan").

---

### 3.6 Detail Tempat

**Tujuan:** memberi cukup informasi sebelum berangkat.

**Struktur:**

```text
AppBar: kembali + judul "Detail Tempat"
Carousel foto (tombol kiri/kanan, indikator 1/4)
Baris pemosting: avatar inisial + nama + tanggal
Nama tempat + kategori
Fasilitas (chip dengan ikon)
Cerita lengkap
[👍 Suka] [Laporkan]
Komentar: daftar (tinggi terbatas + scrollbar) + kolom tulis komentar
```

**Aturan:**

- Badge hanya muncul bila `posterRating >= 4`.
- Fasilitas yang tidak dicatat tidak ditampilkan sebagai "tidak ada".
- Galeri: tombol sebelumnya/berikutnya selalu tersedia; tombol nonaktif di ujung
  galeri; ketuk foto → full screen; tombol tutup.
- Like disinkronkan dengan state di Beranda.
- **Laporkan** membuka bottom sheet berisi alasan multi-checkbox dan keterangan
  tambahan opsional. Tombol kirim aktif setelah minimal satu alasan dipilih,
  lalu snackbar "Laporan terkirim."
- Daftar komentar dibatasi tingginya (±320 dp) dan punya scrollbar sendiri;
  input komentar tetap di bawah daftar.
- Kolom komentar masih UI awal: daftar contoh + input lokal, belum tersambung
  ke database.
- Menu pemilik: hapus postingan + konfirmasi.
- Postingan `PENDING`/`REJECTED` hanya terlihat pemilik, dengan banner status.

**State:** loading, not found, error, offline.

**Aksesibilitas:**

- Peta punya alternatif teks: alamat + koordinat + tombol "Buka di peta".
- Rating dibacakan "Rating pemosting 4 dari 5".
- Carousel bisa dioper dengan tombol, bukan hanya swipe.
- Tombol Navigasi adalah aksi utama dan selalu terlihat.
- Like dibacakan sebagai "Suka, 12 orang" dengan state `selected`.
- Komentar dibacakan sebagai satu grup per komentar.

---

### 3.7 Galeri Foto

**Isi:** `PageView` foto, indikator, tombol tutup, alt text di bawah.

**Aksesibilitas:** setiap foto punya `semanticLabel`; tombol sebelumnya/
berikutnya tersedia; tidak ada autoplay.

---

### 3.8 Tambah Postingan

**Guard:** wajib login. Jika tamu → auth gate lalu lanjut.

**Stepper 5 langkah:**

#### Langkah 1 — Info tempat

- Nama tempat (2–120).
- Kategori (wajib).
- Cerita pengalaman (20–2000; counter karakter).
- Rating pemosting 1–5 (wajib; tombol bintang + label "4 dari 5").

#### Langkah 2 — Fasilitas

- Checkbox 7 fasilitas.
- Teks: "Kosongkan jika belum tahu. Jangan menebak."

#### Langkah 3 — Foto

- Kamera/Galeri; maksimal 7 foto; pratinjau; hapus; atur sampul.
- Validasi tipe & ukuran; kompres otomatis; alt text opsional.
- Minimal 1 foto.

#### Langkah 4 — Lokasi

- Peta + pin lokasi perangkat.
- Alamat otomatis (opsional) + alamat manual.
- Tombol "Gunakan lokasi saya"; pin bisa digeser.
- Jika izin ditolak: penjelasan + tombol izin. Tidak ada input manual untuk MVP.

#### Langkah 5 — Review

- Ringkasan isian.
- Tombol "Kirim postingan".
- Teks: "Postingan bisa ditinjau sebelum tayang."

**State kirim:** loading upload, sukses + status, gagal + coba lagi, draft tetap.

**Aturan:** draft tidak hilang saat pindah langkah; konfirmasi saat membuang draft.

---

### 3.9 Peta

**Tujuan:** melihat sebaran postingan di peta, seperti Google Maps.

**Struktur:**

```text
Peta penuh (di belakang dock)
Pin tempat (teal) + pin pengguna (biru)
Tombol "Lokasi saya" (FAB, di atas dock)
Popup card muncul saat pin ditekan
Dock tetap terlihat
```

**Perilaku:**

- Peta langsung tampil; bukan daftar.
- Peta berpusat pada **lokasi pengguna saat itu** dan menampilkan area di
  sekitarnya.
- Pin berasal dari **semua postingan `PUBLISHED`** yang ada di database.
- Ketuk pin → **popup card** di atas dock, peta tetap di layar Peta.
- Popup card memakai **kartu yang sama dengan timeline Beranda**: foto sampul,
  kategori, nama tempat, ringkasan, like (ikon jempol + jumlah),
  **Lihat Detail**, dan **Navigasi**, plus tombol tutup.
- Ketuk area peta kosong → popup tertutup.
- Popup tidak boleh menutupi dock atau tombol "Lokasi saya".
- Jika pin banyak (>100), gunakan cluster.

**State:**

- Memuat pin: indikator tipis, peta tetap tampil.
- Tidak ada pin di area: teks "Belum ada tempat di area ini."
- Tile gagal: banner + tautan OSM.
- Lokasi tidak tersedia: peta tetap bisa digeser.

**Aksesibilitas:**

- Pin harus punya label semantik.
- Sediakan tombol **"Daftar tempat"** (khusus aksesibilitas) yang membuka sheet
  daftar pin di viewport, karena marker peta sulit dibaca screen reader.
- Popup bisa ditutup dengan tombol, bukan hanya ketuk luar.

**TBD:** filter kategori di peta, pencarian di peta, ambang cluster.

---

### 3.10 Navigasi

**Tujuan:** mengantar pengguna ke titik tempat.

**Struktur:**

```text
Peta rute penuh (OSM) + titik pengguna berpanah
Panel bawah dengan tiga anchor (handle/strip di atas):
  Peek:    "Navigasi live" + akurasi + kartu manuver
  Ringkas: + jarak/estimasi, warning, switch suara
  Penuh:   + semua langkah + atribusi OSM/OSRM (bisa digulir)
Tombol kembali · kompas (arah jalan/utara)
```

**State:** meminta izin, mencari GPS, menghitung rute, rute siap, GPS gagal,
rute gagal, offline.

**Aturan:**

- Titik awal hanya lokasi perangkat.
- Rute dihitung ulang saat bergerak > 150 m atau menyimpang > 60 m (dua sampel).
- Panduan suara opsional; default mati.
- Saat peta digeser, mode "ikuti lokasi" mati; tombol mengaktifkan lagi.
- Rute gagal tidak menggambar garis karangan.
- Panel bawah punya tiga anchor: peek (judul + akurasi + kartu manuver),
  ringkas (sampai switch suara), dan penuh (semua langkah + atribusi).
  Panel bebas digeser lewat strip atas dan berhenti di anchor terdekat dari
  tinggi terakhir (bukan berdasarkan kecepatan), bukan di posisi bebas.
- Ketuk strip menaikkan satu anchor: peek → ringkas → penuh → peek.
  Tidak ada panah chevron; hanya strip dan label aksesibilitas.
- Panel ringkas berhenti tepat setelah switch suara; petunjuk arah dan
  atribusi hanya tampil di anchor penuh (atau saat panel sedang digeser).
- Peta mengikuti arah hadap perangkat (heading-up): arah jalan selalu di atas,
  titik pengguna diletakkan sedikit di bawah tengah area peta yang terlihat.
  Posisi peta dihitung dari tinggi anchor peek supaya tidak melompat saat
  panel dinaikkan.
- Tombol kompas beralih heading-up ↔ utara; memilih heading-up sekaligus
  mengaktifkan "ikuti lokasi".

**Aksesibilitas:** langkah aktif diumumkan; panel langkah bisa dibaca tanpa peta;
tombol suara punya state on/off; strip panel punya label sesuai anchor
(tampilkan ringkasan/petunjuk arah, sembunyikan petunjuk arah).

---

### 3.11 Notifikasi

**Tujuan:** menampung notifikasi pengguna; dibuka dari ikon lonceng di header
Beranda.

**Struktur:**

```text
AppBar: "Notifikasi" + tombol kembali
Daftar notifikasi
Empty state
```

**Perilaku:**

- Ikon lonceng di Beranda membuka `/notifikasi`.
- Tamu yang menekan lonceng diarahkan ke auth gate karena notifikasi terikat
  akun.
- Isi, jenis, dan sumber notifikasi **belum diputuskan** (lihat §7). Jangan
  mengarang jenis notifikasi.
- Push notification belum termasuk MVP; ini hanya layar dalam aplikasi.

**State:** loading, empty ("Belum ada notifikasi."), error, offline.

**Aksesibilitas:** ikon lonceng punya label "Notifikasi"; item notifikasi
dibacakan sebagai satu grup; status belum dibaca tidak hanya ditandai warna.

---

### 3.12 Profil (Ditunda)

Tab Profil tetap ada sebagai placeholder, tetapi fitur penuh **belum masuk MVP**.

Rencana saat dikerjakan:

- Nama, email, avatar/inisial, tanggal bergabung.
- Postingan sendiri + status moderasi.
- Hapus postingan sendiri.
- Keluar.
- Pengaturan izin lokasi.

Untuk sementara, jangan membuat layar profil palsu yang terlihat jadi. Cukup
placeholder "Profil segera hadir" atau sembunyikan tab (lihat §7).

---

## 4. Alur Utama

### 4.1 Pertama kali membuka

```text
Splash → Onboarding → izin lokasi → Beranda
```

### 4.2 Melihat timeline

```text
Beranda → scroll → like / Lihat Detail / Navigasi
```

### 4.3 Mencari

```text
Cari → ketik kata kunci atau pilih kategori → hasil → Detail / Navigasi
```

### 4.4 Melihat peta

```text
Peta → pin → popup card → Lihat Detail / Navigasi
```

### 4.5 Membuat postingan

```text
Dock Tambah → auth gate → Info → Fasilitas → Foto → Lokasi → Review → Kirim
```

### 4.6 Menavigasi

```text
Detail/Popup → Navigasi → izin → rute → langkah → tiba
```

---

## 5. Salinan State

| Situasi | Judul | Aksi |
|---|---|---|
| Beranda kosong | Belum ada postingan dari pengguna lain | Tambah postingan |
| Pencarian kosong | Tidak ada tempat yang cocok | Hapus filter |
| Feed error | Gagal memuat postingan | Coba lagi |
| Offline | Kamu sedang offline | Tampilkan data terakhir |
| GPS ditolak | Izin lokasi diperlukan | Buka pengaturan |
| GPS gagal | Lokasi tidak ditemukan | Coba lagi |
| Rute gagal | Rute tidak bisa dihitung | Hitung ulang rute |
| Posting sukses | Postingan terkirim | Lihat postingan |
| Posting ditahan | Postingan menunggu tinjauan | Mengerti |
| Like gagal | Gagal menyimpan suka | Coba lagi |
| Peta kosong | Belum ada tempat di area ini | Geser peta |

Hindari istilah teknis seperti "error 500", "timeout", atau "null".

---

## 6. Analytics (Opsional)

| Event | Parameter |
|---|---|
| `feed_viewed` | — |
| `place_opened` | `place_id`, `source` (`feed`/`search`/`map`) |
| `navigation_started` | `place_id` |
| `route_calculated` | `distance_m`, `duration_s` |
| `place_created` | `category`, `photo_count`, `facility_count` |
| `like_toggled` | `place_id`, `liked` |
| `search_performed` | `query_length`, `category`, `result_count` |
| `map_pin_opened` | `place_id` |

Jangan mengirim koordinat presisi, email, atau isi cerita.

---

## 7. TBD — Belum Diputuskan

Bagian ini sengaja kosong dari implementasi sampai kamu putuskan.

### Beranda

- Apa lagi selain timeline dan header (cerita, sorotan, dsb.)?
- Badge jumlah pada ikon lonceng ditampilkan atau tidak?
- Nama/avatar pemosting ditampilkan?
- Jarak tempat ditampilkan?
- Rating ditampilkan di kartu atau hanya di detail?
- Tombol like diberi label "Suka", "Membantu", atau hanya ikon?
- Urutan feed: terbaru saja, atau bisa "paling membantu"?

### Cari

- Section kartu kontekstual: "Paling membantu", "Terdekat", "Baru"?
- Filter fasilitas dibutuhkan?
- Riwayat pencarian?

### Peta

- Filter kategori di peta?
- Cluster pin kapan aktif?
- Nilai radius/zoom awal peta di sekitar pengguna (angkanya belum ditentukan).

### Notifikasi

- Jenis notifikasi apa yang muncul?
- Sumber data: tabel baru, Supabase Realtime, atau lainnya?
- Status baca/belum dibaca dan badge lonceng?
- Push notification kapan dikerjakan?

### Profil

- Kapan dikerjakan?
- Tab Profil disembunyikan atau placeholder?
- Logout ditaruh di mana sementara profil belum ada?
