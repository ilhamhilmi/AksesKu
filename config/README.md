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
- `GOOGLE_WEB_CLIENT_ID` — OAuth 2.0 Client ID jenis **Web application** dari
  Google Cloud. Dipakai sebagai `serverClientId` login Google native Android
  (jangan isi Android Client ID di sini).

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

## Moderasi Gemini

Siapkan `GEMINI_API_KEY` dan `GEMINI_MODEL` di **Edge Function Secrets**
project Supabase tujuan. Gunakan `GEMINI_MODEL=gemini-3.6-flash`, yang
sudah diuji dengan output JSON terstruktur untuk alur moderasi ini. Jangan
masukkan secret Gemini ke konfigurasi Flutter.

Deploy `place-moderation`, terapkan migrasi
`20261224000000_place_moderation.sql`, lalu gunakan build Flutter baru.
Migrasi menutup RPC pembuatan langsung untuk aplikasi versi lama.

```bash
supabase functions deploy place-moderation --remote=<project-ref> --use-api --no-verify-jwt
```

Edge Function tetap memvalidasi access token ke Supabase Auth pada setiap
permintaan. Uji perubahan ini pada project pengembangan sebelum rollout.

## Login Google (OAuth)

Terapkan migrasi `20261226000000_oauth_profile.sql` agar akun OAuth otomatis
punya profil.

1. Di Google Cloud Console, buat OAuth 2.0 Client ID jenis **Web application**
   dan tambahkan Authorized redirect URI:
   `https://<project-ref>.supabase.co/auth/v1/callback`.
2. Di Supabase Dashboard -> Authentication -> Providers -> Google, aktifkan
   provider lalu isi Client ID dan Client Secret dari langkah 1.
3. Di Authentication -> URL Configuration, isi Site URL dan tambahkan Redirect
   URLs:
   - `io.supabase.aksesku://login-callback/` (Android/iOS)
   - origin web yang dipakai, mis. `http://localhost:8080` dan domain produksi.

Skema `io.supabase.aksesku` sudah terdaftar di `AndroidManifest.xml` dan
`ios/Runner/Info.plist`. Kalau skema diubah, ubah juga `oauthRedirectUrl` di
`lib/features/auth/google_sign_in_button.dart`.
