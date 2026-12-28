# PresensiGPS

Aplikasi Flutter untuk pencatatan presensi karyawan berbasis GPS dan backend Supabase. Project ini dibuat untuk PT Nusantara Karya Digital sebagai proyek MPPL Informatika UBSI.

## Fitur

- Presensi masuk menggunakan GPS, atau menggunakan token QR bergulir yang berubah setiap 30 detik. Radius presensi diatur per jadwal (default 50 meter).
- Pemeriksaan lokasi berkala (*spot-check*) dan penandaan anomali berdasarkan kecepatan perpindahan GPS.
- Check-out dengan laporan kinerja dan pilihan voting.
- Pengajuan izin atau sakit dan verifikasi oleh admin.
- Panel admin untuk memantau presensi, mengelola jadwal dan data karyawan, melihat laporan, serta memeriksa bukti presensi dengan kode verifikasi.
- Impor data karyawan dari CSV dan salin rekap presensi sebagai CSV untuk dibuka di Excel.
- Berbagi lokasi langsung secara opsional dengan persetujuan karyawan.

> **Catatan QR:** Aplikasi menampilkan token bergulir dan menyediakan kolom untuk memasukkan token; aplikasi ini tidak menggunakan pemindai kamera QR.

## Teknologi

- Flutter dan Dart (`>=3.0.0 <4.0.0`)
- Supabase: PostgreSQL, Supabase Auth, Row Level Security, dan fungsi database
- `supabase_flutter`, `geolocator`, dan `cupertino_icons`

## Menjalankan aplikasi

### Prasyarat

- Flutter SDK dan Android Studio atau VS Code
- Emulator atau perangkat Android dengan layanan lokasi untuk menguji presensi GPS
- Akses ke project Supabase yang sudah dikonfigurasi

### Instalasi

```bash
git clone https://github.com/RanggaDT/PresensiGPS_PT.git
cd PresensiGPS_PT
flutter pub get
flutter run
```

Secara default, aplikasi memakai konfigurasi Supabase di `lib/supabase_config.dart`. Untuk memakai project Supabase sendiri, jalankan migrasi sesuai [panduan setup Supabase](supabase/SETUP.md), lalu berikan URL project dan publishable key melalui `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Jangan memasukkan `service_role` key ke dalam aplikasi Flutter. Akun untuk login harus dibuat di Supabase Auth dan ditautkan ke profil pada tabel `karyawan`. Karyawan login menggunakan NIP dan password akun Auth; panduan setup menjelaskan langkah penautan akun. Untuk menjalankan backend sendiri, terapkan migrasi `supabase/migrations/20261203000000_attendance_rls.sql` terlebih dahulu.

## Struktur project

```text
lib/
├── main.dart                 # Inisialisasi Supabase dan entry point aplikasi
├── api_service.dart          # Komunikasi dengan Supabase
├── supabase_config.dart      # Konfigurasi Supabase
├── office_scene.dart         # Visualisasi area kantor
├── office_monitor_view.dart  # Pemantauan lokasi pada panel admin
└── src/                      # Model, controller, dan tampilan karyawan/admin
supabase/
├── SETUP.md                  # Panduan menyiapkan Supabase dan akun
└── migrations/               # Skema, fungsi, dan kebijakan RLS
test/
└── widget_test.dart          # Widget test
```

## Pengujian

```bash
flutter test
flutter analyze
```
