part of '../main.dart';

// ============================================================================
// 2 & 3. CONTROLLER STATE & INTEGRASI API FASTAPI + SUPABASE (TANPA DUMMY)
// ============================================================================

class PresensiController extends ChangeNotifier {
  UserSession? _currentUser;
  StreamSubscription<Position>? _liveLocationSubscription;
  Timer? _liveLocationHeartbeatTimer;
  bool _berbagiLokasiAktif = false;
  bool _memulaiBerbagiLokasi = false;
  bool _mengambilPosisiLive = false;
  bool _appForeground = true;
  int _liveLocationGeneration = 0;
  String? _idLaporanLokasiAktif;
  String? _liveLocationError;
  DateTime? _waktuKirimGpsTerakhir;

  bool _gpsAktif = false;
  bool _sedangMendeteksiGps = false;
  double? _userLat;
  double? _userLng;
  double? _akurasiMeter;
  String? _gpsError;

  bool _anomaliFakeGpsTerdeteksi = false;
  double _kecepatanPerpindahanMps = 0.0;
  DateTime? _waktuSampelGpsTerakhir;
  double? _lastLat;
  double? _lastLng;

  List<DataKaryawan> _databaseKaryawan = <DataKaryawan>[];
  List<JadwalKerjaShift> _daftarJadwal = <JadwalKerjaShift>[];
  List<LaporanPresensi> _daftarLaporan = <LaporanPresensi>[];
  List<LiveGpsLocation> _liveGpsLocations = <LiveGpsLocation>[];
  String _selectedJadwalId = 'SHF-01';

  // Getters
  UserSession? get currentUser => _currentUser;
  bool get berbagiLokasiAktif => _berbagiLokasiAktif;
  bool get memulaiBerbagiLokasi => _memulaiBerbagiLokasi;
  String? get idLaporanLokasiAktif => _idLaporanLokasiAktif;
  String? get liveLocationError => _liveLocationError;
  List<LiveGpsLocation> get liveGpsLocations =>
      List<LiveGpsLocation>.unmodifiable(_liveGpsLocations);
  bool get liveLocationDidukung => _currentUser?.accessToken.isNotEmpty == true;
  bool get gpsAktif => _gpsAktif;
  bool get sedangMendeteksiGps => _sedangMendeteksiGps;
  double? get userLat => _userLat;
  double? get userLng => _userLng;
  double? get akurasiMeter => _akurasiMeter;
  String? get gpsError => _gpsError;
  bool get anomaliFakeGpsTerdeteksi => _anomaliFakeGpsTerdeteksi;
  double get kecepatanPerpindahanMps => _kecepatanPerpindahanMps;

  void setAppForeground(bool isForeground) {
    _appForeground = isForeground;
    if (!isForeground && (_berbagiLokasiAktif || _memulaiBerbagiLokasi)) {
      unawaited(hentikanBerbagiLokasi());
    }
  }

  List<DataKaryawan> get databaseKaryawan =>
      List<DataKaryawan>.unmodifiable(_databaseKaryawan);
  List<JadwalKerjaShift> get daftarJadwal =>
      List<JadwalKerjaShift>.unmodifiable(_daftarJadwal);
  List<LaporanPresensi> get daftarLaporan =>
      List<LaporanPresensi>.unmodifiable(_daftarLaporan);

  JadwalKerjaShift get selectedJadwal {
    for (final JadwalKerjaShift a in _daftarJadwal) {
      if (a.id == _selectedJadwalId) {
        return a;
      }
    }
    if (_daftarJadwal.isNotEmpty) {
      return _daftarJadwal.first;
    }
    return JadwalKerjaShift(
      id: 'SHF-00',
      namaKegiatan: 'Belum Ada Jadwal',
      kategori: '-',
      lokasi: kAlamatKantor,
      tanggal: DateTime.now(),
      jamMulai: const TimeOfDay(hour: 8, minute: 0),
      jamSelesai: const TimeOfDay(hour: 17, minute: 0),
      latitude: -6.229728,
      longitude: 106.829540,
      kodeQrBasis: 'QR-00',
      topikVoting: '-',
    );
  }

  String tokenQrAktifUntukJadwal(JadwalKerjaShift a) =>
      GpsUtils.generateRollingToken(a.kodeQrBasis, DateTime.now());

  Map<String, double> get koordinatUserSaatIni {
    final JadwalKerjaShift a = selectedJadwal;
    return <String, double>{
      'lat': _userLat ?? a.latitude,
      'lng': _userLng ?? a.longitude,
    };
  }

  double get jarakTerdeteksiMeter {
    if (!_gpsAktif || _userLat == null || _userLng == null) {
      return 0.0;
    }
    final JadwalKerjaShift a = selectedJadwal;
    return GpsUtils.hitungJarakMeter(
      lat1: a.latitude,
      lon1: a.longitude,
      lat2: _userLat!,
      lon2: _userLng!,
    );
  }

  bool get dalamRadiusValid {
    if (!_gpsAktif || _userLat == null || _userLng == null) {
      return false;
    }
    return jarakTerdeteksiMeter <= selectedJadwal.radiusMeter;
  }

  LaporanPresensi? laporanUserUntukJadwal(String idJadwal) {
    if (_currentUser == null) {
      return null;
    }
    for (final LaporanPresensi l in _daftarLaporan) {
      if (l.idJadwal == idJadwal && l.nip == _currentUser!.nipOrUsername) {
        return l;
      }
    }
    return null;
  }

  LaporanPresensi? get laporanUserPadaJadwalTerpilih =>
      laporanUserUntukJadwal(selectedJadwal.id);

  List<LaporanPresensi> get riwayatLaporanUserLogin {
    if (_currentUser == null) {
      return <LaporanPresensi>[];
    }
    return _daftarLaporan
        .where((LaporanPresensi l) => l.nip == _currentUser!.nipOrUsername)
        .toList();
  }

  int get totalPoinUserLogin {
    int total = 0;
    for (final LaporanPresensi l in riwayatLaporanUserLogin) {
      total += l.poinDisiplin;
    }
    return total;
  }

  TimeOfDay _parseTime(String hhmm) {
    final List<String> p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  JadwalKerjaShift _jadwalFromJson(Map<String, dynamic> m) {
    final Map<String, String> votes = <String, String>{};
    if (m['suara_voting'] is Map) {
      (m['suara_voting'] as Map).forEach((dynamic k, dynamic v) {
        votes[k.toString()] = v.toString();
      });
    }
    return JadwalKerjaShift(
      id: m['id'].toString(),
      namaKegiatan: m['nama_kegiatan'].toString(),
      kategori: m['kategori'].toString(),
      lokasi: m['lokasi'].toString(),
      tanggal: DateTime.parse(m['tanggal'].toString()),
      jamMulai: _parseTime(m['jam_mulai'].toString()),
      jamSelesai: _parseTime(m['jam_selesai'].toString()),
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      radiusMeter: (m['radius_meter'] as num).toDouble(),
      kodeQrBasis: (m['kode_qr_basis'] ?? 'QR-NKD-01').toString(),
      sesiDibuka: m['sesi_dibuka'] == true,
      spotCheckAktif: m['spot_check_aktif'] == true,
      topikVoting: m['topik_voting'].toString(),
      suaraVoting: votes,
    );
  }

  LaporanPresensi _laporanFromJson(Map<String, dynamic> m) {
    final String jStr = m['jenis'].toString();
    final JenisKehadiran jenis = jStr == 'sakit'
        ? JenisKehadiran.sakit
        : (jStr == 'izin' ? JenisKehadiran.izin : JenisKehadiran.hadir);

    final String sStr = m['status_verifikasi'].toString();
    final StatusVerifikasi status = sStr == 'ditolak'
        ? StatusVerifikasi.ditolak
        : (sStr == 'menungguAdmin'
            ? StatusVerifikasi.menungguAdmin
            : StatusVerifikasi.terverifikasi);

    return LaporanPresensi(
      idLaporan: m['id_laporan'].toString(),
      idJadwal: m['id_jadwal'].toString(),
      namaKegiatan: (m['nama_kegiatan'] ?? '-').toString(),
      lokasiKantor: (m['lokasi_kantor'] ?? '-').toString(),
      nip: m['nip'].toString(),
      namaKaryawan: (m['nama_karyawan'] ?? m['nip']).toString(),
      divisi: (m['divisi'] ?? 'Umum').toString(),
      jenis: jenis,
      statusVerifikasi: status,
      metode: m['metode'].toString(),
      waktuMasuk: DateTime.parse(m['waktu_masuk'].toString()).toLocal(),
      waktuKeluar: m['waktu_keluar'] == null
          ? null
          : DateTime.parse(m['waktu_keluar'].toString()).toLocal(),
      latitudeUser: (m['latitude_user'] as num).toDouble(),
      longitudeUser: (m['longitude_user'] as num).toDouble(),
      jarakMeter: (m['jarak_meter'] as num).toDouble(),
      batasRadiusMeter: (m['batas_radius_meter'] as num).toDouble(),
      catatan: m['catatan'].toString(),
      kodeVerifikasi: m['kode_verifikasi'].toString(),
      laporanKinerja: m['laporan_kinerja']?.toString(),
      pilihanVoting: m['pilihan_voting']?.toString(),
      lolosSpotCheck: m['lolos_spot_check'] == true,
      adaAnomaliGps: m['ada_anomali_gps'] == true,
    );
  }

  String _cleanErr(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> restoreSession() async {
    try {
      final Map<String, dynamic>? data = await ApiService.currentUserProfile();
      if (data == null) return;
      _currentUser = UserSession(
        id: data['id'].toString(),
        nipOrUsername: data['nip_or_username'].toString(),
        namaLengkap: data['nama_lengkap'].toString(),
        divisiAtauJabatan: data['divisi_atau_jabatan'].toString(),
        role: data['role'] == 'admin' ? UserRole.admin : UserRole.karyawan,
        accessToken: (data['access_token'] ?? '').toString(),
      );
      await refreshData();
    } catch (e) {
      _liveLocationError = _cleanErr(e);
      notifyListeners();
    }
  }

  Future<void> refreshData() async {
    final List<dynamic> rawJadwal = await ApiService.getJadwal();
    _daftarJadwal = rawJadwal
        .map(
            (dynamic e) => _jadwalFromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (_daftarJadwal.isNotEmpty &&
        !_daftarJadwal.any((JadwalKerjaShift j) => j.id == _selectedJadwalId)) {
      _selectedJadwalId = _daftarJadwal.first.id;
    }

    final String? nipFilter = _currentUser?.role == UserRole.karyawan
        ? _currentUser!.nipOrUsername
        : null;
    final List<dynamic> rawLaporan =
        await ApiService.getPresensi(nip: nipFilter);
    _daftarLaporan = rawLaporan
        .map((dynamic e) =>
            _laporanFromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    if (_currentUser?.role == UserRole.admin) {
      final List<dynamic> rawEmp = await ApiService.getKaryawan();
      _databaseKaryawan = rawEmp.map((dynamic e) {
        final Map<String, dynamic> m = Map<String, dynamic>.from(e as Map);
        return DataKaryawan(
          nip: m['nip'].toString(),
          namaLengkap: m['nama_lengkap'].toString(),
          divisi: m['divisi'].toString(),
          jabatan: m['jabatan'].toString(),
          tipeKaryawan: (m['tipe_karyawan'] ?? 'Tetap').toString(),
        );
      }).toList();
      if (_currentUser!.accessToken.isNotEmpty) {
        final List<dynamic> rawLive =
            await ApiService.getLiveLocations(_currentUser!.accessToken);
        _liveGpsLocations = rawLive.map((dynamic item) {
          final Map<String, dynamic> data =
              Map<String, dynamic>.from(item as Map);
          return LiveGpsLocation(
            idLaporan: data['id_laporan'].toString(),
            nip: data['nip'].toString(),
            namaKaryawan: data['nama_karyawan'].toString(),
            divisi: data['divisi'].toString(),
            latitude: (data['latitude'] as num).toDouble(),
            longitude: (data['longitude'] as num).toDouble(),
            akurasiMeter: (data['accuracy_m'] as num?)?.toDouble(),
            updatedAt: DateTime.parse(data['updated_at'].toString()).toLocal(),
          );
        }).toList();
      } else {
        _liveGpsLocations = <LiveGpsLocation>[];
      }
    }
    notifyListeners();
  }

  Future<void> refreshLiveLocations() async {
    final UserSession? user = _currentUser;
    if (user?.role != UserRole.admin ||
        user == null ||
        user.accessToken.isEmpty) {
      return;
    }
    try {
      final List<dynamic> rawLive =
          await ApiService.getLiveLocations(user.accessToken);
      if (_currentUser?.accessToken != user.accessToken ||
          _currentUser?.role != UserRole.admin) {
        return;
      }
      _liveGpsLocations = rawLive.map((dynamic item) {
        final Map<String, dynamic> data =
            Map<String, dynamic>.from(item as Map);
        return LiveGpsLocation(
          idLaporan: data['id_laporan'].toString(),
          nip: data['nip'].toString(),
          namaKaryawan: data['nama_karyawan'].toString(),
          divisi: data['divisi'].toString(),
          latitude: (data['latitude'] as num).toDouble(),
          longitude: (data['longitude'] as num).toDouble(),
          akurasiMeter: (data['accuracy_m'] as num?)?.toDouble(),
          updatedAt: DateTime.parse(data['updated_at'].toString()).toLocal(),
        );
      }).toList();
      _liveLocationError = null;
    } catch (e) {
      if (_currentUser?.accessToken == user.accessToken &&
          _currentUser?.role == UserRole.admin) {
        _liveLocationError = _cleanErr(e);
      }
    }
    if (_currentUser?.accessToken == user.accessToken &&
        _currentUser?.role == UserRole.admin) {
      notifyListeners();
    }
  }

  Future<String?> login({
    required String idInput,
    required String passwordInput,
  }) async {
    if (idInput.trim().isEmpty || passwordInput.trim().isEmpty) {
      return 'Masukkan NIP Karyawan / Username HRD dan Password.';
    }
    try {
      final Map<String, dynamic> data = await ApiService.login(
        idInput.trim(),
        passwordInput.trim(),
      );
      _currentUser = UserSession(
        id: data['id'].toString(),
        nipOrUsername: data['nip_or_username'].toString(),
        namaLengkap: data['nama_lengkap'].toString(),
        divisiAtauJabatan: data['divisi_atau_jabatan'].toString(),
        role: data['role'] == 'admin' ? UserRole.admin : UserRole.karyawan,
        accessToken: (data['access_token'] ?? '').toString(),
      );
      _gpsAktif = false;
      _userLat = null;
      _userLng = null;
      _akurasiMeter = null;
      _gpsError = null;
      _anomaliFakeGpsTerdeteksi = false;
      _kecepatanPerpindahanMps = 0.0;
      _lastLat = null;
      _lastLng = null;
      _waktuSampelGpsTerakhir = null;
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> logout() async {
    final UserSession? user = _currentUser;
    String? logoutError = await hentikanBerbagiLokasi();
    if (user != null && user.accessToken.isNotEmpty) {
      try {
        await ApiService.logout(user.accessToken);
      } catch (e) {
        logoutError ??= _cleanErr(e);
      }
    }
    _currentUser = null;
    _gpsAktif = false;
    _userLat = null;
    _userLng = null;
    _akurasiMeter = null;
    _gpsError = null;
    _anomaliFakeGpsTerdeteksi = false;
    _daftarLaporan = <LaporanPresensi>[];
    _liveGpsLocations = <LiveGpsLocation>[];
    _liveLocationError = null;
    notifyListeners();
    return logoutError;
  }

  void pilihJadwal(String idJadwal) {
    _selectedJadwalId = idJadwal;
    notifyListeners();
  }

  Future<Position?> ambilPosisiGpsAsli() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan GPS perangkat mati. Aktifkan Lokasi/GPS dulu.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin akses lokasi ditolak oleh pengguna.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Buka Pengaturan perangkat/browser untuk mengizinkan lokasi.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<void> aktifkanGps() async {
    _sedangMendeteksiGps = true;
    _gpsError = null;
    notifyListeners();

    try {
      final Position? pos = await ambilPosisiGpsAsli();
      if (pos == null) {
        throw Exception('Gagal mendapatkan koordinat GPS.');
      }

      final DateTime now = DateTime.now();
      double speedMps = pos.speed > 0 ? pos.speed : 0.0;

      if (_lastLat != null &&
          _lastLng != null &&
          _waktuSampelGpsTerakhir != null) {
        final double deltaMeter = GpsUtils.hitungJarakMeter(
          lat1: _lastLat!,
          lon1: _lastLng!,
          lat2: pos.latitude,
          lon2: pos.longitude,
        );
        final double deltaSec = math.max(
          0.5,
          now.difference(_waktuSampelGpsTerakhir!).inMilliseconds / 1000.0,
        );
        final double calcSpeed = deltaMeter / deltaSec;
        if (calcSpeed > speedMps) {
          speedMps = calcSpeed;
        }
      }

      _userLat = pos.latitude;
      _userLng = pos.longitude;
      _akurasiMeter = pos.accuracy;
      _kecepatanPerpindahanMps = speedMps;
      _anomaliFakeGpsTerdeteksi = pos.isMocked || speedMps > 35.0;
      _gpsAktif = true;
      _lastLat = pos.latitude;
      _lastLng = pos.longitude;
      _waktuSampelGpsTerakhir = now;
      _gpsError = null;
    } catch (e) {
      _gpsAktif = false;
      _gpsError = _cleanErr(e);
    } finally {
      _sedangMendeteksiGps = false;
      notifyListeners();
    }
  }

  Future<String?> mulaiBerbagiLokasi(String idLaporan) async {
    if (_memulaiBerbagiLokasi) {
      return 'Permintaan berbagi lokasi sedang diproses.';
    }
    final UserSession? user = _currentUser;
    if (user == null || user.role != UserRole.karyawan) {
      return 'Hanya karyawan yang dapat membagikan lokasi.';
    }
    if (user.accessToken.isEmpty) {
      return 'Backend live GPS belum diperbarui. Minta admin deploy backend terbaru.';
    }
    LaporanPresensi? laporan;
    for (final LaporanPresensi item in _daftarLaporan) {
      if (item.idLaporan == idLaporan &&
          item.nip == user.nipOrUsername &&
          item.jenis == JenisKehadiran.hadir &&
          item.waktuKeluar == null) {
        laporan = item;
        break;
      }
    }
    if (laporan == null) {
      return 'Presensi aktif tidak ditemukan atau sudah check-out.';
    }
    if (_berbagiLokasiAktif && _idLaporanLokasiAktif == idLaporan) {
      return null;
    }
    if (_berbagiLokasiAktif) {
      return 'Berbagi lokasi untuk presensi lain masih aktif. Hentikan terlebih dahulu.';
    }

    _memulaiBerbagiLokasi = true;
    notifyListeners();
    final int operation = ++_liveLocationGeneration;
    bool serverSessionStarted = false;
    try {
      await ApiService.startLiveLocation(
        accessToken: user.accessToken,
        idLaporan: idLaporan,
      );
      serverSessionStarted = true;
      final Position initialPosition = await ambilPosisiGpsAsli() ??
          (throw Exception('Gagal mendapatkan koordinat GPS.'));
      await ApiService.updateLiveLocation(
        accessToken: user.accessToken,
        idLaporan: idLaporan,
        latitude: initialPosition.latitude,
        longitude: initialPosition.longitude,
        accuracyMeter: initialPosition.accuracy,
      );
      if (!_appForeground ||
          operation != _liveLocationGeneration ||
          _currentUser?.accessToken != user.accessToken) {
        throw Exception(
          'Sesi berbagi lokasi dihentikan sebelum proses selesai.',
        );
      }

      _berbagiLokasiAktif = true;
      _idLaporanLokasiAktif = idLaporan;
      _liveLocationError = null;
      _waktuKirimGpsTerakhir = DateTime.now();
      _liveLocationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 15,
        ),
      ).listen(
        (Position position) => unawaited(
          _kirimPosisiLive(user, idLaporan, position),
        ),
        onError: (Object error) {
          _liveLocationError = _cleanErr(error);
          notifyListeners();
        },
      );
      _liveLocationHeartbeatTimer =
          Timer.periodic(const Duration(seconds: 20), (_) {
        unawaited(_kirimPosisiPeriodik(user, idLaporan));
      });
      notifyListeners();
      return null;
    } catch (e) {
      String errorMessage = _cleanErr(e);
      if (serverSessionStarted) {
        try {
          await ApiService.stopLiveLocation(
            accessToken: user.accessToken,
            idLaporan: idLaporan,
          );
        } catch (cleanupError) {
          errorMessage =
              '$errorMessage Gagal memastikan sesi server berhenti: ${_cleanErr(cleanupError)}';
        }
      }
      _berbagiLokasiAktif = false;
      _idLaporanLokasiAktif = null;
      _liveLocationError = errorMessage;
      notifyListeners();
      return _liveLocationError;
    } finally {
      _memulaiBerbagiLokasi = false;
      notifyListeners();
    }
  }

  Future<void> _kirimPosisiPeriodik(
    UserSession user,
    String idLaporan,
  ) async {
    if (!_berbagiLokasiAktif ||
        _idLaporanLokasiAktif != idLaporan ||
        _mengambilPosisiLive) {
      return;
    }
    _mengambilPosisiLive = true;
    try {
      final Position? position = await ambilPosisiGpsAsli();
      if (position != null &&
          _berbagiLokasiAktif &&
          _idLaporanLokasiAktif == idLaporan) {
        await _kirimPosisiLive(user, idLaporan, position);
      }
    } catch (e) {
      if (_berbagiLokasiAktif && _idLaporanLokasiAktif == idLaporan) {
        _liveLocationError = _cleanErr(e);
        notifyListeners();
      }
    } finally {
      _mengambilPosisiLive = false;
    }
  }

  Future<void> _kirimPosisiLive(
    UserSession user,
    String idLaporan,
    Position position,
  ) async {
    if (!_berbagiLokasiAktif || _idLaporanLokasiAktif != idLaporan) return;
    final DateTime now = DateTime.now();
    if (_waktuKirimGpsTerakhir != null &&
        now.difference(_waktuKirimGpsTerakhir!).inSeconds < 5) {
      return;
    }
    _waktuKirimGpsTerakhir = now;
    try {
      await ApiService.updateLiveLocation(
        accessToken: user.accessToken,
        idLaporan: idLaporan,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeter: position.accuracy,
      );
      _liveLocationError = null;
    } catch (e) {
      _liveLocationError = _cleanErr(e);
      notifyListeners();
    }
  }

  Future<String?> hentikanBerbagiLokasi() async {
    _liveLocationGeneration++;
    final UserSession? user = _currentUser;
    final String? idLaporan = _idLaporanLokasiAktif;
    _liveLocationHeartbeatTimer?.cancel();
    _liveLocationHeartbeatTimer = null;
    await _liveLocationSubscription?.cancel();
    _liveLocationSubscription = null;
    _berbagiLokasiAktif = false;
    _idLaporanLokasiAktif = null;
    _waktuKirimGpsTerakhir = null;
    notifyListeners();

    if (user == null || user.accessToken.isEmpty || idLaporan == null) {
      return null;
    }
    try {
      await ApiService.stopLiveLocation(
        accessToken: user.accessToken,
        idLaporan: idLaporan,
      );
      _liveLocationError = null;
      notifyListeners();
      return null;
    } catch (e) {
      _liveLocationError = _cleanErr(e);
      notifyListeners();
      return _liveLocationError;
    }
  }

  void nonaktifkanGps() {
    if (_berbagiLokasiAktif) {
      unawaited(hentikanBerbagiLokasi());
    }
    _gpsAktif = false;
    _userLat = null;
    _userLng = null;
    _akurasiMeter = null;
    _gpsError = null;
    _anomaliFakeGpsTerdeteksi = false;
    notifyListeners();
  }

  String? validasiSebelumAbsen() {
    final JadwalKerjaShift jadwal = selectedJadwal;
    if (!jadwal.sesiDibuka) {
      return 'Sesi presensi sedang ditutup oleh HRD/Admin.';
    }
    if (laporanUserPadaJadwalTerpilih != null) {
      return 'Anda sudah tercatat pada jadwal ini.';
    }
    if (!_gpsAktif) {
      return 'GPS_NONAKTIF';
    }
    if (_anomaliFakeGpsTerdeteksi) {
      return 'Anomali koordinat terdeteksi (${_kecepatanPerpindahanMps.toStringAsFixed(0)} m/s — Indikasi Fake GPS). Kalibrasi ulang.';
    }
    if (!dalamRadiusValid) {
      return 'Di luar jarak >${jadwal.radiusMeter.toInt()}m (${jarakTerdeteksiMeter.toStringAsFixed(1)}m).';
    }
    return null;
  }

  Future<String?> simpanKehadiran({
    required String metode,
    String? tokenQr,
  }) async {
    try {
      final Map<String, double> pos = koordinatUserSaatIni;
      await ApiService.presensiMasuk(
        idJadwal: selectedJadwal.id,
        metode: metode,
        lat: pos['lat']!,
        lng: pos['lng']!,
        tokenQr: tokenQr,
        kecepatanMps: _kecepatanPerpindahanMps,
      );
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> konfirmasiSpotCheckKaryawan(String idLaporan) async {
    if (!_gpsAktif) {
      return 'Aktifkan GPS untuk konfirmasi Uji Petik.';
    }
    try {
      final Map<String, double> pos = koordinatUserSaatIni;
      await ApiService.spotCheck(
        idLaporan: idLaporan,
        lat: pos['lat']!,
        lng: pos['lng']!,
        kecepatanMps: _kecepatanPerpindahanMps,
      );
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> prosesCheckOutDenganLaporan({
    required String idLaporan,
    required String laporanKinerja,
    required String pilihanVoting,
  }) async {
    if (!_gpsAktif) {
      return 'Aktifkan GPS terlebih dahulu sebelum Check-Out.';
    }
    try {
      final Map<String, double> pos = koordinatUserSaatIni;
      await ApiService.checkOut(
        idLaporan: idLaporan,
        lat: pos['lat']!,
        lng: pos['lng']!,
        laporanKinerja: laporanKinerja,
        pilihanVoting: pilihanVoting,
        kecepatanMps: _kecepatanPerpindahanMps,
      );
      if (_idLaporanLokasiAktif == idLaporan) {
        _liveLocationHeartbeatTimer?.cancel();
        _liveLocationHeartbeatTimer = null;
        await _liveLocationSubscription?.cancel();
        _liveLocationSubscription = null;
        _berbagiLokasiAktif = false;
        _idLaporanLokasiAktif = null;
        _waktuKirimGpsTerakhir = null;
        _liveLocationError = null;
      }
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> ajukanIzinAtauSakit({
    required JenisKehadiran jenis,
    required String alasan,
  }) async {
    try {
      await ApiService.ajukanIzin(
        idJadwal: selectedJadwal.id,
        jenis: jenis == JenisKehadiran.sakit ? 'sakit' : 'izin',
        alasan: alasan,
      );
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> tambahJadwalAdmin({
    required String namaKegiatan,
    required String kategori,
    required String lokasi,
    required DateTime tanggal,
    required TimeOfDay jamMulai,
    required TimeOfDay jamSelesai,
    required double latitude,
    required double longitude,
    required double radiusMeter,
    required String topikVoting,
  }) async {
    try {
      final String tgl =
          '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}';
      final String mulai =
          '${jamMulai.hour.toString().padLeft(2, '0')}:${jamMulai.minute.toString().padLeft(2, '0')}:00';
      final String selesai =
          '${jamSelesai.hour.toString().padLeft(2, '0')}:${jamSelesai.minute.toString().padLeft(2, '0')}:00';

      await ApiService.createJadwal(<String, dynamic>{
        'nama_kegiatan': namaKegiatan.trim(),
        'kategori': kategori.trim(),
        'lokasi': lokasi.trim(),
        'tanggal': tgl,
        'jam_mulai': mulai,
        'jam_selesai': selesai,
        'latitude': latitude,
        'longitude': longitude,
        'radius_meter': radiusMeter,
        'topik_voting': topikVoting.trim(),
      });
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<int> imporKaryawanDariCsv(String rawCsv) async {
    final int added = await ApiService.importKaryawanCsv(rawCsv);
    if (added > 0) {
      await refreshData();
    }
    return added;
  }

  Future<void> toggleStatusSesiJadwal(String idJadwal) async {
    await ApiService.toggleSesi(idJadwal);
    await refreshData();
  }

  Future<void> toggleSpotCheckJadwal(String idJadwal) async {
    await ApiService.toggleSpotCheck(idJadwal);
    await refreshData();
  }

  Future<void> verifikasiIzinOlehAdmin(
    String idLaporan,
    StatusVerifikasi statusBaru,
  ) async {
    await ApiService.verifikasiIzin(idLaporan, statusBaru.name);
    await refreshData();
  }

  Future<String?> editJadwalAdmin({
    required String idJadwal,
    required String namaKegiatan,
    required String kategori,
    required String lokasi,
    required DateTime tanggal,
    required TimeOfDay jamMulai,
    required TimeOfDay jamSelesai,
    required double radiusMeter,
    required String topikVoting,
  }) async {
    try {
      final String tgl =
          '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}';
      final String mulai =
          '${jamMulai.hour.toString().padLeft(2, '0')}:${jamMulai.minute.toString().padLeft(2, '0')}:00';
      final String selesai =
          '${jamSelesai.hour.toString().padLeft(2, '0')}:${jamSelesai.minute.toString().padLeft(2, '0')}:00';

      await ApiService.updateJadwal(idJadwal, <String, dynamic>{
        'nama_kegiatan': namaKegiatan.trim(),
        'kategori': kategori.trim(),
        'lokasi': lokasi.trim(),
        'tanggal': tgl,
        'jam_mulai': mulai,
        'jam_selesai': selesai,
        'radius_meter': radiusMeter,
        'topik_voting': topikVoting.trim(),
      });
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> hapusJadwalAdmin(String idJadwal) async {
    try {
      await ApiService.deleteJadwal(idJadwal);
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> hapusLaporanAdmin(String idLaporan) async {
    try {
      await ApiService.deletePresensi(idLaporan);
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> tambahKaryawanAdmin({
    required String nip,
    required String namaLengkap,
    required String divisi,
    required String jabatan,
    required String tipeKaryawan,
  }) async {
    try {
      await ApiService.createKaryawan(<String, dynamic>{
        'nip': nip.trim(),
        'nama_lengkap': namaLengkap.trim(),
        'divisi': divisi.trim(),
        'jabatan': jabatan.trim(),
        'tipe_karyawan': tipeKaryawan,
      });
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> editKaryawanAdmin({
    required String nip,
    required String namaLengkap,
    required String divisi,
    required String jabatan,
    required String tipeKaryawan,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'nama_lengkap': namaLengkap.trim(),
        'divisi': divisi.trim(),
        'jabatan': jabatan.trim(),
        'tipe_karyawan': tipeKaryawan,
      };
      await ApiService.updateKaryawan(nip, payload);
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<String?> hapusKaryawanAdmin(String nip) async {
    try {
      await ApiService.deleteKaryawan(nip);
      await refreshData();
      return null;
    } catch (e) {
      return _cleanErr(e);
    }
  }

  Future<LaporanPresensi?> cariLaporanBerdasarkanKode(String inputKode) async {
    if (inputKode.trim().isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> res =
          await ApiService.auditKode(inputKode.trim());
      return _laporanFromJson(Map<String, dynamic>.from(res['data'] as Map));
    } catch (_) {
      return null;
    }
  }
}
