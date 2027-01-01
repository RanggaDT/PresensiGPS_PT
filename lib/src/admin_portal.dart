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

  static const List<String> _pageTitles = <String>[
    'Dashboard Kehadiran',
    'Live Monitor GPS',
    'Kelola Jadwal & Shift',
    'Laporan Kehadiran',
    'Database Karyawan',
    'Audit Bukti Presensi',
    'Profil Admin',
  ];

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
      title: _pageTitles[_tabIndex],
      subtitle: kNamaPerusahaan,
      selectedIndex: _tabIndex,
      destinations: const <_PortalDestination>[
        _PortalDestination(label: 'Dashboard', icon: Icons.dashboard_outlined),
        _PortalDestination(label: 'Live Monitor', icon: Icons.radar_rounded),
        _PortalDestination(
          label: 'Shift',
          icon: Icons.event_available_outlined,
        ),
        _PortalDestination(label: 'Laporan', icon: Icons.print_outlined),
        _PortalDestination(label: 'Karyawan', icon: Icons.groups_outlined),
        _PortalDestination(label: 'Audit Bukti', icon: Icons.shield_outlined),
        _PortalDestination(label: 'Profil', icon: Icons.person_outline),
      ],
      pages: pages,
      onDestinationSelected: (int index) => setState(() => _tabIndex = index),
      onLogout: _logout,
      // Diubah ke null bareng saat OfficeMonitorTab ikut dirombak ke light mode.
      backgroundColor: null,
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
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateBody = Color(0xFF475569);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _borderInput = Color(0xFFCBD5E1);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _green = Color(0xFF15803D);
  static const Color _greenSoft = Color(0xFFECFDF5);
  static const Color _greenBorder = Color(0xFFBBF7D0);
  static const Color _amber = Color(0xFFB45309);
  static const Color _amberSoft = Color(0xFFFFFBEB);
  static const Color _amberBorder = Color(0xFFFDE68A);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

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
  bool _sedangSimpan = false;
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

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderInput),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderInput),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _navy, width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: _slateBody,
        ),
      ),
    );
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
          () => _formError = e.toString().replaceFirst('Exception: ', ''),
        );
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
    if (_sedangSimpan) return;
    setState(() {
      _sedangSimpan = true;
      _formError = null;
    });
    try {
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
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          content: Text('Jadwal shift baru berhasil diterbitkan ke Supabase.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sedangSimpan = false);
    }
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
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _navySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.edit_calendar_rounded,
                      size: 18,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(
                          'Edit Jadwal Shift',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _slateDark,
                          ),
                        ),
                        Text(
                          a.id,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _fieldLabel('NAMA KEGIATAN / SHIFT'),
                      TextField(
                        controller: namaCtrl,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: 12),
                      _fieldLabel('LOKASI KANTOR'),
                      TextField(
                        controller: lokasiCtrl,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: 12),
                      _fieldLabel('RADIUS GEOFENCE (10–500 M)'),
                      TextField(
                        controller: radiusCtrl,
                        keyboardType: TextInputType.number,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: 12),
                      _fieldLabel('TOPIK EVALUASI / VOTING CHECK-OUT'),
                      TextField(
                        controller: votingCtrl,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('TANGGAL & JAM PRESENSI'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: () async {
                              final DateTime? p = await showDatePicker(
                                context: ctx,
                                initialDate: tgl,
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2030),
                              );
                              if (p != null) setModalState(() => tgl = p);
                            },
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                            ),
                            label: Text(
                              GpsUtils.formatTanggal(tgl),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final TimeOfDay? p = await showTimePicker(
                                context: ctx,
                                initialTime: mulai,
                              );
                              if (p != null) setModalState(() => mulai = p);
                            },
                            icon: const Icon(Icons.schedule_rounded, size: 14),
                            label: Text(
                              'Mulai: ${GpsUtils.formatJam(mulai)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final TimeOfDay? p = await showTimePicker(
                                context: ctx,
                                initialTime: selesai,
                              );
                              if (p != null) setModalState(() => selesai = p);
                            },
                            icon: const Icon(Icons.schedule_rounded, size: 14),
                            label: Text(
                              'Selesai: ${GpsUtils.formatJam(selesai)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(this.context);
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
                    if (!ctx.mounted) return;
                    if (err != null) {
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFFB91C1C),
                          behavior: SnackBarBehavior.floating,
                          content: Text(err),
                        ),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        backgroundColor: _green,
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                          'Jadwal shift berhasil diperbarui di Supabase.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Simpan Perubahan'),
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
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Hapus Jadwal Shift?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _slateDark,
          ),
        ),
        content: Text(
          'Jadwal "${a.namaKegiatan}" (${a.id}) beserta seluruh data presensi di dalamnya akan dihapus permanen dari Supabase.',
          style: const TextStyle(color: _slateBody, fontSize: 13.5, height: 1.45),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final ScaffoldMessengerState messenger =
                  ScaffoldMessenger.of(context);
              Navigator.of(ctx).pop();
              final String? err =
                  await widget.controller.hapusJadwalAdmin(a.id);
              messenger.showSnackBar(
                SnackBar(
                  backgroundColor:
                      err == null ? _green : const Color(0xFFB91C1C),
                  behavior: SnackBarBehavior.floating,
                  content: Text(err ?? 'Jadwal ${a.id} berhasil dihapus.'),
                ),
              );
            },
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _slateMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _slateDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillBadge({
    required String text,
    required Color textColor,
    required Color bgColor,
    required Color borderColor,
    IconData? icon,
    bool showDot = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: textColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip(int sisaDetik) {
    final List<JadwalKerjaShift> list = widget.controller.daftarJadwal;
    final int total = list.length;
    final int dibuka = list.where((JadwalKerjaShift j) => j.sesiDibuka).length;
    final int spotCheck =
        list.where((JadwalKerjaShift j) => j.spotCheckAktif).length;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final List<Widget> items = <Widget>[
          _buildStatCard(
            label: 'Total Shift',
            value: '$total',
            icon: Icons.event_note_rounded,
            iconColor: _navy,
            iconBg: _navySoft,
          ),
          _buildStatCard(
            label: 'Sesi Dibuka',
            value: '$dibuka',
            icon: Icons.check_circle_outline_rounded,
            iconColor: _green,
            iconBg: _greenSoft,
          ),
          _buildStatCard(
            label: 'Uji Petik Aktif',
            value: '$spotCheck',
            icon: Icons.radar_rounded,
            iconColor: _amber,
            iconBg: _amberSoft,
          ),
          _buildStatCard(
            label: 'Rotasi QR',
            value: '$sisaDetik dtk',
            icon: Icons.qr_code_2_rounded,
            iconColor: _slateBody,
            iconBg: const Color(0xFFF1F5F9),
          ),
        ];

        if (c.maxWidth >= 720) {
          return Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                Expanded(child: items[i]),
                if (i < items.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }

        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: items[0]),
                const SizedBox(width: 10),
                Expanded(child: items[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: items[2]),
                const SizedBox(width: 10),
                Expanded(child: items[3]),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildCreateShiftCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _navySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: _navy,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Terbitkan Jadwal Baru',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _slateDark,
                        ),
                      ),
                      Text(
                        'Buat shift kerja atau rapat dengan geofence aktif.',
                        style: TextStyle(
                          fontSize: 12,
                          color: _slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildPillBadge(
                  text: 'Anti-Backdate',
                  textColor: _amber,
                  bgColor: _amberSoft,
                  borderColor: _amberBorder,
                  icon: Icons.verified_user_outlined,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _fieldLabel('NAMA SHIFT / KEGIATAN'),
                TextField(
                  controller: _namaCtrl,
                  decoration: _inputDecoration(
                    hintText: 'Contoh: Shift Pagi Operasional / Rapat Mingguan',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: _navy,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Titik & Radius Geofence',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _slateDark,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: _navy,
                              backgroundColor: _navySoft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(color: _navyBorder),
                              ),
                            ),
                            onPressed:
                                _sedangAmbilGpsAdmin ? null : _ambilGpsAdmin,
                            icon: _sedangAmbilGpsAdmin
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.my_location_rounded,
                                    size: 14),
                            label: const Text(
                              'Ambil GPS',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _fieldLabel('LOKASI KANTOR'),
                                TextField(
                                  controller: _lokasiCtrl,
                                  decoration: _inputDecoration(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _fieldLabel('RADIUS (M)'),
                                TextField(
                                  controller: _radiusCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration:
                                      _inputDecoration(hintText: '10–500'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _fieldLabel('LATITUDE'),
                                TextField(
                                  controller: _latCtrl,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12.5,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                                  decoration: _inputDecoration(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _fieldLabel('LONGITUDE'),
                                TextField(
                                  controller: _lngCtrl,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12.5,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                                  decoration: _inputDecoration(),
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
                _fieldLabel('TOPIK EVALUASI / VOTING CHECK-OUT'),
                TextField(
                  controller: _votingCtrl,
                  decoration: _inputDecoration(
                    hintText: 'Pertanyaan singkat saat karyawan check-out',
                  ),
                ),
                const SizedBox(height: 14),
                _fieldLabel('WAKTU PRESENSI'),
                Container(
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _borderInput),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 4,
                          child: InkWell(
                            onTap: _pilihTanggal,
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(9),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'TANGGAL',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: _slateMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 13,
                                        color: _navy,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          GpsUtils.formatTanggal(_selectedDate),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _slateDark,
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
                          color: _borderInput,
                        ),
                        Expanded(
                          flex: 3,
                          child: InkWell(
                            onTap: () => _pilihJam(isMulai: true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'MULAI',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: _slateMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    GpsUtils.formatJam(_jamMulai),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _slateDark,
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
                          color: _borderInput,
                        ),
                        Expanded(
                          flex: 3,
                          child: InkWell(
                            onTap: () => _pilihJam(isMulai: false),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(9),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'SELESAI',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: _slateMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    GpsUtils.formatJam(_jamSelesai),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _slateDark,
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
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _redSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _redBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: _red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB91C1C),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF94A3B8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _sedangSimpan ? null : _simpanJadwal,
                    icon: _sedangSimpan
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.publish_rounded, size: 18),
                    label: Text(
                      _sedangSimpan ? 'Menerbitkan...' : 'Terbitkan Jadwal',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(JadwalKerjaShift a, int sisaDetik) {
    final String tokenAktif = widget.controller.tokenQrAktifUntukJadwal(a);
    final int setuju =
        a.suaraVoting.values.where((String v) => v == 'Setuju').length;
    final int revisi =
        a.suaraVoting.values.where((String v) => v == 'Revisi').length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: a.sesiDibuka ? _greenBorder : _border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      _buildPillBadge(
                        text: a.sesiDibuka ? 'Sesi Dibuka' : 'Sesi Ditutup',
                        textColor: a.sesiDibuka ? _green : _slateMuted,
                        bgColor:
                            a.sesiDibuka ? _greenSoft : const Color(0xFFF1F5F9),
                        borderColor: a.sesiDibuka ? _greenBorder : _border,
                        showDot: true,
                      ),
                      _buildPillBadge(
                        text: 'QR: $tokenAktif • $sisaDetik dtk',
                        textColor: _navy,
                        bgColor: _navySoft,
                        borderColor: _navyBorder,
                        icon: Icons.qr_code_2_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch.adaptive(
                  value: a.sesiDibuka,
                  activeTrackColor: const Color(0xFF16A34A),
                  onChanged: (_) =>
                      widget.controller.toggleStatusSesiJadwal(a.id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              a.namaKegiatan,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: _slateDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${a.id} • ${a.kategori}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _slateMuted,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _metaRow(
                    Icons.schedule_rounded,
                    '${GpsUtils.formatTanggal(a.tanggal)} • '
                    '${GpsUtils.formatJam(a.jamMulai)} – '
                    '${GpsUtils.formatJam(a.jamSelesai)}',
                  ),
                  const SizedBox(height: 6),
                  _metaRow(
                    Icons.location_on_outlined,
                    '${a.lokasi} (Radius ${a.radiusMeter.toInt()} m)',
                  ),
                  const SizedBox(height: 6),
                  _metaRow(
                    Icons.how_to_vote_outlined,
                    a.topikVoting,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      _buildPillBadge(
                        text: 'Setuju: $setuju',
                        textColor: _green,
                        bgColor: _greenSoft,
                        borderColor: _greenBorder,
                      ),
                      _buildPillBadge(
                        text: 'Revisi: $revisi',
                        textColor: _amber,
                        bgColor: _amberSoft,
                        borderColor: _amberBorder,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final Widget spotCheckBtn = OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        a.spotCheckAktif ? _amberSoft : Colors.white,
                    foregroundColor: a.spotCheckAktif ? _amber : _slateBody,
                    side: BorderSide(
                      color: a.spotCheckAktif ? _amberBorder : _borderInput,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () =>
                      widget.controller.toggleSpotCheckJadwal(a.id),
                  icon: Icon(
                    Icons.radar_rounded,
                    size: 16,
                    color: a.spotCheckAktif ? _amber : _slateBody,
                  ),
                  label: Text(
                    a.spotCheckAktif ? 'Uji Petik: AKTIF' : 'Uji Petik Lokasi',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );

                final Widget editBtn = OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _navy,
                    side: const BorderSide(color: _navyBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _bukaDialogEditJadwal(a),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text(
                    'Edit Shift',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );

                final Widget deleteBtn = OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _red,
                    side: const BorderSide(color: _redBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _konfirmasiHapusJadwal(a),
                  icon: const Icon(Icons.delete_outline_rounded, size: 15),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );

                if (c.maxWidth >= 460) {
                  return Row(
                    children: <Widget>[
                      Expanded(child: spotCheckBtn),
                      const SizedBox(width: 8),
                      editBtn,
                      const SizedBox(width: 8),
                      deleteBtn,
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    spotCheckBtn,
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(child: editBtn),
                        const SizedBox(width: 8),
                        Expanded(child: deleteBtn),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 15, color: _slateMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: _slateBody,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleListSection(int sisaDetik) {
    final List<JadwalKerjaShift> jadwalList = widget.controller.daftarJadwal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: <Widget>[
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Kontrol Sesi & Rolling QR',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    Text(
                      'Token QR berganti otomatis tiap 30 detik.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _buildPillBadge(
                text: '${jadwalList.length} Jadwal',
                textColor: _slateBody,
                bgColor: const Color(0xFFF1F5F9),
                borderColor: _border,
              ),
            ],
          ),
        ),
        if (jadwalList.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: const Column(
              children: <Widget>[
                Icon(
                  Icons.event_busy_rounded,
                  size: 36,
                  color: Color(0xFF94A3B8),
                ),
                SizedBox(height: 10),
                Text(
                  'Belum ada jadwal shift',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _slateDark,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Terbitkan jadwal pertama lewat formulir di samping.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: _slateMuted),
                ),
              ],
            ),
          )
        else
          ...jadwalList.map(
            (JadwalKerjaShift a) => _buildScheduleCard(a, sisaDetik),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final int sisaDetik = GpsUtils.sisaDetikRollingToken(DateTime.now());

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isWide = constraints.maxWidth >= 880;
        final Widget formCard = _buildCreateShiftCard();
        final Widget listSection = _buildScheduleListSection(sisaDetik);

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildSummaryStrip(sisaDetik),
                  const SizedBox(height: 18),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 5, child: formCard),
                        const SizedBox(width: 20),
                        Expanded(flex: 7, child: listSection),
                      ],
                    )
                  else ...<Widget>[
                    formCard,
                    const SizedBox(height: 20),
                    listSection,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}