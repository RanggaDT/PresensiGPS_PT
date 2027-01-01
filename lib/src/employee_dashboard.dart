part of '../main.dart';

class KaryawanHomeDashboardTab extends StatefulWidget {
  final PresensiController controller;
  final ValueChanged<String> onSelectJadwal;
  final VoidCallback onOpenDailyAttendance;

  const KaryawanHomeDashboardTab({
    super.key,
    required this.controller,
    required this.onSelectJadwal,
    required this.onOpenDailyAttendance,
  });

  @override
  State<KaryawanHomeDashboardTab> createState() =>
      _KaryawanHomeDashboardTabState();
}

class _KaryawanHomeDashboardTabState extends State<KaryawanHomeDashboardTab> {
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final UserSession user = widget.controller.currentUser!;
    final List<LaporanPresensi> riwayat =
        widget.controller.riwayatLaporanUserLogin;
    final int totalJadwal = widget.controller.daftarJadwal.length;
    final int jmlHadir = riwayat
        .where((LaporanPresensi l) => l.jenis == JenisKehadiran.hadir)
        .length;
    final int jmlIzin = riwayat
        .where((LaporanPresensi l) => l.jenis != JenisKehadiran.hadir)
        .length;
    final int persen = totalJadwal == 0
        ? 0
        : ((riwayat.length / totalJadwal) * 100).round().clamp(0, 100);
    final int totalPoin = widget.controller.totalPoinUserLogin;
    final DateTime today = DateTime.now();
    final String sapaan = today.hour < 11
        ? 'pagi'
        : today.hour < 15
            ? 'siang'
            : today.hour < 18
                ? 'sore'
                : 'malam';

    final List<LaporanPresensi> todayRecords = riwayat
        .where(
          (LaporanPresensi laporan) =>
              GpsUtils.isSameDay(laporan.waktuMasuk, today),
        )
        .toList()
      ..sort(
        (LaporanPresensi a, LaporanPresensi b) =>
            b.waktuMasuk.compareTo(a.waktuMasuk),
      );
    final LaporanPresensi? latestToday =
        todayRecords.isEmpty ? null : todayRecords.first;
    LaporanPresensi? activeToday;
    for (final LaporanPresensi laporan in todayRecords) {
      if (laporan.jenis == JenisKehadiran.hadir &&
          laporan.waktuKeluar == null) {
        activeToday = laporan;
        break;
      }
    }

    final List<JadwalKerjaShift> filtered =
        widget.controller.daftarJadwal.where((JadwalKerjaShift a) {
      final bool sudah = widget.controller.laporanUserUntukJadwal(a.id) != null;
      if (_filter == 'Belum Absen') {
        return !sudah;
      }
      if (_filter == 'Selesai') {
        return sudah;
      }
      return true;
    }).toList();

    return Container(
      color: const Color(0xFFF1F5F9),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF0F172A), Color(0xFF1E3A8A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: const Color(0xFF0F172A).withAlpha(35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'RUANG KERJA DIGITAL',
                              style: TextStyle(
                                color: Color(0xFFBFDBFE),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(height: 11),
                          Text(
                            'Selamat $sapaan,',
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.namaLengkap,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.calendar_today_rounded,
                                    color: Color(0xFFBFDBFE),
                                    size: 13,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    GpsUtils.formatTanggal(today),
                                    style: const TextStyle(
                                      color: Color(0xFFE2E8F0),
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.verified_user_rounded,
                                    color: Color(0xFF4ADE80),
                                    size: 14,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Presensi aman & terverifikasi',
                                    style: TextStyle(
                                      color: Color(0xFFDCFCE7),
                                      fontSize: 11.2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withAlpha(65),
                              width: 2,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: const Color(0xFF000000).withAlpha(60),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo_pt.jpeg',
                              fit: BoxFit.cover,
                              errorBuilder: (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) {
                                return Container(
                                  color: Colors.white.withAlpha(20),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    color: Color(0xFF4ADE80),
                                    size: 34,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'PresensiGPS',
                          style: TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _DailyAttendanceSummaryCard(
                latestToday: latestToday,
                activeToday: activeToday,
                onOpen: widget.onOpenDailyAttendance,
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final int columns = constraints.maxWidth >= 620 ? 4 : 2;
                  final double cardWidth =
                      (constraints.maxWidth - (columns - 1) * 12) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      SizedBox(
                        width: cardWidth,
                        child: _StatCard(
                          label: 'Hadir',
                          value: '$jmlHadir',
                          color: const Color(0xFF15803D),
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _StatCard(
                          label: 'Izin / Sakit',
                          value: '$jmlIzin',
                          color: const Color(0xFF1E3A8A),
                          icon: Icons.description_outlined,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _StatCard(
                          label: 'Capaian',
                          value: '$persen%',
                          color: const Color(0xFF0F766E),
                          icon: Icons.pie_chart_outline_rounded,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _StatCard(
                          label: 'Poin',
                          value: '$totalPoin',
                          color: const Color(0xFFB45309),
                          icon: Icons.stars_rounded,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final Widget title = const Text(
                    'Jadwal Shift & Kegiatan Kantor',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  );
                  final Widget chips = Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <String>['Semua', 'Belum Absen', 'Selesai']
                        .map((String f) {
                      final bool active = _filter == f;
                      return ChoiceChip(
                        label: Text(
                          f,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                        selected: active,
                        selectedColor: const Color(0xFF1E3A8A),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: active
                              ? const Color(0xFF1E3A8A)
                              : const Color(0xFFCBD5E1),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _filter = f),
                      );
                    }).toList(),
                  );

                  if (constraints.maxWidth >= 600) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(child: title),
                        const SizedBox(width: 12),
                        chips,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      title,
                      const SizedBox(height: 8),
                      chips,
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons.event_available_rounded,
                          size: 32,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tidak ada jadwal pada filter ini.',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...filtered.map((JadwalKerjaShift jadwal) {
                  final LaporanPresensi? lap =
                      widget.controller.laporanUserUntukJadwal(jadwal.id);
                  final bool isHadir =
                      lap != null && lap.jenis == JenisKehadiran.hadir;
                  final Color actionColor = isHadir
                      ? const Color(0xFF15803D)
                      : (jadwal.sesiDibuka || lap != null
                          ? const Color(0xFF1E3A8A)
                          : const Color(0xFF64748B));
                  final String actionLabel = lap != null
                      ? (isHadir
                          ? (lap.waktuKeluar != null
                              ? 'Lihat Bukti Presensi'
                              : 'Lihat Bukti / Check-Out')
                          : 'Lihat Bukti Pengajuan')
                      : 'Buka Menu Presensi';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                SoftBadge.blue(
                                  '${jadwal.id} • ${jadwal.kategori}',
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    if (jadwal.spotCheckAktif)
                                      SoftBadge.purple(
                                        'Spot-Check',
                                        icon: Icons.radar_rounded,
                                      ),
                                    if (lap != null)
                                      if (lap.jenis == JenisKehadiran.izin)
                                        SoftBadge.blue(
                                          'Izin (+${lap.poinDisiplin} Pts)',
                                          icon: Icons.description_outlined,
                                        )
                                      else if (lap.jenis ==
                                          JenisKehadiran.sakit)
                                        SoftBadge.amber(
                                          'Sakit (+${lap.poinDisiplin} Pts)',
                                          icon: Icons.medical_services_outlined,
                                        )
                                      else
                                        SoftBadge.green(
                                          lap.waktuKeluar != null
                                              ? 'Tuntas (+${lap.poinDisiplin} Pts)'
                                              : 'Hadir (+${lap.poinDisiplin} Pts)',
                                          icon: Icons.verified_rounded,
                                        )
                                    else if (!jadwal.sesiDibuka)
                                      SoftBadge.red('Ditutup')
                                    else
                                      SoftBadge.amber('Belum Absen'),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              jadwal.namaKegiatan,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            KeyValueRow(
                              label: 'Lokasi',
                              value: jadwal.lokasi,
                            ),
                            KeyValueRow(
                              label: 'Jadwal',
                              value:
                                  '${GpsUtils.formatTanggal(jadwal.tanggal)} • ${GpsUtils.formatJam(jadwal.jamMulai)} – ${GpsUtils.formatJam(jadwal.jamSelesai)}',
                            ),
                            KeyValueRow(
                              label: 'Batas Radius',
                              value:
                                  'Maks. ${jadwal.radiusMeter.toInt()}m • ${jadwal.sesiDibuka ? 'Sesi Dibuka' : 'Sesi Ditutup'}',
                              valueColor: jadwal.sesiDibuka
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB91C1C),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            LayoutBuilder(
                              builder: (
                                BuildContext context,
                                BoxConstraints btnConstraints,
                              ) {
                                final Widget button = ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: actionColor,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                  onPressed: () =>
                                      widget.onSelectJadwal(jadwal.id),
                                  icon: Icon(
                                    lap != null
                                        ? Icons.verified_user_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    actionLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                );

                                if (btnConstraints.maxWidth >= 520) {
                                  return Align(
                                    alignment: Alignment.centerRight,
                                    child: button,
                                  );
                                }
                                return SizedBox(
                                  width: double.infinity,
                                  child: button,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyAttendanceSummaryCard extends StatelessWidget {
  final LaporanPresensi? latestToday;
  final LaporanPresensi? activeToday;
  final VoidCallback onOpen;

  const _DailyAttendanceSummaryCard({
    required this.latestToday,
    required this.activeToday,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final LaporanPresensi? active = activeToday;
    final LaporanPresensi? latest = latestToday;

    final Color statusColor = active != null
        ? const Color(0xFF15803D)
        : latest == null
            ? const Color(0xFFB45309)
            : const Color(0xFF1E3A8A);
    final Color softBg = active != null
        ? const Color(0xFFDCFCE7)
        : latest == null
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFDBEAFE);
    final IconData statusIcon = active != null
        ? Icons.work_history_rounded
        : latest == null
            ? Icons.schedule_rounded
            : latest.jenis == JenisKehadiran.izin
                ? Icons.description_outlined
                : latest.jenis == JenisKehadiran.sakit
                    ? Icons.medical_services_outlined
                    : Icons.task_alt_rounded;

    final String status;
    final String detail;
    if (active != null) {
      status = 'Sedang Bekerja';
      detail =
          'Masuk ${GpsUtils.formatJamSingkat(active.waktuMasuk)} • Check-out belum tercatat';
    } else if (latest == null) {
      status = 'Belum Presensi Hari Ini';
      detail = 'Catat kehadiran Anda dengan GPS atau QR kantor.';
    } else if (latest.jenis == JenisKehadiran.izin) {
      status = 'Izin Tercatat';
      detail = 'Pengajuan izin hari ini sudah tersimpan.';
    } else if (latest.jenis == JenisKehadiran.sakit) {
      status = 'Sakit Tercatat';
      detail = 'Keterangan sakit hari ini sudah tersimpan.';
    } else {
      status = 'Presensi Hari Ini Selesai';
      detail = latest.waktuKeluar == null
          ? 'Masuk ${GpsUtils.formatJamSingkat(latest.waktuMasuk)}'
          : 'Masuk ${GpsUtils.formatJamSingkat(latest.waktuMasuk)} • Pulang ${GpsUtils.formatJamSingkat(latest.waktuKeluar!)}';
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(statusIcon, color: statusColor, size: 21),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'CATATAN HARI INI',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_outward_rounded,
                  color: Color(0xFF334155),
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KaryawanAbsensiHarianTab extends StatelessWidget {
  final PresensiController controller;
  final ValueChanged<String> onSelectJadwal;

  const KaryawanAbsensiHarianTab({
    super.key,
    required this.controller,
    required this.onSelectJadwal,
  });

  @override
  Widget build(BuildContext context) {
    const Color navyDark = Color(0xFF0F172A);
    const Color navyPrimary = Color(0xFF1E3A8A);
    const Color greenAccent = Color(0xFF15803D);
    const Color amberAccent = Color(0xFFB45309);
    const Color slateMuted = Color(0xFF64748B);

    const List<String> monthNames = <String>[
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MEI',
      'JUN',
      'JUL',
      'AGU',
      'SEP',
      'OKT',
      'NOV',
      'DES',
    ];
    const List<String> weekdayNames = <String>[
      'SENIN',
      'SELASA',
      'RABU',
      'KAMIS',
      'JUMAT',
      'SABTU',
      'MINGGU',
    ];

    final DateTime now = DateTime.now();
    final List<LaporanPresensi> todayRecords = controller
        .riwayatLaporanUserLogin
        .where(
          (LaporanPresensi item) => GpsUtils.isSameDay(item.waktuMasuk, now),
        )
        .toList()
      ..sort(
        (LaporanPresensi a, LaporanPresensi b) =>
            a.waktuMasuk.compareTo(b.waktuMasuk),
      );
    LaporanPresensi? activeRecord;
    for (final LaporanPresensi item in todayRecords) {
      if (item.jenis == JenisKehadiran.hadir && item.waktuKeluar == null) {
        activeRecord = item;
      }
    }

    JadwalKerjaShift? todaySchedule;
    final String? relatedScheduleId = activeRecord?.idJadwal ??
        (todayRecords.isEmpty ? null : todayRecords.last.idJadwal);
    for (final JadwalKerjaShift schedule in controller.daftarJadwal) {
      if (schedule.id == relatedScheduleId) {
        todaySchedule = schedule;
        break;
      }
    }
    if (todaySchedule == null) {
      for (final JadwalKerjaShift schedule in controller.daftarJadwal) {
        if (!GpsUtils.isSameDay(schedule.tanggal, now)) continue;
        todaySchedule ??= schedule;
        if (schedule.sesiDibuka) {
          todaySchedule = schedule;
          break;
        }
      }
    }

    JadwalKerjaShift? openFallback;
    if (todaySchedule == null) {
      for (final JadwalKerjaShift schedule in controller.daftarJadwal) {
        if (schedule.sesiDibuka) {
          openFallback = schedule;
          break;
        }
      }
    }

    final List<_AttendanceTimelineMoment> moments =
        <_AttendanceTimelineMoment>[];
    DateTime? firstCheckIn;
    int totalMinutes = 0;
    for (final LaporanPresensi item in todayRecords) {
      if (item.jenis == JenisKehadiran.hadir) {
        firstCheckIn ??= item.waktuMasuk;
        final DateTime end = item.waktuKeluar ?? now;
        if (end.isAfter(item.waktuMasuk)) {
          totalMinutes += end.difference(item.waktuMasuk).inMinutes;
        }
        moments.add(
          _AttendanceTimelineMoment(
            time: item.waktuMasuk,
            title: 'Mulai Kerja',
            detail: '${item.namaKegiatan} · ${item.metode}',
            color: greenAccent,
          ),
        );
        if (item.waktuKeluar != null) {
          moments.add(
            _AttendanceTimelineMoment(
              time: item.waktuKeluar!,
              title: 'Pulang',
              detail: item.laporanKinerja?.isNotEmpty == true
                  ? item.laporanKinerja!
                  : 'Shift selesai',
              color: navyPrimary,
            ),
          );
        }
      } else {
        final bool isSick = item.jenis == JenisKehadiran.sakit;
        moments.add(
          _AttendanceTimelineMoment(
            time: item.waktuMasuk,
            title: isSick ? 'Keterangan Sakit' : 'Pengajuan Izin',
            detail: item.catatan.isEmpty
                ? item.statusVerifikasi.name
                : item.catatan,
            color: isSick ? const Color(0xFFB91C1C) : amberAccent,
          ),
        );
      }
    }
    moments.sort(
      (_AttendanceTimelineMoment a, _AttendanceTimelineMoment b) =>
          a.time.compareTo(b.time),
    );

    final String status = activeRecord != null
        ? 'SHIFT SEDANG BERJALAN'
        : todayRecords.isEmpty
            ? 'BELUM ADA PRESENSI'
            : todayRecords.last.jenis == JenisKehadiran.sakit
                ? 'KETERANGAN SAKIT TERCATAT'
                : todayRecords.last.jenis == JenisKehadiran.izin
                    ? 'IZIN TERCATAT'
                    : 'SHIFT SELESAI';
    final Color statusDotColor = activeRecord != null
        ? const Color(0xFF4ADE80)
        : todayRecords.isEmpty
            ? const Color(0xFFFBBF24)
            : const Color(0xFF93C5FD);
    final String firstInText = firstCheckIn == null
        ? '--:--'
        : GpsUtils.formatJamSingkat(firstCheckIn);
    final String durationText = totalMinutes == 0
        ? '0 mnt'
        : '${totalMinutes ~/ 60}j ${totalMinutes % 60}m';

    final JadwalKerjaShift? activeSchedule = todaySchedule;
    final JadwalKerjaShift? nextOpenSchedule = openFallback;

    return Container(
      color: const Color(0xFFF1F5F9),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
            children: <Widget>[
              const Text(
                'RINGKASAN HARIAN  /  PRESENSI',
                style: TextStyle(
                  color: slateMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 11),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 20, 20, 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[navyDark, navyPrimary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: navyDark.withAlpha(35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(24),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'LEMBAR HARIAN',
                                  style: TextStyle(
                                    color: Color(0xFFBFDBFE),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Hari Ini',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${weekdayNames[now.weekday - 1]}  ·  ${GpsUtils.formatTanggal(now)}',
                                style: const TextStyle(
                                  color: Color(0xFFCBD5E1),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: <Widget>[
                              Text(
                                now.day.toString().padLeft(2, '0'),
                                style: const TextStyle(
                                  color: navyDark,
                                  fontSize: 26,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                monthNames[now.month - 1],
                                style: const TextStyle(
                                  color: navyPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Divider(
                        height: 1,
                        color: Colors.white.withAlpha(35),
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusDotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        Text(
                          '${todayRecords.length} catatan',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: <Widget>[
                    _DailyMetric(label: 'MASUK', value: firstInText),
                    _metricDivider(),
                    _DailyMetric(label: 'DURASI', value: durationText),
                    _metricDivider(),
                    _DailyMetric(
                      label: 'METODE',
                      value: todayRecords.isEmpty
                          ? '—'
                          : todayRecords.last.metode.split(' ').first,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Jejak Hari Ini',
                      style: TextStyle(
                        color: navyDark,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    todayRecords.isEmpty ? 'BELUM ADA' : 'WAKTU LOKAL · WIB',
                    style: const TextStyle(
                      color: slateMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: moments.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 14,
                        ),
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 21,
                              backgroundColor: Color(0xFFF1F5F9),
                              child: Icon(
                                Icons.history_toggle_off_rounded,
                                color: slateMuted,
                                size: 22,
                              ),
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Belum ada catatan presensi',
                                    style: TextStyle(
                                      color: navyDark,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Waktu masuk dan pulang akan muncul di sini setelah presensi tercatat.',
                                    style: TextStyle(
                                      color: slateMuted,
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: <Widget>[
                          for (int i = 0; i < moments.length; i++)
                            _AttendanceTimelineRow(
                              moment: moments[i],
                              isLast: i == moments.length - 1,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Agenda Shift',
                      style: TextStyle(
                        color: navyDark,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (activeSchedule != null)
                    activeSchedule.sesiDibuka
                        ? SoftBadge.green('Terbuka')
                        : SoftBadge.red('Ditutup'),
                ],
              ),
              const SizedBox(height: 10),
              if (activeSchedule != null)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        activeSchedule.namaKegiatan,
                        style: const TextStyle(
                          color: navyDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: slateMuted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${GpsUtils.formatJam(activeSchedule.jamMulai)} – ${GpsUtils.formatJam(activeSchedule.jamSelesai)}  ·  ${activeSchedule.lokasi}',
                              style: const TextStyle(
                                color: slateMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ElevatedButton.icon(
                          onPressed: () => onSelectJadwal(activeSchedule.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navyPrimary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                          ),
                          label: Text(
                            activeRecord != null
                                ? 'Lanjutkan Shift'
                                : todayRecords.isEmpty
                                    ? 'Buka Presensi'
                                    : 'Lihat Detail Presensi',
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: Color(0xFFEFF6FF),
                            child: Icon(
                              Icons.event_busy_outlined,
                              color: navyPrimary,
                              size: 20,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Belum ada agenda shift untuk hari ini.',
                            style: TextStyle(
                              color: slateMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (nextOpenSchedule != null)
                        ElevatedButton.icon(
                          onPressed: () => onSelectJadwal(nextOpenSchedule.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navyPrimary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          icon: const Icon(Icons.my_location_rounded, size: 15),
                          label: Text(
                            'Buka Shift Aktif (${nextOpenSchedule.id})',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricDivider() => Container(
        width: 1,
        height: 32,
        color: const Color(0xFFE2E8F0),
        margin: const EdgeInsets.symmetric(horizontal: 8),
      );
}

class _DailyMetric extends StatelessWidget {
  final String label;
  final String value;

  const _DailyMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _AttendanceTimelineMoment {
  final DateTime time;
  final String title;
  final String detail;
  final Color color;

  const _AttendanceTimelineMoment({
    required this.time,
    required this.title,
    required this.detail,
    required this.color,
  });
}

class _AttendanceTimelineRow extends StatelessWidget {
  final _AttendanceTimelineMoment moment;
  final bool isLast;

  const _AttendanceTimelineRow({
    required this.moment,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 22,
              child: Column(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: moment.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: const Color(0xFFE2E8F0),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 2 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            moment.title,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          GpsUtils.formatJamSingkat(moment.time),
                          style: TextStyle(
                            color: moment.color,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      moment.detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.2,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}