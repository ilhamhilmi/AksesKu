# Panduan Userflow AksesKu

AksesKu adalah aplikasi Flutter untuk menemukan dan berbagi informasi aksesibilitas tempat. Pengguna masuk ke akun, menjelajahi postingan lewat beranda, pencarian atau peta, dan dapat membuka navigasi menuju tempat atau menambahkan informasi sendiri.

Dokumen ini menggambarkan alur yang ada di aplikasi. Gunakan satu diagram per bagian jika menggambar ulang di Figma, FigJam, atau alat lain. Hubungkan setiap bagian melalui nama layar yang sama, misalnya **Detail Tempat** dan **Profil Pengguna**.

## Legenda

- `([…])` **oval**: titik mulai, akhir, atau sambungan ke alur lain.
- `[…]` **persegi panjang**: layar, aksi pengguna, atau respons sistem.
- `{…?}` **diamond**: pertanyaan keputusan. Beri tepat dua panah keluar, **Ya** dan **Tidak**. Pertanyaan dengan lebih dari dua pilihan dipecah jadi beberapa diamond; pemilihan tab atau aksi dari satu layar boleh digambar sebagai beberapa panah berlabel.
- Arah utama dari atas ke bawah. Panah kembali menunjukkan batal, coba lagi, atau kembali ke layar asal. Jangan hilangkan cabang gagal atau batal saat menggambar ulang.

## 1. Masuk, daftar, dan navigasi utama

```mermaid
flowchart TD
    A([Buka AksesKu]) --> B{"Supabase sudah dikonfigurasi?"}
    B -->|Tidak| C["Tampilkan pesan Supabase belum dikonfigurasi"]
    B -->|Ya| D{"Sesi masuk masih tersedia?"}
    D -->|Ya| H["Beranda dan dock utama"]
    D -->|Tidak| E["Halaman Masuk"]
    E --> F{"Sudah punya akun?"}
    F -->|Ya| G["Isi email dan kata sandi, lalu tekan Masuk"]
    F -->|Tidak| R["Buka Daftar; isi nama, username, email, kata sandi, konfirmasi, dan persetujuan"]
    G --> I{"Form masuk valid?"}
    I -->|Tidak| G
    I -->|Ya| J{"Autentikasi berhasil?"}
    J -->|Tidak| K["Tampilkan pesan kesalahan"] --> G
    J -->|Ya| H
    R --> S{"Form daftar valid dan persetujuan dicentang?"}
    S -->|Tidak| R
    S -->|Ya| T{"Pendaftaran berhasil?"}
    T -->|Tidak| U["Tampilkan pesan kesalahan"] --> R
    T -->|Ya| V{"Sesi langsung tersedia?"}
    V -->|Ya| H
    V -->|Tidak| W["Konfirmasi email, lalu kembali masuk"] --> E
    H -->|Home| L([Beranda])
    H -->|Search| M([Cari])
    H -->|Create atau tombol tambah| N([Buat Postingan])
    H -->|Maps| O([Peta])
    H -->|Profile| P([Profil Saya])
```

## 2. Beranda, Detail Tempat, dan interaksi postingan

```mermaid
flowchart TD
    A([Beranda]) --> B["Muat timeline"]
    B --> C{"Timeline berhasil dimuat?"}
    C -->|Tidak| D["Tampilkan pesan gagal dan Coba lagi"] --> B
    C -->|Ya| E{"Ada postingan?"}
    E -->|Tidak| F["Tampilkan Belum ada postingan"] -->|Tarik untuk refresh| B
    E -->|Ya| G["Tampilkan kartu postingan"]
    G -->|Tarik untuk refresh| B
    G -->|Gulir mendekati akhir| H["Muat halaman berikutnya jika tersedia"] --> G
    A -->|Tekan lonceng| N([Notifikasi])
    G -->|Lihat Detail| I["Detail Tempat: galeri, cerita, kategori, fasilitas, dan komentar"]
    G -->|Tekan nama atau avatar| P([Profil Pengguna])
    I -->|Tekan nama atau avatar| P
    G -->|Tekan Navigasi| J([Navigasi ke Tempat])
    I -->|Tekan Navigasi| J
    G -->|Tekan suka| K{"Sudah memberi like?"}
    I -->|Tekan suka| K
    K -->|Ya| L["Cabut like"]
    K -->|Tidak| M["Tambahkan like"]
    L --> U{"Supabase berhasil menyimpan perubahan?"}
    M --> U
    U -->|Ya| V["Pertahankan status dan jumlah like terbaru"]
    U -->|Tidak| W["Kembalikan status sebelumnya dan tampilkan pesan gagal"]
    I -->|Kirim komentar| X{"Teks komentar tidak kosong?"}
    X -->|Ya| Y["Kirim dan simpan komentar ke server; tampilkan hasil atau pesan gagal"]
    X -->|Tidak| I
    G -->|Menu titik tiga| Q([Hapus atau Laporkan])
    I -->|Laporkan| Q
```

**Kondisi tambahan:** tautan pemosting tersedia jika postingan punya identitas pemilik. Komentar pengguna lain juga dimuat dari server; komentar sendiri dapat dihapus setelah konfirmasi. Penghapusan membutuhkan RPC yang belum didefinisikan dalam migrasi lokal; lihat [model data](data-model.md).

### Hapus atau laporkan postingan

```mermaid
flowchart TD
    A([Menu titik tiga di kartu]) --> B{"Postingan milik pengguna yang masuk?"}
    B -->|Ya| C["Pilih Hapus postingan; tampilkan konfirmasi"]
    C --> D{"Pengguna mengonfirmasi hapus?"}
    D -->|Tidak| Z([Kembali ke layar asal])
    D -->|Ya| E{"Penghapusan berhasil?"}
    E -->|Ya| F["Hapus kartu dari daftar dan tampilkan konfirmasi"] --> Z
    E -->|Tidak| G["Tampilkan pesan gagal"] --> Z
    B -->|Tidak| H["Pilih Laporkan; buka formulir laporan"]
    R([Tombol Laporkan di Detail Tempat]) --> H
    H --> I{"Minimal satu alasan sudah dipilih?"}
    I -->|Tidak| J["Tombol Kirim laporan nonaktif"] --> H
    I -->|Ya| K["Keterangan tambahan opsional; tekan Kirim laporan"]
    H -->|Tutup tanpa mengirim| Z
    K --> L["Tampilkan konfirmasi di aplikasi"] --> Z
```

**Batas implementasi:** formulir laporan menutup panel dan menampilkan konfirmasi, tetapi belum menulis laporan ke server.

## 3. Cari tempat atau pengguna

```mermaid
flowchart TD
    A([Tab Search]) --> B["Tampilkan Jelajahi dan kolom pencarian"]
    B --> C{"Sudah mengetik selain spasi?"}
    C -->|Tidak| D["Sembunyikan toggle dan tiga dropdown; tampilkan kartu Jelajahi kategori saat belum ada filter aktif"]
    D -->|Tekan kartu kategori atau fasilitas| E["Tampilkan hasil tempat sesuai kartu tanpa menampilkan dropdown"]
    D -->|Mulai mengetik| C
    C -->|Ya| F["Tampilkan pilihan Tempat dan Pengguna; mode awal Tempat"]
    F --> G{"Mode Pengguna dipilih?"}
    G -->|Tidak| H["Cari tempat; tampilkan dropdown Kategori, Fasilitas, dan Urutkan"]
    G -->|Ya| I["Sembunyikan dropdown; cari nama atau username dengan atau tanpa @"]
    H --> J{"Pencarian berhasil?"}
    I --> J
    J -->|Tidak| K["Tampilkan error dan Coba lagi"] --> G
    J -->|Ya| L{"Ada hasil?"}
    L -->|Tidak| M["Tampilkan Tidak ada hasil; pengguna dapat ubah kata kunci"] --> C
    L -->|Ya| N{"Sedang di mode Pengguna?"}
    N -->|Ya| O["Daftar akun: nama, username dan avatar"] -->|Tekan akun| P([Profil Pengguna])
    N -->|Tidak| Q["Daftar kartu tempat"]
    E --> Q
    Q -->|Lihat Detail| R([Detail Tempat])
    Q -->|Navigasi| S([Navigasi ke Tempat])
    Q -->|Tekan nama atau avatar| P
    F -->|Hapus seluruh teks| D
```

Saat semua teks dihapus, toggle dan dropdown hilang, mode kembali ke **Tempat**, dan filter tempat yang masih aktif dapat tetap menampilkan hasil. Tombol **Tutup pencarian** mengosongkan teks dan reset filter. Di mode Tempat, perubahan filter atau urutan memperbarui hasil.

## 4. Buat postingan

```mermaid
flowchart TD
    A([Tab Create atau tombol tambah]) --> B{"Pilih foto dari galeri?"}
    B -->|Ya| C["Buka galeri dan pilih foto"]
    B -->|Tidak| D{"Kamera tersedia dan diizinkan?"}
    D -->|Tidak| E["Tampilkan status kamera; perbaiki izin, coba lagi, atau pakai galeri"] --> B
    D -->|Ya| F["Ambil foto"]
    C --> G{"Foto berhasil didapat?"}
    F --> G
    G -->|Tidak| B
    G -->|Ya| H["Detail Postingan: nama tempat, cerita aksesibilitas, kategori, fasilitas, dan lokasi"]
    H -->|Opsional| I["Tambah atau hapus foto; maksimal tiga, foto pertama jadi sampul"] --> H
    H -->|Tekan Posting| J{"Nama, cerita, dan kategori valid?"}
    J -->|Tidak| K["Tampilkan validasi form"] --> H
    J -->|Ya| L{"Koordinat lokasi tersedia?"}
    L -->|Tidak| M["Tampilkan kendala lokasi; coba baca lokasi lagi"] --> H
    L -->|Ya| N["Unggah foto dan simpan postingan"]
    N --> O{"Berhasil dipublikasikan?"}
    O -->|Tidak| P["Tampilkan pesan gagal; form tetap terbuka"] --> H
    O -->|Ya| Q([Kembali ke Beranda; timeline dan profil dimuat ulang])
    H -->|Tekan kembali| R["Konfirmasi Tinggalkan postingan?"]
    R --> S{"Konfirmasi keluar dari form?"}
    S -->|Ya| T["Buang foto dan isian"] --> A
    S -->|Tidak| H
```

Fasilitas bisa dipilih lebih dari satu dan tidak wajib. Lokasi dibaca dari perangkat; pengguna dapat membuka pengaturan izin jika diperlukan.

## 5. Peta

```mermaid
flowchart TD
    A([Tab Maps]) --> B["Muat peta dan postingan"]
    B --> C{"Postingan berhasil dimuat?"}
    C -->|Tidak| D["Tampilkan pesan gagal dan Coba lagi"] --> B
    C -->|Ya| E{"Ada postingan berkoordinat?"}
    E -->|Tidak| F["Peta tetap tampil tanpa pin postingan"]
    E -->|Ya| G["Tampilkan pin; lokasi yang sama dikelompokkan"]
    G -->|Tekan pin| H["Buka popup kartu postingan"]
    H -->|Lihat Detail| I([Detail Tempat])
    H -->|Navigasi| J([Navigasi ke Tempat])
    H -->|Tekan pemosting| K([Profil Pengguna])
    H -->|Tutup popup| G
    A -->|Tekan Lokasi saya| L{"Lokasi perangkat tersedia?"}
    L -->|Ya| M["Pusatkan peta ke posisi pengguna"]
    L -->|Tidak| N["Coba baca lokasi lagi; tampilkan kendala jika gagal"]
```

Aksi suka dan menu pada popup mengikuti alur kartu di bagian 2. Izin lokasi pengguna tidak menentukan apakah pin tempat dapat ditampilkan.

## 6. Navigasi ke tempat

```mermaid
flowchart TD
    A([Tekan Navigasi dari postingan]) --> B{"Koordinat tujuan tersedia?"}
    B -->|Tidak| C["Tampilkan pesan Koordinat belum tersedia"] --> Z([Kembali ke layar asal])
    B -->|Ya| D["Buka halaman Navigasi dan tampilkan modal peringatan"]
    D --> E{"Pengguna menekan Mengerti sebelum 5 detik?"}
    E -->|Ya| F["Tutup modal langsung"]
    E -->|Tidak| G["Tutup otomatis setelah hitung mundur 5 detik"]
    F --> H["Minta izin dan baca lokasi perangkat"]
    G --> H
    H --> I{"Izin dan lokasi tersedia?"}
    I -->|Tidak| J["Tampilkan kendala; Coba baca lokasi lagi atau Buka pengaturan"] --> H
    I -->|Ya| K["Hitung rute jalan kaki dari lokasi sekarang"]
    K --> L{"Rute berhasil dihitung?"}
    L -->|Tidak| M["Tampilkan gagal dan Hitung ulang rute"] --> K
    L -->|Ya| N["Tampilkan rute, estimasi, jarak, kompas, dan petunjuk"]
    N -->|Ketuk atau geser panel| O["Beralih antara ringkas, minimal, dan daftar petunjuk"] --> N
    N -->|Ubah panduan suara atau arah peta| N
    N -->|Posisi berubah dan perlu hitung ulang| K
    N -->|Tekan kembali| Z
```

Isi modal: “Rute ini mengarahkan Anda ke fasilitas jalur disabilitas, namun kami tidak menjamin seluruh jalur perjalanan dari titik awal Anda sepenuhnya aksesibel. Harap tetap berhati-hati di jalan.” Tidak ada langkah konfirmasi bahwa seluruh rute aksesibel. Jika gambar peta gagal dimuat setelah rute tersedia, petunjuk teks tetap dapat digunakan.

## 7. Profil sendiri, profil publik, dan edit profil

```mermaid
flowchart TD
    A([Tab Profile]) --> C["Muat profil, statistik, badge, dan daftar postingan"]
    B([Tekan pemosting atau hasil pencarian pengguna]) --> C
    C --> D{"Data profil berhasil dimuat?"}
    D -->|Tidak| E["Tampilkan pesan gagal; Edit profil tidak aktif jika data belum tersedia"]
    D -->|Ya| F{"Foto profil tersedia?"}
    F -->|Ya| G["Tampilkan foto bulat"]
    F -->|Tidak| H["Tampilkan avatar inisial"]
    G --> I{"Ini profil sendiri?"}
    H --> I
    I -->|Ya| J["Tampilkan Edit profil dan menu hamburger"]
    I -->|Tidak| K["Tampilkan profil publik tanpa aksi edit"]
    J -->|Tekan thumbnail| L["Buka daftar postingan pengguna"] -->|Lihat Detail| M([Detail Tempat])
    K -->|Tekan thumbnail| L
    J -->|Buka hamburger| N([Menu Profil])
    J -->|Tekan Edit profil| O["Form Edit profil: nama lengkap, username, dan avatar"]
    O --> P{"Ingin mengganti foto?"}
    P -->|Tidak| T["Isi atau ubah nama dan username; tekan Simpan"]
    P -->|Ya| Q{"Pilih galeri?"}
    Q -->|Ya| R["Pilih foto dari galeri"]
    Q -->|Tidak| S["Buka kamera dan ambil foto"]
    R --> U{"Foto berhasil dipilih atau diambil?"}
    S --> U
    U -->|Tidak| O
    U -->|Ya| V["Geser dan zoom dalam bingkai bulat"]
    V --> W{"Tekan Gunakan foto dan crop berhasil?"}
    W -->|Ya| T
    W -->|Tidak| X["Kembali tanpa mengganti foto atau coba crop lagi"] --> O
    T --> Y{"Nama dan format username valid?"}
    Y -->|Tidak| O
    Y -->|Ya| Z{"Penyimpanan berhasil?"}
    Z -->|Tidak| AA["Tampilkan pesan, misalnya Username sudah dipakai"] --> O
    Z -->|Ya| C
```

Username memakai 3–30 huruf kecil, angka, atau garis bawah; titik hanya boleh di antara kelompok karakter tersebut. Username unik tanpa membedakan kapital. Edit foto bersifat opsional. Profil publik menampilkan nama, username, avatar, badge, dan postingan yang masih tayang, bukan email.

## 8. Menu profil, notifikasi, dan keluar akun

```mermaid
flowchart TD
    A([Menu hamburger dari Profil Saya]) -->|Notifikasi| C["Muat kotak masuk"]
    B([Lonceng Beranda]) --> C
    C --> D{"Notifikasi berhasil dimuat?"}
    D -->|Tidak| E["Tampilkan pesan gagal dan Coba lagi"] --> C
    D -->|Ya| F["Tandai notifikasi terbaca"]
    F --> G{"Ada notifikasi?"}
    G -->|Tidak| H["Tampilkan Belum ada notifikasi"]
    G -->|Ya| I{"Jenisnya notifikasi like?"}
    I -->|Ya| J["Tampilkan like yang digabung per postingan"] -->|Tekan baris| K([Daftar Postingan Saya])
    I -->|Tidak| L["Tampilkan pencapaian badge tanpa tautan"]
    A -->|Panduan Badge| M([Panduan Badge dan Progres])
    A -->|Perizinan Aplikasi| N["Buka pengaturan izin perangkat"]
    A -->|Bahasa| O["Pilih Bahasa Indonesia atau English"]
    A -->|Mode gelap| V["Aktifkan atau nonaktifkan mode gelap"]
    A -->|Aktivitas| W["Lihat postingan yang disukai atau komentar sendiri"]
    W -->|Hapus komentar sendiri| X["Konfirmasi lalu hapus komentar"]
    A -->|Tentang| P["Tampilkan informasi dan versi AksesKu"]
    A -->|Keluar| Q["Konfirmasi Keluar dari akun?"]
    Q --> R{"Pengguna mengonfirmasi keluar?"}
    R -->|Tidak| A
    R -->|Ya| S{"Berhasil keluar?"}
    S -->|Ya| T([Halaman Masuk])
    S -->|Tidak| U["Tampilkan pesan Gagal keluar. Coba lagi."]
```

Bahasa dan mode gelap disimpan di perangkat. Aktivitas dan penghapusan komentar bergantung pada RPC backend yang belum didefinisikan dalam migrasi lokal; lihat [model data](data-model.md).

## 9. Panduan Badge dan progres

```mermaid
flowchart TD
    A([Profil Saya → menu hamburger → Panduan Badge]) --> B["Tampilkan podium Perunggu, Perak, Emas dan contoh di samping username"]
    B --> C{"Total like profil tersedia?"}
    C -->|Tidak| D["Panduan tetap bisa dibaca; progres belum tersedia"]
    C -->|Ya| E{"Total like minimal 100?"}
    E -->|Ya| F["Emas — Teladan Membantu; level tertinggi, progres penuh"]
    E -->|Tidak| G{"Total like minimal 50?"}
    G -->|Ya| H["Perak — Rajin Membantu; progres menuju 100"]
    G -->|Tidak| I{"Total like minimal 25?"}
    I -->|Ya| J["Perunggu — Mulai Membantu; progres menuju 50"]
    I -->|Tidak| K["Belum ada badge; progres menuju 25"]
    F --> L["Tampilkan pesan motivasi untuk terus berkontribusi"]
    H --> L
    J --> L
    K --> L
```

Total like dihitung dari seluruh postingan pengguna yang masih tayang, bukan dari satu postingan. Hanya badge tertinggi yang sesuai dengan total saat ini yang tampil. Animasi sparkle mengikuti warna badge dan menghormati pengaturan perangkat untuk menonaktifkan animasi. Preview badge mode debug bukan bagian dari alur pengguna.
