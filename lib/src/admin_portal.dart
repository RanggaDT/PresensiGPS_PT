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
      AdminDashboardView(
        controller: widget.controller,
        onOpenLiveMonitor: () => setState(() => _tabIndex = 1),
      ),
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
        _PortalDestination(label: 'Dashboard', icon: Icons.dashboard_outlined),
        _PortalDestination(label: 'Live Monitor', icon: Icons.space_dashboard),
        _PortalDestination(label: 'Shift', icon: Icons.event_available),
        _PortalDestination(label: 'Laporan', icon: Icons.print_outlined),
        _PortalDestination(label: 'Karyawan', icon: Icons.groups_outlined),
        _PortalDestination(label: 'Audit Bukti', icon: Icons.shield_outlined),
        _PortalDestination(label: 'Profil', icon: Icons.person_outline),
      ],
      pages: pages,
      onDestinationSelected: (int index) => setState(() => _tabIndex = index),
      onLogout: _logout,
      backgroundColor: _tabIndex == 1 ? const Color(0xFF0B1220) : null,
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
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Header bar bergaya dispatch sheet
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F172A),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFD97706), width: 2.5),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'TERBITKAN JADWAL SHIFT / RAPAT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      child: const Text(
                        'ANTI-BACKDATE',
                        style: TextStyle(
                          color: Color(0xFFFBBF24),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'NAMA SHIFT / KEGIATAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _namaCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Shift Pagi Operasional / Rapat Mingguan',
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Panel Perimeter Geofence terstruktur
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const Icon(
                                Icons.radar_rounded,
                                size: 15,
                                color: Color(0xFF0F172A),
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'PERIMETER & KOORDINAT GEOFENCE',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: _sedangAmbilGpsAdmin
                                    ? null
                                    : _ambilGpsAdmin,
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      if (_sedangAmbilGpsAdmin)
                                        const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      else
                                        const Icon(
                                          Icons.my_location_rounded,
                                          size: 13,
                                          color: Color(0xFF0F172A),
                                        ),
                                      const SizedBox(width: 5),
                                      const Text(
                                        'Ambil GPS',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text(
                                      'LOKASI KANTOR',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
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
                                      'RADIUS (10–500M)',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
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
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text(
                                      'LATITUDE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextField(
                                      controller: _latCtrl,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 13,
                                      ),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        signed: true,
                                        decimal: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text(
                                      'LONGITUDE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextField(
                                      controller: _lngCtrl,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 13,
                                      ),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        signed: true,
                                        decimal: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'TOPIK VOTING KUORUM CHECK-OUT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(controller: _votingCtrl),
                    const SizedBox(height: 14),
                    const Text(
                      'JENDELA WAKTU PRESENSI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Segmented time-window strip (pengganti 3 tombol pill)
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              flex: 4,
                              child: InkWell(
                                onTap: _pilihTanggal,
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(7),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'TANGGAL',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: <Widget>[
                                          const Icon(
                                            Icons.calendar_today_rounded,
                                            size: 13,
                                            color: Color(0xFF0F172A),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              GpsUtils.formatTanggal(
                                                  _selectedDate),
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: Color(0xFFCBD5E1),
                            ),
                            Expanded(
                              flex: 3,
                              child: InkWell(
                                onTap: () => _pilihJam(isMulai: true),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'MULAI',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        GpsUtils.formatJam(_jamMulai),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: Color(0xFFCBD5E1),
                            ),
                            Expanded(
                              flex: 3,
                              child: InkWell(
                                onTap: () => _pilihJam(isMulai: false),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(7),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'SELESAI',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        GpsUtils.formatJam(_jamSelesai),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_formError != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEF2F2),
                          border: Border(
                            left: BorderSide(
                              color: Color(0xFFDC2626),
                              width: 3,
                            ),
                          ),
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
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _simpanJadwal,
                        icon: const Icon(Icons.publish_rounded, size: 18),
                        label: const Text(
                          'Terbitkan Jadwal',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
