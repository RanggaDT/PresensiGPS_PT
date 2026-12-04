# PresensiGPS Enterprise

Aplikasi mobile presensi karyawan berbasis lokasi dan QR dinamis untuk **PT Nusantara Karya Digital** — Proyek **MPPL Informatika UBSI**.

## Fitur Utama

1. **Dynamic Rolling QR Token (30 Detik)** — Mencegah penyalahgunaan *screenshot* kode QR saat presensi.
2. **Smart Geofencing & Spot-Check Ping** — Validasi radius lokasi kantor (50m) dan uji petik lokasi berkala selama jam kerja.
3. **Deteksi Anomali Lokasi (Anti-Fake GPS)** — Analisis kecepatan perpindahan koordinat untuk mendeteksi manipulasi GPS.
4. **Check-Out & Laporan Kinerja** — Check-out wajib disertai laporan kinerja singkat dan fitur voting kuorum rapat.
5. **Tanda Tangan Digital & Audit Bukti** — Bukti presensi dengan hash FNV-1a 32-bit serta menu audit untuk admin/HRD.
6. **Manajemen Karyawan & Laporan** — Pengelolaan data karyawan, riwayat presensi, pratinjau cetak laporan resmi, dan ekspor CSV.

## Teknologi yang Digunakan

- **Frontend:** Flutter (Dart SDK `>=3.0.0 <4.0.0`)
- **Backend & Database:** Supabase (PostgreSQL, Supabase Auth, Row Level Security)
- **Package Utama:**
  - `supabase_flutter` (`^2.18.3`)
  - `geolocator` (`^13.0.2`)
  - `cupertino_icons` (`^1.0.6`)

## Struktur Direktori

```text
lib/
├── main.dart               # Entry point & inisialisasi Supabase
├── api_service.dart        # Layanan API & query Supabase
├── supabase_config.dart    # Konfigurasi URL & publishable key Supabase
├── office_scene.dart       # Komponen visual area kantor
├── office_monitor_view.dart
└── src/                    # Modul UI & controller (karyawan & admin)
supabase/
├── SETUP.md                # Panduan setup Auth, RLS, dan migrasi database
└── migrations/
    └── 20261203000000_attendance_rls.sql
```

## Cara Menjalankan Project

### 1. Prasyarat
- Flutter SDK terpasang (`flutter doctor` tidak ada error)
- Android Studio / VS Code + Emulator atau perangkat Android fisik (untuk fitur GPS)

### 2. Clone & Install Dependencies
```bash
git clone https://github.com/USERNAME/NAMA_REPO.git
cd PresensiGPS_PT
flutter pub get
```

### 3. Jalankan Aplikasi
```bash
flutter run
```

> **Catatan Backend (Opsional):**
> Secara default, aplikasi terhubung ke project Supabase kelompok melalui [lib/supabase_config.dart](lib/supabase_config.dart). Jika ingin menggunakan instance Supabase sendiri, jalankan migrasi SQL di [supabase/migrations/20261203000000_attendance_rls.sql](supabase/migrations/20261203000000_attendance_rls.sql) sesuai panduan [supabase/SETUP.md](supabase/SETUP.md), lalu jalankan:
> ```bash
> flutter run --dart-define=SUPABASE_URL=URL_PROJECT_ANDA --dart-define=SUPABASE_PUBLISHABLE_KEY=KEY_ANDA
> ```

### 4. Login Aplikasi
- Masukkan **NIP / Username** (contoh: `admin01` atau NIP karyawan) beserta password akun yang terdaftar di Supabase Auth.
- Sistem otomatis mengubah input tanpa `@` menjadi `<identifier>@presensigps.invalid`. Hubungi admin kelompok untuk mendapatkan kredensial akun testing.

## Anggota Kelompok

| No | Nama | NIM | Peran / Tugas |
|----|------|-----|---------------|
| 1  | Rangga Davandri Tauhid | ... | ... |
| 2  | ... | ... | ... |
| 3  | ... | ... | ... |
