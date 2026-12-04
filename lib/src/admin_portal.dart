part of '../main.dart';

// ============================================================================
// 8. PORTAL HRD / ADMIN (KELOLA SHIFT, LAPORAN + PRINT PREVIEW, DATABASE & AUDIT)
// ============================================================================

class AdminPortalView extends StatefulWidget {
  final PresensiController controller;

  const AdminPortalView({
    super.key,
    required this.controller,
  });

  @override
  State<AdminPortalView> createState() => _AdminPortalViewState();
}

class _AdminPortalViewState extends State<AdminPortalView> {
  int _tabIndex = 0;

  Future<void> _logout() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await widget.controller.logout();
    if (error != null && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text('Logout: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final UserSession user = widget.controller.currentUser!;
    final DateTime today = DateTime.now();
    final Map<String, LaporanPresensi> latestGpsByNip =
        <String, LaporanPresensi>{};
    for (final LaporanPresensi laporan in widget.controller.daftarLaporan) {
      if (laporan.jenis != JenisKehadiran.hadir ||
          !GpsUtils.isSameDay(laporan.waktuMasuk, today)) {
        continue;
      }
      final LaporanPresensi? current = latestGpsByNip[laporan.nip];
      if (current == null || laporan.waktuMasuk.isAfter(current.waktuMasuk)) {
        latestGpsByNip[laporan.nip] = laporan;
      }
    }

    final JadwalKerjaShift officeSchedule =
        widget.controller.daftarJadwal.firstWhere(
      (JadwalKerjaShift jadwal) => GpsUtils.isSameDay(jadwal.tanggal, today),
      orElse: () => widget.controller.selectedJadwal,
    );
    final Map<String, LiveGpsLocation> liveByNip = <String, LiveGpsLocation>{
      for (final LiveGpsLocation location in widget.controller.liveGpsLocations)
        location.nip: location,
    };
    final List<OfficeGpsSnapshot> gpsSnapshots =
        latestGpsByNip.values.map((LaporanPresensi laporan) {
      final LiveGpsLocation? live = liveByNip[laporan.nip];
      return OfficeGpsSnapshot(
        id: laporan.nip,
        name: laporan.namaKaryawan,
        department: laporan.divisi,
        latitude: live?.latitude ?? laporan.latitudeUser,
        longitude: live?.longitude ?? laporan.longitudeUser,
        recordedAt: live?.updatedAt ?? laporan.waktuMasuk,
        checkedOutAt: laporan.waktuKeluar,
        isLive: live != null,
        accuracyMeters: live?.akurasiMeter,
      );
    }).toList();
    for (final LiveGpsLocation live in liveByNip.values) {
      if (!latestGpsByNip.containsKey(live.nip)) {
        gpsSnapshots.add(
          OfficeGpsSnapshot(
            id: live.nip,
            name: live.namaKaryawan,
            department: live.divisi,
            latitude: live.latitude,
            longitude: live.longitude,
            recordedAt: live.updatedAt,
            isLive: true,
            accuracyMeters: live.akurasiMeter,
          ),
        );
      }
    }

    final List<Widget> pages = <Widget>[
      OfficeMonitorTab(
        snapshots: gpsSnapshots,
        registeredStaffCount: widget.controller.databaseKaryawan.length,
        officeName: officeSchedule.lokasi,
        officeLatitude: officeSchedule.latitude,
        officeLongitude: officeSchedule.longitude,
        radiusMeters: officeSchedule.radiusMeter,
        liveLocationError: widget.controller.liveLocationError,
        onRefresh: widget.controller.refreshData,
      ),
      AdminKelolaJadwalView(controller: widget.controller),
      AdminRekapLaporanView(controller: widget.controller),
      AdminDatabaseKaryawanView(controller: widget.controller),
      AdminAuditBuktiView(controller: widget.controller),
      _AccountProfileTab(user: user, onLogout: _logout),
    ];

    return _PortalNavigationShell(
      user: user,
      title: 'Panel HRD',
      subtitle: kNamaPerusahaan,
      selectedIndex: _tabIndex,
      destinations: const <_PortalDestination>[
        _PortalDestination(label: 'Pantau', icon: Icons.space_dashboard),
        _PortalDestination(label: 'Shift', icon: Icons.event_available),
        _PortalDestination(label: 'Laporan', icon: Icons.print_outlined),
        _PortalDestination(label: 'Karyawan', icon: Icons.groups_outlined),
        _PortalDestination(label: 'Audit Bukti', icon: Icons.shield_outlined),
        _PortalDestination(label: 'Profil', icon: Icons.person_outline),
      ],
      pages: pages,
      onDestinationSelected: (int index) => setState(() => _tabIndex = index),
      onLogout: _logout,
      backgroundColor: _tabIndex == 0 ? const Color(0xFF0B1220) : null,
    );
  }
}

class AdminKelolaJadwalView extends StatefulWidget {
  final PresensiController controller;

  const AdminKelolaJadwalView({
    super.key,
    required this.controller,
  });

  @override
  State<AdminKelolaJadwalView> createState() => _AdminKelolaJadwalViewState();
}

class _AdminKelolaJadwalViewState extends State<AdminKelolaJadwalView> {
  final TextEditingController _namaCtrl = TextEditingController();
  final TextEditingController _lokasiCtrl =
      TextEditingController(text: kAlamatKantor);
  final TextEditingController _radiusCtrl = TextEditingController(text: '50');
  final TextEditingController _latCtrl =
      TextEditingController(text: '-6.229728');
  final TextEditingController _lngCtrl =
      TextEditingController(text: '106.829540');
  final TextEditingController _votingCtrl =
      TextEditingController(text: 'Setuju Rencana Kerja & Evaluasi Divisi?');
  final String _kategori = 'Shift Kantor';
  bool _sedangAmbilGpsAdmin = false;

  late DateTime _selectedDate;
  TimeOfDay _jamMulai = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _jamSelesai = const TimeOfDay(hour: 22, minute: 0);
  String? _formError;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _lokasiCtrl.dispose();
    _radiusCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _votingCtrl.dispose();
    super.dispose();
  }

  Future<void> _ambilGpsAdmin() async {
    setState(() {
      _sedangAmbilGpsAdmin = true;
      _formError = null;
    });
    try {
      final Position? pos = await widget.controller.ambilPosisiGpsAsli();
      if (pos != null && mounted) {
        setState(() {
          _latCtrl.text = pos.latitude.toStringAsFixed(6);
          _lngCtrl.text = pos.longitude.toStringAsFixed(6);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
            () => _formError = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _sedangAmbilGpsAdmin = false);
    }
  }

  Future<void> _pilihTanggal() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _formError = null;
      });
    }
  }

  Future<void> _pilihJam({required bool isMulai}) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isMulai ? _jamMulai : _jamSelesai,
    );
    if (picked != null) {
      setState(() {
        if (isMulai) {
          _jamMulai = picked;
        } else {
          _jamSelesai = picked;
        }
        _formError = null;
      });
    }
  }

  Future<void> _simpanJadwal() async {
    setState(() => _formError = null);
    final double rad = double.tryParse(_radiusCtrl.text.trim()) ?? -1;

    final String? err = await widget.controller.tambahJadwalAdmin(
      namaKegiatan: _namaCtrl.text,
      kategori: _kategori,
      lokasi: _lokasiCtrl.text,
      tanggal: _selectedDate,
      jamMulai: _jamMulai,
      jamSelesai: _jamSelesai,
      latitude: double.tryParse(_latCtrl.text.trim()) ?? -6.229728,
      longitude: double.tryParse(_lngCtrl.text.trim()) ?? 106.829540,
      radiusMeter: rad,
      topikVoting: _votingCtrl.text,
    );

    if (!mounted) return;
    if (err != null) {
      setState(() => _formError = err);
      return;
    }

    _namaCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF15803D),
        behavior: SnackBarBehavior.floating,
        content: Text('Jadwal shift baru berhasil diterbitkan ke Supabase.'),
      ),
    );
  }

  void _bukaDialogEditJadwal(JadwalKerjaShift a) {
    final TextEditingController namaCtrl =
        TextEditingController(text: a.namaKegiatan);
    final TextEditingController lokasiCtrl =
        TextEditingController(text: a.lokasi);
    final TextEditingController radiusCtrl =
        TextEditingController(text: a.radiusMeter.toInt().toString());
    final TextEditingController votingCtrl =
        TextEditingController(text: a.topikVoting);
    DateTime tgl = a.tanggal;
    TimeOfDay mulai = a.jamMulai;
    TimeOfDay selesai = a.jamSelesai;

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return AlertDialog(
              title: Text(
                'Edit Jadwal (${a.id})',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text('Nama Kegiatan',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: namaCtrl),
                    const SizedBox(height: 8),
                    const Text('Lokasi Kantor',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: lokasiCtrl),
                    const SizedBox(height: 8),
                    const Text('Radius (10–500m)',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(
                        controller: radiusCtrl,
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 8),
                    const Text('Topik Voting',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: votingCtrl),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final DateTime? p = await showDatePicker(
                                context: ctx,
                                initialDate: tgl,
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2030),
                              );
                              if (p != null) setModalState(() => tgl = p);
                            },
                            child: Text(GpsUtils.formatTanggal(tgl),
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final TimeOfDay? p = await showTimePicker(
                                  context: ctx, initialTime: mulai);
                              if (p != null) setModalState(() => mulai = p);
                            },
                            child: Text(GpsUtils.formatJam(mulai),
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final TimeOfDay? p = await showTimePicker(
                                  context: ctx, initialTime: selesai);
                              if (p != null) setModalState(() => selesai = p);
                            },
                            child: Text(GpsUtils.formatJam(selesai),
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final double rad =
                        double.tryParse(radiusCtrl.text.trim()) ?? 50.0;
                    final String? err = await widget.controller.editJadwalAdmin(
                      idJadwal: a.id,
                      namaKegiatan: namaCtrl.text,
                      kategori: a.kategori,
                      lokasi: lokasiCtrl.text,
                      tanggal: tgl,
                      jamMulai: mulai,
                      jamSelesai: selesai,
                      radiusMeter: rad,
                      topikVoting: votingCtrl.text,
                    );
                    if (!mounted || !ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                            backgroundColor: const Color(0xFFB91C1C),
                            content: Text(err)),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF15803D),
                        content: Text(
                            'Jadwal shift berhasil diperbarui di Supabase.'),
                      ),
                    );
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _konfirmasiHapusJadwal(JadwalKerjaShift a) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Hapus Jadwal Shift?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Text(
            'Jadwal "${a.namaKegiatan}" (${a.id}) beserta seluruh presensi di dalamnya akan dihapus permanen dari Supabase.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final String? err =
                  await widget.controller.hapusJadwalAdmin(a.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: err == null
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C),
                  content: Text(err ?? 'Jadwal ${a.id} berhasil dihapus.'),
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int sisaDetik = GpsUtils.sisaDetikRollingToken(DateTime.now());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  'Buat Jadwal Shift / Rapat (Anti-Tanggal Kemarin)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Nama Shift / Kegiatan',
                  style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                TextField(controller: _namaCtrl),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Lokasi Kantor',
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          TextField(controller: _lokasiCtrl),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Radius (10–500m)',
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          TextField(
                            controller: _radiusCtrl,
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Latitude',
                            style: TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _latCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                signed: true, decimal: true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Longitude',
                            style: TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _lngCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                signed: true, decimal: true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: _sedangAmbilGpsAdmin ? null : _ambilGpsAdmin,
                        icon: _sedangAmbilGpsAdmin
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location_rounded, size: 15),
                        label: const Text(
                          'GPS Saya',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Topik Voting Kuorum Check-Out',
                  style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                TextField(controller: _votingCtrl),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pilihTanggal,
                        icon:
                            const Icon(Icons.calendar_today_rounded, size: 14),
                        label: Text(
                          GpsUtils.formatTanggal(_selectedDate),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pilihJam(isMulai: true),
                        icon: const Icon(Icons.access_time_rounded, size: 14),
                        label: Text(
                          GpsUtils.formatJam(_jamMulai),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pilihJam(isMulai: false),
                        icon: const Icon(Icons.update_rounded, size: 14),
                        label: Text(
                          GpsUtils.formatJam(_jamSelesai),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_formError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _formError!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _simpanJadwal,
                    icon:
                        const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: const Text(
                      'Terbitkan Jadwal',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Kontrol Sesi, Rolling QR 30d & Uji Petik Lokasi',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...widget.controller.daftarJadwal.map((JadwalKerjaShift a) {
          final String tokenAktif =
              widget.controller.tokenQrAktifUntukJadwal(a);
          final int setuju =
              a.suaraVoting.values.where((String v) => v == 'Setuju').length;
          final int revisi =
              a.suaraVoting.values.where((String v) => v == 'Revisi').length;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        SoftBadge.purple(
                          'QR: $tokenAktif (${sisaDetik}d)',
                          icon: Icons.qr_code_2_rounded,
                        ),
                        Switch.adaptive(
                          value: a.sesiDibuka,
                          onChanged: (_) =>
                              widget.controller.toggleStatusSesiJadwal(a.id),
                        ),
                      ],
                    ),
                    Text(
                      a.namaKegiatan,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    KeyValueRow(label: 'Lokasi', value: a.lokasi),
                    KeyValueRow(
                      label: 'Kuorum Voting',
                      value: 'Setuju: $setuju • Revisi: $revisi',
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: a.spotCheckAktif
                              ? const Color(0xFFEDE9FE)
                              : Colors.transparent,
                          side: BorderSide(
                            color: a.spotCheckAktif
                                ? const Color(0xFF6D28D9)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        onPressed: () =>
                            widget.controller.toggleSpotCheckJadwal(a.id),
                        icon: Icon(
                          Icons.radar_rounded,
                          size: 16,
                          color: a.spotCheckAktif
                              ? const Color(0xFF6D28D9)
                              : const Color(0xFF475569),
                        ),
                        label: Text(
                          a.spotCheckAktif
                              ? 'Uji Petik Lokasi: AKTIF'
                              : 'Aktifkan Uji Petik (Spot-Check)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: a.spotCheckAktif
                                ? const Color(0xFF6D28D9)
                                : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _bukaDialogEditJadwal(a),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('Edit Shift',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                            onPressed: () => _konfirmasiHapusJadwal(a),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 15),
                            label: const Text('Hapus',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// TAB 2 ADMIN: REKAP LAPORAN + PRATINJAU CETAK (PRINT) & EKSPOR CSV
// ----------------------------------------------------------------------------
