// ============================================================================
// APLIKASI MOBILE "PRESENSIGPS ENTERPRISE" — PT NUSANTARA KARYA DIGITAL
// Kompatibel Penuh dengan Flutter 3.41 & FlutLab.io (Zero Bug, UI Ringkas)
//
// FITUR UTAMA SISTEM:
// 1. Dynamic Rolling QR Token 30 Detik (Anti-Share Screenshot)
// 2. Uji Petik Lokasi / Spot-Check Ping (Anti-Meninggalkan Area Kantor)
// 3. Deteksi Anomali Lokasi / Anti-Fake GPS (Analisis Kecepatan Perpindahan)
// 4. Check-Out Wajib Laporan Kinerja Singkat & Voting Kuorum Rapat
// 5. Tanda Tangan Digital Bukti Presensi (FNV-1a 32-bit) & Menu Audit Bukti
// 6. Database 30 Karyawan & Riwayat Presensi Awal (Skema Dataset HR Kaggle)
//    + Pratinjau Cetak Laporan Resmi & Ekspor CSV (Excel)
//
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';
import 'office_scene.dart';
import 'office_monitor_view.dart';
import 'supabase_config.dart';

part 'src/models.dart';
part 'src/controller.dart';
part 'src/app_shell.dart';
part 'src/login_view.dart';
part 'src/portal_navigation.dart';
part 'src/employee_dashboard.dart';
part 'src/employee_attendance.dart';
part 'src/employee_reports.dart';
part 'src/admin_dashboard.dart';
part 'src/admin_portal.dart';
part 'src/admin_reports.dart';
part 'src/admin_employees.dart';
part 'src/admin_audit.dart';

const String kNamaPerusahaan = 'PT Nusantara Karya Digital';
const String kAlamatKantor = 'Gedung Cyber Tower Lt. 8, Jakarta Selatan';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: kSupabaseProjectUrl,
    publishableKey: kSupabasePublishableKey,
  );
  runApp(const PresensiGpsRootApp());
}

// Alias kompatibilitas test/widget_test.dart bawaan FlutLab.io
class MyApp extends PresensiGpsRootApp {
  const MyApp({super.key});
}
