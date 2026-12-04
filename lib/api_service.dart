import 'package:supabase_flutter/supabase_flutter.dart';

typedef JsonMap = Map<String, dynamic>;

class ApiService {
  static SupabaseClient get _client => Supabase.instance.client;

  static String _emailForLogin(String value) {
    final String identifier = value.trim().toLowerCase();
    return identifier.contains('@')
        ? identifier
        : '$identifier@presensigps.invalid';
  }

  static JsonMap _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Respons Supabase bukan objek JSON.');
  }

  static List<dynamic> _list(dynamic value) {
    if (value is List) return List<dynamic>.from(value);
    throw const FormatException('Respons Supabase bukan daftar JSON.');
  }

  static JsonMap _laporanDenganRelasi(JsonMap row) {
    final JsonMap result = Map<String, dynamic>.from(row);
    final dynamic shiftValue = result.remove('jadwal_kerja_shift');
    final dynamic employeeValue = result.remove('karyawan');
    final JsonMap? shift =
        shiftValue is Map ? Map<String, dynamic>.from(shiftValue) : null;
    final JsonMap? employee =
        employeeValue is Map ? Map<String, dynamic>.from(employeeValue) : null;
    result['nama_kegiatan'] = shift?['nama_kegiatan'] ?? '-';
    result['lokasi_kantor'] = shift?['lokasi'] ?? '-';
    result['nama_karyawan'] = employee?['nama_lengkap'] ?? result['nip'];
    result['divisi'] = employee?['divisi'] ?? 'Umum';
    return result;
  }

  // --- AUTH ---
  static Future<JsonMap> login(String idInput, String password) async {
    final AuthResponse response = await _client.auth.signInWithPassword(
      email: _emailForLogin(idInput),
      password: password,
    );
    final User? user = response.user;
    if (user == null) {
      throw StateError('Supabase Auth tidak mengembalikan akun.');
    }

    try {
      final JsonMap? profile = await _client
          .from('karyawan')
          .select('nip,nama_lengkap,divisi,jabatan,role')
          .eq('auth_user_id', user.id)
          .maybeSingle();
      if (profile == null) {
        throw StateError(
          'Akun Auth belum ditautkan ke profil karyawan.',
        );
      }
      final String nip = profile['nip'].toString();
      final String role = profile['role'].toString();
      return <String, dynamic>{
        'id': role == 'karyawan' ? 'EMP-$nip' : 'HRD-01',
        'nip_or_username': nip,
        'nama_lengkap': profile['nama_lengkap'].toString(),
        'divisi_atau_jabatan': '${profile['jabatan']} • ${profile['divisi']}',
        'role': role,
        'access_token': _client.auth.currentSession?.accessToken ?? '',
      };
    } catch (_) {
      await _client.auth.signOut();
      rethrow;
    }
  }

  static Future<JsonMap?> currentUserProfile() async {
    final User? user = _client.auth.currentUser;
    if (user == null) return null;
    final JsonMap? profile = await _client
        .from('karyawan')
        .select('nip,nama_lengkap,divisi,jabatan,role')
        .eq('auth_user_id', user.id)
        .maybeSingle();
    if (profile == null) return null;
    final String nip = profile['nip'].toString();
    final String role = profile['role'].toString();
    return <String, dynamic>{
      'id': role == 'karyawan' ? 'EMP-$nip' : 'HRD-01',
      'nip_or_username': nip,
      'nama_lengkap': profile['nama_lengkap'].toString(),
      'divisi_atau_jabatan': '${profile['jabatan']} • ${profile['divisi']}',
      'role': role,
      'access_token': _client.auth.currentSession?.accessToken ?? '',
    };
  }

  static Future<void> logout(String accessToken) async {
    await _client.auth.signOut();
  }

  // --- CRUD JADWAL SHIFT ---
  static Future<List<dynamic>> getJadwal() async {
    final dynamic response = await _client
        .from('jadwal_kerja_shift')
        .select('*,laporan_presensi(nip,pilihan_voting)')
        .order('tanggal', ascending: false)
        .order('id', ascending: false);
    return _list(response).map((dynamic item) {
      final JsonMap row = _map(item);
      final dynamic rawVotes = row.remove('laporan_presensi');
      final Map<String, String> votes = <String, String>{};
      if (rawVotes is List) {
        for (final dynamic vote in rawVotes) {
          if (vote is Map && vote['pilihan_voting'] != null) {
            votes[vote['nip'].toString()] = vote['pilihan_voting'].toString();
          }
        }
      }
      row['suara_voting'] = votes;
      return row;
    }).toList();
  }

  static Future<JsonMap> createJadwal(JsonMap payload) async {
    return _map(await _client.rpc('create_jadwal', params: <String, dynamic>{
      'p_nama_kegiatan': payload['nama_kegiatan'],
      'p_kategori': payload['kategori'],
      'p_lokasi': payload['lokasi'],
      'p_tanggal': payload['tanggal'],
      'p_jam_mulai': payload['jam_mulai'],
      'p_jam_selesai': payload['jam_selesai'],
      'p_latitude': payload['latitude'],
      'p_longitude': payload['longitude'],
      'p_radius_meter': payload['radius_meter'],
      'p_topik_voting': payload['topik_voting'],
    }));
  }

  static Future<JsonMap> updateJadwal(String idJadwal, JsonMap payload) async {
    await _client.from('jadwal_kerja_shift').update(payload).eq('id', idJadwal);
    return <String, dynamic>{'id': idJadwal};
  }

  static Future<void> deleteJadwal(String idJadwal) async {
    await _client.from('jadwal_kerja_shift').delete().eq('id', idJadwal);
  }

  static Future<void> toggleSesi(String idJadwal) async {
    final JsonMap row = _map(await _client
        .from('jadwal_kerja_shift')
        .select('sesi_dibuka')
        .eq('id', idJadwal)
        .single());
    await _client.from('jadwal_kerja_shift').update(<String, dynamic>{
      'sesi_dibuka': row['sesi_dibuka'] != true
    }).eq('id', idJadwal);
  }

  static Future<void> toggleSpotCheck(String idJadwal) async {
    final JsonMap row = _map(await _client
        .from('jadwal_kerja_shift')
        .select('spot_check_aktif')
        .eq('id', idJadwal)
        .single());
    await _client.from('jadwal_kerja_shift').update(<String, dynamic>{
      'spot_check_aktif': row['spot_check_aktif'] != true,
    }).eq('id', idJadwal);
  }

  // --- PRESENSI ---
  static Future<List<dynamic>> getPresensi({String? nip}) async {
    var query = _client.from('laporan_presensi').select(
          '*,jadwal_kerja_shift(nama_kegiatan,lokasi),karyawan(nama_lengkap,divisi)',
        );
    if (nip != null) query = query.eq('nip', nip);
    return _list(await query.order('waktu_masuk', ascending: false))
        .map((dynamic row) => _laporanDenganRelasi(_map(row)))
        .toList();
  }

  static Future<JsonMap> startLiveLocation({
    required String accessToken,
    required String idLaporan,
  }) async {
    return _map(await _client.rpc(
      'start_live_location',
      params: <String, dynamic>{
        'p_id_laporan': idLaporan,
        'p_consent': true,
      },
    ));
  }

  static Future<JsonMap> updateLiveLocation({
    required String accessToken,
    required String idLaporan,
    required double latitude,
    required double longitude,
    required double accuracyMeter,
  }) async {
    return _map(await _client.rpc(
      'update_live_location',
      params: <String, dynamic>{
        'p_id_laporan': idLaporan,
        'p_latitude': latitude,
        'p_longitude': longitude,
        'p_accuracy_m': accuracyMeter,
      },
    ));
  }

  static Future<void> stopLiveLocation({
    required String accessToken,
    required String idLaporan,
  }) async {
    await _client.rpc(
      'stop_live_location',
      params: <String, dynamic>{'p_id_laporan': idLaporan},
    );
  }

  static Future<List<dynamic>> getLiveLocations(String accessToken) async {
    return _list(await _client.rpc('get_live_locations'));
  }

  static Future<JsonMap> presensiMasuk({
    required String idJadwal,
    required String metode,
    required double lat,
    required double lng,
    String? tokenQr,
    double kecepatanMps = 0.8,
  }) async {
    return _map(await _client.rpc('presensi_masuk', params: <String, dynamic>{
      'p_id_jadwal': idJadwal,
      'p_metode': metode,
      'p_latitude': lat,
      'p_longitude': lng,
      'p_token_qr': tokenQr,
      'p_kecepatan_mps': kecepatanMps,
    }));
  }

  static Future<JsonMap> spotCheck({
    required String idLaporan,
    required double lat,
    required double lng,
    double kecepatanMps = 0.8,
  }) async {
    return _map(await _client.rpc(
      'konfirmasi_spot_check',
      params: <String, dynamic>{
        'p_id_laporan': idLaporan,
        'p_latitude': lat,
        'p_longitude': lng,
        'p_kecepatan_mps': kecepatanMps,
      },
    ));
  }

  static Future<JsonMap> checkOut({
    required String idLaporan,
    required double lat,
    required double lng,
    required String laporanKinerja,
    required String pilihanVoting,
    double kecepatanMps = 0.8,
  }) async {
    return _map(await _client.rpc(
      'check_out_presensi',
      params: <String, dynamic>{
        'p_id_laporan': idLaporan,
        'p_latitude': lat,
        'p_longitude': lng,
        'p_laporan_kinerja': laporanKinerja,
        'p_pilihan_voting': pilihanVoting,
        'p_kecepatan_mps': kecepatanMps,
      },
    ));
  }

  static Future<JsonMap> ajukanIzin({
    required String idJadwal,
    required String jenis,
    required String alasan,
  }) async {
    return _map(await _client.rpc('ajukan_izin', params: <String, dynamic>{
      'p_id_jadwal': idJadwal,
      'p_jenis': jenis,
      'p_alasan': alasan,
    }));
  }

  static Future<void> verifikasiIzin(
    String idLaporan,
    String statusBaru,
  ) async {
    await _client.rpc(
      'verifikasi_izin',
      params: <String, dynamic>{
        'p_id_laporan': idLaporan,
        'p_status_baru':
            statusBaru == 'menungguAdmin' ? 'terverifikasi' : statusBaru,
      },
    );
  }

  static Future<void> deletePresensi(String idLaporan) async {
    await _client.from('laporan_presensi').delete().eq('id_laporan', idLaporan);
  }

  // --- CRUD KARYAWAN ---
  static Future<List<dynamic>> getKaryawan() async {
    return _list(await _client
        .from('karyawan')
        .select('nip,nama_lengkap,divisi,jabatan,tipe_karyawan')
        .eq('role', 'karyawan')
        .order('nip'));
  }

  static Future<JsonMap> createKaryawan(JsonMap payload) async {
    final JsonMap profile = <String, dynamic>{
      'nip': payload['nip'],
      'nama_lengkap': payload['nama_lengkap'],
      'divisi': payload['divisi'],
      'jabatan': payload['jabatan'],
      'tipe_karyawan': payload['tipe_karyawan'] ?? 'Tetap',
      'role': 'karyawan',
    };
    return _map(
        await _client.from('karyawan').insert(profile).select('nip').single());
  }

  static Future<JsonMap> updateKaryawan(
    String nip,
    JsonMap payload,
  ) async {
    if (payload.containsKey('password')) {
      throw StateError(
        'Password dikelola melalui Supabase Auth, bukan tabel profil.',
      );
    }
    await _client.from('karyawan').update(payload).eq('nip', nip);
    return <String, dynamic>{'nip': nip};
  }

  static Future<void> deleteKaryawan(String nip) async {
    await _client.from('karyawan').delete().eq('nip', nip);
  }

  static Future<int> importKaryawanCsv(String rawCsv) async {
    final List<JsonMap> profiles = <JsonMap>[];
    for (final String line in rawCsv.split(RegExp(r'\r?\n'))) {
      final List<String> columns = _parseCsvLine(line);
      if (columns.length < 4 ||
          columns.first.toLowerCase().contains('nip') ||
          columns.first.isEmpty) {
        continue;
      }
      profiles.add(<String, dynamic>{
        'nip': columns[0],
        'nama_lengkap': columns[1],
        'divisi': columns[2],
        'jabatan': columns[3],
        'tipe_karyawan':
            columns.length > 4 && columns[4].isNotEmpty ? columns[4] : 'Tetap',
        'role': 'karyawan',
      });
    }
    if (profiles.isEmpty) return 0;
    final dynamic inserted = await _client
        .from('karyawan')
        .upsert(profiles, onConflict: 'nip', ignoreDuplicates: true)
        .select('nip');
    return _list(inserted).length;
  }

  static List<String> _parseCsvLine(String line) {
    final List<String> fields = <String>[];
    final StringBuffer field = StringBuffer();
    bool quoted = false;
    for (int i = 0; i < line.length; i++) {
      final String char = line[i];
      if (char == '"') {
        if (quoted && i + 1 < line.length && line[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (char == ',' && !quoted) {
        fields.add(field.toString().trim());
        field.clear();
      } else {
        field.write(char);
      }
    }
    fields.add(field.toString().trim());
    return fields;
  }

  // --- AUDIT ---
  static Future<JsonMap> auditKode(String kode) async {
    final String clean = kode.trim().toUpperCase();
    JsonMap? row = await _client
        .from('laporan_presensi')
        .select(
          '*,jadwal_kerja_shift(nama_kegiatan,lokasi),karyawan(nama_lengkap,divisi)',
        )
        .eq('kode_verifikasi', clean)
        .maybeSingle();
    row ??= await _client
        .from('laporan_presensi')
        .select(
          '*,jadwal_kerja_shift(nama_kegiatan,lokasi),karyawan(nama_lengkap,divisi)',
        )
        .eq('id_laporan', clean)
        .maybeSingle();
    if (row == null) {
      throw StateError('Kode verifikasi tidak valid atau tidak ditemukan.');
    }
    return <String, dynamic>{
      'valid': true,
      'data': _laporanDenganRelasi(row),
    };
  }
}
