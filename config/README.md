# Konfigurasi lokal

Salin `dev.example.json` menjadi `dev.json`, lalu isi:

- `SUPABASE_URL` — Project URL dari Supabase Dashboard → Project Settings → API.
- `SUPABASE_ANON_KEY` — anon/public key dari halaman yang sama.

Jalankan aplikasi dengan file tersebut:

```bash
flutter run --dart-define-from-file=config/dev.json
```

`dev.json` sudah di-ignore oleh Git. Jangan commit kunci atau URL project
pribadi. Kunci `service_role` tidak boleh dipakai di aplikasi mobile.
