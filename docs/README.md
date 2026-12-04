# Dokumentasi AksesKu

Dokumentasi aplikasi Flutter untuk menemukan dan berbagi informasi aksesibilitas
tempat. Ringkasan kondisi berikut diselaraskan dengan kode dan migrasi yang
tersedia di repositori, bukan hasil audit deployment Supabase.

| Dokumen | Isi |
|---|---|
| [Produk](about.md) | Fitur, batasan, dan istilah |
| [Layar](screens.md) | Navigasi dan perilaku layar |
| [Panduan userflow](panduan-userflow.md) | Diagram alur dan cabang kegagalan |
| [Arsitektur](architecture.md) | Stack, struktur, konfigurasi, dan pengujian |
| [Model data](data-model.md) | Tabel, RPC, migrasi, dan batasan backend |
| [Design system](design-system.md) | Token dan pola visual |
| [Aksesibilitas](accessibility.md) | Target dan checklist pengujian |
| [Roadmap](roadmap.md) | Pekerjaan lanjutan dan risiko |

Untuk menjalankan aplikasi, lihat [konfigurasi lokal](../config/README.md).
Kode `lib/`, `pubspec.yaml`, dan migrasi `supabase/migrations/` adalah acuan
implementasi; jika berbeda dari dokumen, periksa kode dan perbarui dokumen.
Checklist dan roadmap adalah target, bukan bukti fitur sudah diuji.

> Database dapat digunakan bersama proyek lain. Koordinasikan perubahan skema,
> RLS, storage, dan migrasi dengan pemilik database sebelum menerapkannya.
> Jangan mengubah proyek atau repository pihak lain tanpa izin.
