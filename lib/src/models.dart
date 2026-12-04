part of '../main.dart';

// ============================================================================
// 1. MODEL DATA, ALGORITMA HAVERSINE, ROLLING TOKEN & DIGITAL SIGNATURE
// ============================================================================

enum UserRole {
  karyawan,
  admin,
}

enum JenisKehadiran {
  hadir,
  izin,
  sakit,
}

enum StatusVerifikasi {
  terverifikasi,
  menungguAdmin,
  ditolak,
}

class DataKaryawan {
  final String nip;
  final String namaLengkap;
  final String divisi;
  final String jabatan;
  final String tipeKaryawan; // 'Tetap' | 'Kontrak'

  const DataKaryawan({
    required this.nip,
    required this.namaLengkap,
    required this.divisi,
    required this.jabatan,
    this.tipeKaryawan = 'Tetap',
  });
}

class UserSession {
  final String id;
  final String nipOrUsername;
  final String namaLengkap;
  final String divisiAtauJabatan;
  final UserRole role;
  final String accessToken;

  const UserSession({
    required this.id,
    required this.nipOrUsername,
    required this.namaLengkap,
    required this.divisiAtauJabatan,
    required this.role,
    this.accessToken = '',
  });
}

class LiveGpsLocation {
  final String idLaporan;
  final String nip;
  final String namaKaryawan;
  final String divisi;
  final double latitude;
  final double longitude;
  final double? akurasiMeter;
  final DateTime updatedAt;

  const LiveGpsLocation({
    required this.idLaporan,
    required this.nip,
    required this.namaKaryawan,
    required this.divisi,
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    this.akurasiMeter,
  });
}

class JadwalKerjaShift {
  final String id;
  final String namaKegiatan;
  final String kategori;
  final String lokasi;
  final DateTime tanggal;
  final TimeOfDay jamMulai;
  final TimeOfDay jamSelesai;
  final double latitude;
  final double longitude;
  final double radiusMeter;
  final String kodeQrBasis;
  final bool sesiDibuka;
  final bool spotCheckAktif;
  final String topikVoting;
  final Map<String, String> suaraVoting; // nip -> 'Setuju' | 'Revisi'

  const JadwalKerjaShift({
    required this.id,
    required this.namaKegiatan,
    required this.kategori,
    required this.lokasi,
    required this.tanggal,
    required this.jamMulai,
    required this.jamSelesai,
    required this.latitude,
    required this.longitude,
    this.radiusMeter = 50.0,
    required this.kodeQrBasis,
    this.sesiDibuka = true,
    this.spotCheckAktif = false,
    required this.topikVoting,
    this.suaraVoting = const <String, String>{},
  });

  JadwalKerjaShift copyWith({
    bool? sesiDibuka,
    bool? spotCheckAktif,
    Map<String, String>? suaraVoting,
  }) {
    return JadwalKerjaShift(
      id: id,
      namaKegiatan: namaKegiatan,
      kategori: kategori,
      lokasi: lokasi,
      tanggal: tanggal,
      jamMulai: jamMulai,
      jamSelesai: jamSelesai,
      latitude: latitude,
      longitude: longitude,
      radiusMeter: radiusMeter,
      kodeQrBasis: kodeQrBasis,
      sesiDibuka: sesiDibuka ?? this.sesiDibuka,
      spotCheckAktif: spotCheckAktif ?? this.spotCheckAktif,
      topikVoting: topikVoting,
      suaraVoting: suaraVoting ?? this.suaraVoting,
    );
  }
}

class LaporanPresensi {
  final String idLaporan;
  final String idJadwal;
  final String namaKegiatan;
  final String lokasiKantor;
  final String nip;
  final String namaKaryawan;
  final String divisi;
  final JenisKehadiran jenis;
  final StatusVerifikasi statusVerifikasi;
  final String metode;
  final DateTime waktuMasuk;
  final DateTime? waktuKeluar;
  final double latitudeUser;
  final double longitudeUser;
  final double jarakMeter;
  final double batasRadiusMeter;
  final String catatan;
  final String kodeVerifikasi; // Digital Signature Anti-Edit (VER-XXXX-XXXX)
  final String? laporanKinerja;
  final String? pilihanVoting;
  final bool lolosSpotCheck;
  final bool adaAnomaliGps;

  const LaporanPresensi({
    required this.idLaporan,
    required this.idJadwal,
    required this.namaKegiatan,
    required this.lokasiKantor,
    required this.nip,
    required this.namaKaryawan,
    required this.divisi,
    required this.jenis,
    required this.statusVerifikasi,
    required this.metode,
    required this.waktuMasuk,
    this.waktuKeluar,
    required this.latitudeUser,
    required this.longitudeUser,
    required this.jarakMeter,
    required this.batasRadiusMeter,
    required this.catatan,
    required this.kodeVerifikasi,
    this.laporanKinerja,
    this.pilihanVoting,
    this.lolosSpotCheck = false,
    this.adaAnomaliGps = false,
  });

  int get poinDisiplin {
    if (statusVerifikasi == StatusVerifikasi.ditolak) {
      return 0;
    }
    if (jenis != JenisKehadiran.hadir) {
      return 2;
    }
    int p = 10;
    if (lolosSpotCheck) {
      p += 5;
    }
    if (waktuKeluar != null &&
        laporanKinerja != null &&
        laporanKinerja!.isNotEmpty) {
      p += 5;
    }
    if (adaAnomaliGps) {
      p -= 5;
    }
    return p;
  }

  LaporanPresensi copyWith({
    DateTime? waktuKeluar,
    StatusVerifikasi? statusVerifikasi,
    String? laporanKinerja,
    String? pilihanVoting,
    bool? lolosSpotCheck,
  }) {
    return LaporanPresensi(
      idLaporan: idLaporan,
      idJadwal: idJadwal,
      namaKegiatan: namaKegiatan,
      lokasiKantor: lokasiKantor,
      nip: nip,
      namaKaryawan: namaKaryawan,
      divisi: divisi,
      jenis: jenis,
      statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
      metode: metode,
      waktuMasuk: waktuMasuk,
      waktuKeluar: waktuKeluar ?? this.waktuKeluar,
      latitudeUser: latitudeUser,
      longitudeUser: longitudeUser,
      jarakMeter: jarakMeter,
      batasRadiusMeter: batasRadiusMeter,
      catatan: catatan,
      kodeVerifikasi: kodeVerifikasi,
      laporanKinerja: laporanKinerja ?? this.laporanKinerja,
      pilihanVoting: pilihanVoting ?? this.pilihanVoting,
      lolosSpotCheck: lolosSpotCheck ?? this.lolosSpotCheck,
      adaAnomaliGps: adaAnomaliGps,
    );
  }
}

class GpsUtils {
  static const double _earthRadius = 6371000.0;

  static double hitungJarakMeter({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final double dLat = _rad(lat2 - lat1);
    final double dLon = _rad(lon2 - lon1);
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadius * c;
  }

  static Map<String, double> hitungKoordinatOffset({
    required double centerLat,
    required double centerLng,
    required double jarakMeter,
    double sudutDerajat = 45.0,
  }) {
    final double d = jarakMeter / _earthRadius;
    final double b = _rad(sudutDerajat);
    final double lat1 = _rad(centerLat);
    final double lon1 = _rad(centerLng);

    final double lat2 = math.asin(
      math.sin(lat1) * math.cos(d) + math.cos(lat1) * math.sin(d) * math.cos(b),
    );
    final double lon2 = lon1 +
        math.atan2(
          math.sin(b) * math.sin(d) * math.cos(lat1),
          math.cos(d) - math.sin(lat1) * math.sin(lat2),
        );

    return <String, double>{
      'lat': _deg(lat2),
      'lng': _deg(lon2),
    };
  }

  // Generator Rolling QR Token (Berubah Otomatis Setiap 30 Detik)
  static String generateRollingToken(String kodeBasis, DateTime waktu) {
    final int slot30Detik = waktu.millisecondsSinceEpoch ~/ 30000;
    final int rawHash = _fnv1a32('$kodeBasis|$slot30Detik');
    final String pin4 = (rawHash % 10000).toString().padLeft(4, '0');
    return '$kodeBasis-$pin4';
  }

  static int sisaDetikRollingToken(DateTime waktu) {
    final int detik = (waktu.millisecondsSinceEpoch ~/ 1000) % 30;
    return 30 - detik;
  }

  // Generator Tanda Tangan Digital Bukti Presensi (FNV-1a 32-bit)
  static String generateKodeVerifikasi({
    required String idLaporan,
    required String nip,
    required String idJadwal,
    required DateTime waktuMasuk,
    required double jarakMeter,
  }) {
    final String payload =
        '$idLaporan|$nip|$idJadwal|${waktuMasuk.millisecondsSinceEpoch}|${jarakMeter.toStringAsFixed(1)}';
    final int hash32 = _fnv1a32(payload);
    final String hex = hash32.toRadixString(16).toUpperCase().padLeft(8, '0');
    return 'VER-${hex.substring(0, 4)}-${hex.substring(4, 8)}';
  }

  static int _fnv1a32(String input) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  static double _rad(double d) => d * (math.pi / 180.0);
  static double _deg(double r) => r * (180.0 / math.pi);

  static String formatTanggal(DateTime dt) {
    const List<String> bulan = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final String d = dt.day.toString().padLeft(2, '0');
    return '$d ${bulan[dt.month - 1]} ${dt.year}';
  }

  static String formatJam(TimeOfDay tod) {
    final String hh = tod.hour.toString().padLeft(2, '0');
    final String mm = tod.minute.toString().padLeft(2, '0');
    return '$hh:$mm WIB';
  }

  static String formatWaktuLengkap(DateTime dt) {
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    final String ss = dt.second.toString().padLeft(2, '0');
    return '${formatTanggal(dt)}, $hh:$mm:$ss WIB';
  }

  static String formatJamSingkat(DateTime dt) {
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static int toMinutes(TimeOfDay tod) => tod.hour * 60 + tod.minute;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
