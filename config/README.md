# Konfigurasi lokal

Untuk fitur profil publik, terapkan migrasi
`supabase/migrations/20261125000000_public_profiles.sql` di project Supabase
tujuan sebelum menjalankan aplikasi baru. Migrasi mengisi username akun lama,
membuat direktori pencarian, serta bucket avatar publik dengan akses unggah
dan hapus terbatas ke folder pengguna sendiri. Username lama yang tidak valid
atau duplikat mendapat handle `user_…` yang bisa diganti lewat Edit profil.

Salin `dev.example.json` menjadi `dev.json`, lalu isi:

- `SUPABASE_URL` — Project URL dari Supabase Dashboard → Project Settings → API.
- `SUPABASE_ANON_KEY` — anon/public key dari halaman yang sama.

Jalankan aplikasi dengan file tersebut:

```bash
flutter run --dart-define-from-file=config/dev.json
```

`dev.json` sudah di-ignore oleh Git. Jangan commit kunci atau URL project
pribadi. Kunci `service_role` tidak boleh dipakai di aplikasi mobile.

Kalau aplikasi menampilkan **"Supabase belum dikonfigurasi."**, biasanya karena
dijalankan tanpa flag di atas (mis. menekan Run di IDE tanpa mengisi run args).
Tambahkan `--dart-define-from-file=config/dev.json` ke run configuration:

- VS Code: sudah ada di `.vscode/launch.json`, pilih **Rangkul (Supabase dev)**.
- Android Studio: Run → Edit Configurations → *Additional run args*.

Kalau Logcat menampilkan `Failed host lookup` untuk domain Supabase, cek DNS
dari emulator dengan `adb shell ping -c 1 google.com`. Jika hasilnya
`unknown host` tetapi domain bisa dibuka di Windows, lakukan **Cold Boot Now**
dari Device Manager Android Studio, tanpa **Wipe Data**. Jalankan ulang
aplikasi setelah emulator selesai boot.

Jika masih gagal, tutup AVD lalu jalankan dari PowerShell dengan DNS eksplisit
(ganti `<nama-avd>` dengan nama dari Device Manager):

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd "<nama-avd>" -no-snapshot-load -dns-server "8.8.8.8,1.1.1.1"
```
