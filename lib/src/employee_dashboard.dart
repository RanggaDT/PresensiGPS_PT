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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFF10243A), Color(0xFF174A63)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFF123B52).withAlpha(28),
                blurRadius: 18,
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
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(20),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'RUANG KERJA DIGITAL',
                        style: TextStyle(
                          color: Color(0xFFB9E6DC),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Selamat ${DateTime.now().hour < 11 ? 'pagi' : DateTime.now().hour < 15 ? 'siang' : DateTime.now().hour < 18 ? 'sore' : 'malam'},',
                      style: const TextStyle(
                        color: Color(0xFFD6E5EB),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.namaLengkap.split(' ').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      GpsUtils.formatTanggal(DateTime.now()),
                      style: const TextStyle(
                        color: Color(0xFFB9CED8),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: <Widget>[
                        Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFF69D4AE),
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Presensi aman & terverifikasi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFD6E5EB),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const SizedBox(
                width: 132,
                height: 132,
                child: OfficeScene(),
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
            final int columns = constraints.maxWidth >= 600 ? 4 : 2;
            final double cardWidth =
                (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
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
                    label: 'Izin',
                    value: '$jmlIzin',
                    color: const Color(0xFF1D4ED8),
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
                    color: const Color(0xFF6D28D9),
                    icon: Icons.stars_rounded,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Jadwal Shift & Rapat Kantor',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children:
                  <String>['Semua', 'Belum Absen', 'Selesai'].map((String f) {
                final bool active = _filter == f;
                return ChoiceChip(
                  label: Text(
                    f,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                  selected: active,
                  selectedColor: const Color(0xFF1E3A8A),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filter = f),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Tidak ada jadwal pada filter ini.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            ),
          )
        else
          ...filtered.map((JadwalKerjaShift jadwal) {
            final LaporanPresensi? lap =
                widget.controller.laporanUserUntukJadwal(jadwal.id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          SoftBadge.blue('${jadwal.id} • ${jadwal.kategori}'),
                          Row(
                            children: <Widget>[
                              if (jadwal.spotCheckAktif) ...<Widget>[
                                SoftBadge.purple(
                                  'Spot-Check',
                                  icon: Icons.radar_rounded,
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (lap != null)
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
                      const SizedBox(height: 8),
                      Text(
                        jadwal.namaKegiatan,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      KeyValueRow(label: 'Lokasi', value: jadwal.lokasi),
                      KeyValueRow(
                        label: 'Jadwal',
                        value:
                            '${GpsUtils.formatTanggal(jadwal.tanggal)} • ${GpsUtils.formatJam(jadwal.jamMulai)} – ${GpsUtils.formatJam(jadwal.jamSelesai)}',
                      ),
                      KeyValueRow(
                        label: 'Radius & Kuorum',
                        value:
                            'Maks ${jadwal.radiusMeter.toInt()}m • ${jadwal.suaraVoting.length} Suara',
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: lap != null
                                ? const Color(0xFF15803D)
                                : (jadwal.sesiDibuka
                                    ? const Color(0xFF1E3A8A)
                                    : const Color(0xFF64748B)),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => widget.onSelectJadwal(jadwal.id),
                          icon: Icon(
                            lap != null
                                ? Icons.verified_user_rounded
                                : Icons.arrow_forward_rounded,
                            size: 16,
                          ),
                          label: Text(
                            lap != null
                                ? 'Lihat Bukti / Check-Out'
                                : 'Buka Menu Presensi',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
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
    final Color statusColor = activeToday != null
        ? const Color(0xFF15803D)
        : latestToday == null
            ? const Color(0xFFB45309)
            : const Color(0xFF1D4ED8);
    final String status;
    final String detail;

    if (activeToday != null) {
      status = 'Sedang bekerja';
      detail =
          'Masuk ${GpsUtils.formatJamSingkat(activeToday!.waktuMasuk)} • Check-out belum tercatat';
    } else if (latestToday == null) {
      status = 'Belum presensi hari ini';
      detail = 'Catat kehadiran dengan GPS atau QR kantor.';
    } else if (latestToday!.jenis == JenisKehadiran.izin) {
      status = 'Izin tercatat';
      detail = 'Pengajuan hari ini sudah tersimpan.';
    } else if (latestToday!.jenis == JenisKehadiran.sakit) {
      status = 'Sakit tercatat';
      detail = 'Pengajuan hari ini sudah tersimpan.';
    } else {
      status = 'Presensi hari ini selesai';
      detail = latestToday!.waktuKeluar == null
          ? 'Masuk ${GpsUtils.formatJamSingkat(latestToday!.waktuMasuk)}'
          : 'Masuk ${GpsUtils.formatJamSingkat(latestToday!.waktuMasuk)} • Pulang ${GpsUtils.formatJamSingkat(latestToday!.waktuKeluar!)}';
    }

    return Material(
      color: const Color(0xFFFFFBF2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE7DDC9)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 3,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'CATATAN HARI INI',
                      style: TextStyle(
                        color: Color(0xFF786D58),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF6D675D),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_outward_rounded,
                color: Color(0xFF344A42),
                size: 19,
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
    const Color paper = Color(0xFFF3EFE5);
    const Color ink = Color(0xFF203A34);
    const Color rust = Color(0xFFB84F37);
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
            title: 'Mulai kerja',
            detail: '${item.namaKegiatan} · ${item.metode}',
            color: ink,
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
              color: rust,
            ),
          );
        }
      } else {
        final bool isSick = item.jenis == JenisKehadiran.sakit;
        moments.add(
          _AttendanceTimelineMoment(
            time: item.waktuMasuk,
            title: isSick ? 'Keterangan sakit' : 'Pengajuan izin',
            detail: item.catatan.isEmpty
                ? item.statusVerifikasi.name
                : item.catatan,
            color: isSick ? rust : const Color(0xFF94703D),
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
    final String firstInText = firstCheckIn == null
        ? '--:--'
        : GpsUtils.formatJamSingkat(firstCheckIn);
    final String durationText = totalMinutes == 0
        ? '0 mnt'
        : '${totalMinutes ~/ 60}j ${totalMinutes % 60}m';

    return Container(
      color: paper,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        children: <Widget>[
          const Text(
            'BUKU KERJA  /  PRESENSI',
            style: TextStyle(
              color: Color(0xFF807763),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
            decoration: const BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(5),
                bottomLeft: Radius.circular(5),
                bottomRight: Radius.circular(24),
              ),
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
                          const Text(
                            'LEMBAR HARIAN',
                            style: TextStyle(
                              color: Color(0xFFC9D2B8),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Hari ini',
                            style: TextStyle(
                              color: Color(0xFFF6F0E3),
                              fontFamily: 'Georgia',
                              fontSize: 31,
                              height: 1,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${weekdayNames[now.weekday - 1]}  ·  ${GpsUtils.formatTanggal(now)}',
                            style: const TextStyle(
                              color: Color(0xFFD4D9C9),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 66,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: rust,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            now.day.toString().padLeft(2, '0'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Georgia',
                              fontSize: 27,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            monthNames[now.month - 1],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: Color(0xFF4A6258)),
                ),
                Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: activeRecord == null
                            ? const Color(0xFFD4A65F)
                            : const Color(0xFF9BC7A5),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: Color(0xFFF6F0E3),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Text(
                      '${todayRecords.length} catatan',
                      style: const TextStyle(
                        color: Color(0xFFCAD2C4),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF2),
              border: Border.all(color: const Color(0xFFE3DAC8)),
              borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 23),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Jejak hari ini',
                  style: TextStyle(
                    color: ink,
                    fontFamily: 'Georgia',
                    fontSize: 22,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Text(
                todayRecords.isEmpty ? 'KOSONG' : 'WAKTU LOKAL · WIB',
                style: const TextStyle(
                  color: Color(0xFF807763),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 15, 14, 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF2),
              border: Border.all(color: const Color(0xFFE3DAC8)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: moments.isEmpty
                ? const Padding(
                    padding: EdgeInsets.fromLTRB(4, 10, 4, 16),
                    child: Text(
                      'Belum ada catatan. Waktu masuk dan pulang akan muncul di sini setelah presensi tercatat.',
                      style: TextStyle(
                        color: Color(0xFF716B5F),
                        fontSize: 12,
                        height: 1.45,
                      ),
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
          const SizedBox(height: 19),
          if (todaySchedule != null) ...<Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Agenda shift',
                    style: TextStyle(
                      color: ink,
                      fontFamily: 'Georgia',
                      fontSize: 20,
                    ),
                  ),
                ),
                Text(
                  todaySchedule.sesiDibuka ? 'TERBUKA' : 'DITUTUP',
                  style: TextStyle(
                    color: todaySchedule.sesiDibuka
                        ? const Color(0xFF3D755A)
                        : const Color(0xFF9A5A43),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E9D9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    todaySchedule.namaKegiatan,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${GpsUtils.formatJam(todaySchedule.jamMulai)} – ${GpsUtils.formatJam(todaySchedule.jamSelesai)}  ·  ${todaySchedule.lokasi}',
                    style: const TextStyle(
                      color: Color(0xFF56645A),
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => onSelectJadwal(todaySchedule!.id),
                      style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: const Color(0xFFF6F0E3),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        activeRecord != null
                            ? 'Lanjutkan shift'
                            : todayRecords.isEmpty
                                ? 'Buka presensi'
                                : 'Lihat detail presensi',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE3DAC8)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Belum ada agenda shift untuk hari ini.',
                style: TextStyle(
                  color: Color(0xFF716B5F),
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metricDivider() => Container(
        width: 1,
        height: 30,
        color: const Color(0xFFE3DAC8),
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
                color: Color(0xFF807763),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF203A34),
                fontSize: 13,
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
                        width: 1,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: const Color(0xFFD8D0BF),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            moment.title,
                            style: const TextStyle(
                              color: Color(0xFF203A34),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          GpsUtils.formatJamSingkat(moment.time),
                          style: TextStyle(
                            color: moment.color,
                            fontSize: 11,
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
                        color: Color(0xFF716B5F),
                        fontSize: 10.5,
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withAlpha(18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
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
