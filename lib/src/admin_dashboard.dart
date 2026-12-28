part of '../main.dart';

// ============================================================================
// 8A. DASHBOARD ENTERPRISE HRD (KPI, TIMELINE, GRAFIK, AKTIVITAS, LIVE MONITOR)
// ============================================================================

enum _TimelineStatus {
  hadir,
  terlambat,
  izinCuti,
  belumPresensi,
}

class _EmployeeTimelineEntry {
  final DataKaryawan employee;
  final LaporanPresensi? report;
  final _TimelineStatus status;
  final int? lateMinutes;

  const _EmployeeTimelineEntry({
    required this.employee,
    required this.report,
    required this.status,
    this.lateMinutes,
  });
}

class _DailyChartBucket {
  final String label;
  final int hadir;
  final int izinSakit;

  const _DailyChartBucket({
    required this.label,
    required this.hadir,
    required this.izinSakit,
  });
}

class _MonthlyLateBucket {
  final String label;
  final int lateCount;

  const _MonthlyLateBucket({
    required this.label,
    required this.lateCount,
  });
}

class AdminDashboardView extends StatefulWidget {
  final PresensiController controller;
  final VoidCallback onOpenLiveMonitor;

  const AdminDashboardView({
    super.key,
    required this.controller,
    required this.onOpenLiveMonitor,
  });

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedDivision = 'Semua Divisi';
  _TimelineStatus? _statusFilter;
  bool _showAllTimeline = false;
  bool _refreshing = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await widget.controller.refreshData();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  JadwalKerjaShift? _scheduleForId(String idJadwal) {
    for (final JadwalKerjaShift s in widget.controller.daftarJadwal) {
      if (s.id == idJadwal) return s;
    }
    return null;
  }

  int _lateMinutesForReport(LaporanPresensi report, JadwalKerjaShift fallback) {
    if (report.jenis != JenisKehadiran.hadir ||
        report.statusVerifikasi == StatusVerifikasi.ditolak) {
      return 0;
    }
    final JadwalKerjaShift schedule =
        _scheduleForId(report.idJadwal) ?? fallback;
    final int startMinutes = GpsUtils.toMinutes(schedule.jamMulai);
    final int checkInMinutes =
        report.waktuMasuk.hour * 60 + report.waktuMasuk.minute;
    final int diff = checkInMinutes - startMinutes;
    return diff > 0 ? diff : 0;
  }

  List<_DailyChartBucket> _buildWeeklyBuckets(DateTime today) {
    const List<String> dayNames = <String>[
      'Sen',
      'Sel',
      'Rab',
      'Kam',
      'Jum',
      'Sab',
      'Min',
    ];
    final DateTime baseToday = DateTime(today.year, today.month, today.day);
    final List<_DailyChartBucket> buckets = <_DailyChartBucket>[];

    for (int offset = 6; offset >= 0; offset--) {
      final DateTime day = baseToday.subtract(Duration(days: offset));
      final Set<String> hadirNips = <String>{};
      final Set<String> izinNips = <String>{};

      for (final LaporanPresensi r in widget.controller.daftarLaporan) {
        if (!GpsUtils.isSameDay(r.waktuMasuk, day) ||
            r.statusVerifikasi == StatusVerifikasi.ditolak) {
          continue;
        }
        if (r.jenis == JenisKehadiran.hadir) {
          hadirNips.add(r.nip);
        } else {
          izinNips.add(r.nip);
        }
      }

      buckets.add(
        _DailyChartBucket(
          label: dayNames[day.weekday - 1],
          hadir: hadirNips.length,
          izinSakit: izinNips.length,
        ),
      );
    }
    return buckets;
  }

  List<_MonthlyLateBucket> _buildMonthlyLateBuckets(
    DateTime today,
    JadwalKerjaShift fallbackSchedule,
  ) {
    const List<String> monthNames = <String>[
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
    final List<_MonthlyLateBucket> buckets = <_MonthlyLateBucket>[];
    for (int offset = 5; offset >= 0; offset--) {
      final DateTime monthDate = DateTime(today.year, today.month - offset, 1);
      int lateCount = 0;
      for (final LaporanPresensi r in widget.controller.daftarLaporan) {
        if (r.waktuMasuk.year == monthDate.year &&
            r.waktuMasuk.month == monthDate.month &&
            _lateMinutesForReport(r, fallbackSchedule) > 0) {
          lateCount++;
        }
      }
      buckets.add(
        _MonthlyLateBucket(
          label: monthNames[monthDate.month - 1],
          lateCount: lateCount,
        ),
      );
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final DateTime today = DateTime.now();
    final List<DataKaryawan> employees = widget.controller.databaseKaryawan;
    final List<LaporanPresensi> reports = widget.controller.daftarLaporan;
    final JadwalKerjaShift activeSchedule =
        widget.controller.daftarJadwal.firstWhere(
      (JadwalKerjaShift j) => GpsUtils.isSameDay(j.tanggal, today),
      orElse: () => widget.controller.selectedJadwal,
    );

    final Map<String, LaporanPresensi> todayByNip = <String, LaporanPresensi>{};
    for (final LaporanPresensi r in reports) {
      if (!GpsUtils.isSameDay(r.waktuMasuk, today) ||
          r.statusVerifikasi == StatusVerifikasi.ditolak) {
        continue;
      }
      final LaporanPresensi? existing = todayByNip[r.nip];
      if (existing == null || r.waktuMasuk.isAfter(existing.waktuMasuk)) {
        todayByNip[r.nip] = r;
      }
    }

    int hadirCount = 0;
    int terlambatCount = 0;
    int izinCutiCount = 0;
    int belumPresensiCount = 0;

    final List<_EmployeeTimelineEntry> allEntries = <_EmployeeTimelineEntry>[];
    final Set<String> divisions = <String>{'Semua Divisi'};

    for (final DataKaryawan emp in employees) {
      divisions.add(emp.divisi);
      final LaporanPresensi? rep = todayByNip[emp.nip];
      if (rep == null) {
        belumPresensiCount++;
        allEntries.add(
          _EmployeeTimelineEntry(
            employee: emp,
            report: null,
            status: _TimelineStatus.belumPresensi,
          ),
        );
      } else if (rep.jenis == JenisKehadiran.izin ||
          rep.jenis == JenisKehadiran.sakit) {
        izinCutiCount++;
        allEntries.add(
          _EmployeeTimelineEntry(
            employee: emp,
            report: rep,
            status: _TimelineStatus.izinCuti,
          ),
        );
      } else {
        hadirCount++;
        final int lateMins = _lateMinutesForReport(rep, activeSchedule);
        if (lateMins > 0) {
          terlambatCount++;
          allEntries.add(
            _EmployeeTimelineEntry(
              employee: emp,
              report: rep,
              status: _TimelineStatus.terlambat,
              lateMinutes: lateMins,
            ),
          );
        } else {
          allEntries.add(
            _EmployeeTimelineEntry(
              employee: emp,
              report: rep,
              status: _TimelineStatus.hadir,
            ),
          );
        }
      }
    }

    final String query = _searchCtrl.text.trim().toLowerCase();
    final List<_EmployeeTimelineEntry> filteredEntries =
        allEntries.where((_EmployeeTimelineEntry item) {
      if (_selectedDivision != 'Semua Divisi' &&
          item.employee.divisi != _selectedDivision) {
        return false;
      }
      if (_statusFilter != null && item.status != _statusFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final bool matchName =
            item.employee.namaLengkap.toLowerCase().contains(query);
        final bool matchNip = item.employee.nip.toLowerCase().contains(query);
        if (!matchName && !matchNip) return false;
      }
      return true;
    }).toList();

    final List<_EmployeeTimelineEntry> visibleTimeline = _showAllTimeline
        ? filteredEntries
        : filteredEntries.take(8).toList();

    final List<_DailyChartBucket> weeklyBuckets = _buildWeeklyBuckets(today);
    final List<_MonthlyLateBucket> monthlyLateBuckets =
        _buildMonthlyLateBuckets(today, activeSchedule);

    final List<LaporanPresensi> recentActivities =
        List<LaporanPresensi>.from(reports)
          ..sort((LaporanPresensi a, LaporanPresensi b) =>
              b.waktuMasuk.compareTo(a.waktuMasuk));

    final int totalEmployees = employees.length;
    String pct(int count) {
      if (totalEmployees == 0) return '0%';
      return '${((count / totalEmployees) * 100).round()}%';
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildHeader(today, activeSchedule),
            const SizedBox(height: 16),
            _buildKpiSection(
              totalEmployees: totalEmployees,
              hadirCount: hadirCount,
              terlambatCount: terlambatCount,
              izinCutiCount: izinCutiCount,
              belumPresensiCount: belumPresensiCount,
              pct: pct,
            ),
            const SizedBox(height: 16),
            _buildTimelineCard(
              divisions: divisions.toList(),
              filteredCount: filteredEntries.length,
              visibleEntries: visibleTimeline,
              schedule: activeSchedule,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool twoColumns = constraints.maxWidth >= 860;
                final Widget weeklyCard = _buildWeeklyChartCard(weeklyBuckets);
                final Widget lateCard =
                    _buildMonthlyLateChartCard(monthlyLateBuckets);
                if (twoColumns) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: weeklyCard),
                      const SizedBox(width: 16),
                      Expanded(child: lateCard),
                    ],
                  );
                }
                return Column(
                  children: <Widget>[
                    weeklyCard,
                    const SizedBox(height: 16),
                    lateCard,
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool twoColumns = constraints.maxWidth >= 860;
                final Widget activityCard =
                    _buildRecentActivityCard(recentActivities.take(7).toList());
                final Widget liveCard =
                    _buildLiveMonitorSummaryCard(activeSchedule, hadirCount);
                if (twoColumns) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(flex: 3, child: activityCard),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: liveCard),
                    ],
                  );
                }
                return Column(
                  children: <Widget>[
                    liveCard,
                    const SizedBox(height: 16),
                    activityCard,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(DateTime today, JadwalKerjaShift schedule) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EAF1)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Attendance Dashboard',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${GpsUtils.formatTanggal(today)} • ${schedule.namaKegiatan} '
                '(${GpsUtils.formatJam(schedule.jamMulai)} – '
                '${GpsUtils.formatJam(schedule.jamSelesai)})',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: schedule.sesiDibuka
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: schedule.sesiDibuka
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      schedule.sesiDibuka ? 'Sesi Shift Aktif' : 'Sesi Tutup',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: schedule.sesiDibuka
                            ? const Color(0xFF166534)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _refreshing ? null : _handleRefresh,
                icon: _refreshing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiSection({
    required int totalEmployees,
    required int hadirCount,
    required int terlambatCount,
    required int izinCutiCount,
    required int belumPresensiCount,
    required String Function(int) pct,
  }) {
    final List<Widget> cards = <Widget>[
      _KpiMetricCard(
        title: 'Total Karyawan',
        value: '$totalEmployees',
        subtitle: 'Terdaftar di sistem',
        icon: Icons.groups_rounded,
        accentColor: const Color(0xFF1D4ED8),
        badgeBg: const Color(0xFFEFF6FF),
      ),
      _KpiMetricCard(
        title: 'Hadir Hari Ini',
        value: '$hadirCount',
        subtitle: '${pct(hadirCount)} dari total',
        icon: Icons.check_circle_rounded,
        accentColor: const Color(0xFF16A34A),
        badgeBg: const Color(0xFFDCFCE7),
      ),
      _KpiMetricCard(
        title: 'Terlambat',
        value: '$terlambatCount',
        subtitle: '${pct(terlambatCount)} melewati jam masuk',
        icon: Icons.schedule_rounded,
        accentColor: const Color(0xFFD97706),
        badgeBg: const Color(0xFFFEF3C7),
      ),
      _KpiMetricCard(
        title: 'Izin / Cuti',
        value: '$izinCutiCount',
        subtitle: '${pct(izinCutiCount)} izin atau sakit',
        icon: Icons.event_busy_rounded,
        accentColor: const Color(0xFF7C3AED),
        badgeBg: const Color(0xFFF3E8FF),
      ),
      _KpiMetricCard(
        title: 'Belum Presensi',
        value: '$belumPresensiCount',
        subtitle: '${pct(belumPresensiCount)} belum check-in',
        icon: Icons.person_off_rounded,
        accentColor: const Color(0xFFDC2626),
        badgeBg: const Color(0xFFFEE2E2),
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= 1020
            ? 5
            : width >= 680
                ? 3
                : 2;
        const double spacing = 12;
        final double itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((Widget card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildTimelineCard({
    required List<String> divisions,
    required int filteredCount,
    required List<_EmployeeTimelineEntry> visibleEntries,
    required JadwalKerjaShift schedule,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Attendance Timeline Hari Ini',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Menampilkan $filteredCount karyawan terhadap jam kerja '
                      '${GpsUtils.formatJam(schedule.jamMulai)} – '
                      '${GpsUtils.formatJam(schedule.jamSelesai)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 200,
                      height: 38,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(fontSize: 12.5),
                        decoration: InputDecoration(
                          hintText: 'Cari nama / NIP...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 0,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: divisions.contains(_selectedDivision)
                              ? _selectedDivision
                              : 'Semua Divisi',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.w600,
                          ),
                          items: divisions
                              .map(
                                (String div) => DropdownMenuItem<String>(
                                  value: div,
                                  child: Text(div),
                                ),
                              )
                              .toList(),
                          onChanged: (String? value) {
                            if (value != null) {
                              setState(() => _selectedDivision = value);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _buildStatusFilterChip('Semua', null),
                _buildStatusFilterChip('Hadir', _TimelineStatus.hadir),
                _buildStatusFilterChip('Terlambat', _TimelineStatus.terlambat),
                _buildStatusFilterChip('Izin/Cuti', _TimelineStatus.izinCuti),
                _buildStatusFilterChip(
                  'Belum Presensi',
                  _TimelineStatus.belumPresensi,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (visibleEntries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'Tidak ada data karyawan sesuai filter.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                ),
              )
            else ...<Widget>[
              _buildTimelineAxisHeader(),
              const Divider(height: 16, color: Color(0xFFE5EAF1)),
              ...visibleEntries.map(
                (_EmployeeTimelineEntry entry) =>
                    _buildTimelineRow(entry, schedule),
              ),
            ],
            if (filteredCount > 8) ...<Widget>[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _showAllTimeline = !_showAllTimeline),
                  icon: Icon(
                    _showAllTimeline
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                  label: Text(
                    _showAllTimeline
                        ? 'Tampilkan ringkas'
                        : 'Lihat semua ($filteredCount karyawan)',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusFilterChip(String label, _TimelineStatus? status) {
    final bool selected = _statusFilter == status;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _statusFilter = status),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? const Color(0xFF1D4ED8) : const Color(0xFF475569),
      ),
      selectedColor: const Color(0xFFEFF6FF),
      backgroundColor: const Color(0xFFF8FAFC),
      side: BorderSide(
        color: selected ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0),
      ),
    );
  }

  Widget _buildTimelineAxisHeader() {
    const List<String> hours = <String>[
      '07:00',
      '09:00',
      '11:00',
      '13:00',
      '15:00',
      '17:00',
      '19:00',
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 620) {
          return const SizedBox.shrink();
        }
        return Row(
          children: <Widget>[
            const SizedBox(
              width: 210,
              child: Text(
                'Karyawan',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(
              width: 115,
              child: Text(
                'Status',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: hours
                    .map(
                      (String h) => Text(
                        h,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTimelineRow(
    _EmployeeTimelineEntry entry,
    JadwalKerjaShift schedule,
  ) {
    final Color statusColor;
    final Color statusBg;
    final String statusLabel;

    switch (entry.status) {
      case _TimelineStatus.hadir:
        statusColor = const Color(0xFF16A34A);
        statusBg = const Color(0xFFDCFCE7);
        statusLabel = 'Hadir';
      case _TimelineStatus.terlambat:
        statusColor = const Color(0xFFD97706);
        statusBg = const Color(0xFFFEF3C7);
        statusLabel = 'Telat ${entry.lateMinutes ?? 0}m';
      case _TimelineStatus.izinCuti:
        statusColor = const Color(0xFF7C3AED);
        statusBg = const Color(0xFFF3E8FF);
        statusLabel = entry.report?.jenis == JenisKehadiran.sakit
            ? 'Sakit'
            : 'Izin/Cuti';
      case _TimelineStatus.belumPresensi:
        statusColor = const Color(0xFFDC2626);
        statusBg = const Color(0xFFFEE2E2);
        statusLabel = 'Belum Absen';
    }

    final String initials = entry.employee.namaLengkap
        .trim()
        .split(RegExp(r'\s+'))
        .where((String s) => s.isNotEmpty)
        .take(2)
        .map((String s) => s[0].toUpperCase())
        .join();

    final Widget employeeInfo = Row(
      children: <Widget>[
        CircleAvatar(
          radius: 16,
          backgroundColor: const Color(0xFFEFF6FF),
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                entry.employee.namaLengkap,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                '${entry.employee.nip} • ${entry.employee.divisi}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final Widget statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statusLabel,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: statusColor,
        ),
      ),
    );

    final Widget timelineBar = _TimelineProgressBar(
      entry: entry,
      schedule: schedule,
      accentColor: statusColor,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9)),
        ),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: employeeInfo),
                    const SizedBox(width: 8),
                    statusBadge,
                  ],
                ),
                const SizedBox(height: 8),
                timelineBar,
              ],
            );
          }
          return Row(
            children: <Widget>[
              SizedBox(width: 210, child: employeeInfo),
              SizedBox(
                width: 115,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: statusBadge,
                ),
              ),
              Expanded(child: timelineBar),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWeeklyChartCard(List<_DailyChartBucket> buckets) {
    int maxVal = 1;
    for (final _DailyChartBucket b in buckets) {
      final int total = b.hadir + b.izinSakit;
      if (total > maxVal) maxVal = total;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Grafik Kehadiran Mingguan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '7 hari terakhir',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                Row(
                  children: <Widget>[
                    _chartLegend(const Color(0xFF1D4ED8), 'Hadir'),
                    const SizedBox(width: 10),
                    _chartLegend(const Color(0xFF7C3AED), 'Izin/Sakit'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 170,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: buckets.map((_DailyChartBucket b) {
                  final double hadirRatio = b.hadir / maxVal;
                  final double izinRatio = b.izinSakit / maxVal;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            '${b.hadir + b.izinSakit}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: LayoutBuilder(
                                builder: (
                                  BuildContext context,
                                  BoxConstraints c,
                                ) {
                                  final double available = c.maxHeight;
                                  final double izinH = available * izinRatio;
                                  final double hadirH = available * hadirRatio;
                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      if (izinH > 0)
                                        Container(
                                          width: 24,
                                          height: izinH.clamp(4.0, available),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF7C3AED),
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(6),
                                            ),
                                          ),
                                        ),
                                      Container(
                                        width: 24,
                                        height: b.hadir == 0
                                            ? 4
                                            : hadirH.clamp(6.0, available),
                                        decoration: BoxDecoration(
                                          color: b.hadir == 0
                                              ? const Color(0xFFE2E8F0)
                                              : const Color(0xFF1D4ED8),
                                          borderRadius: BorderRadius.vertical(
                                            top: izinH > 0
                                                ? Radius.zero
                                                : const Radius.circular(6),
                                            bottom: const Radius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            b.label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyLateChartCard(List<_MonthlyLateBucket> buckets) {
    final int totalLate6Months = buckets.fold<int>(
      0,
      (int sum, _MonthlyLateBucket item) => sum + item.lateCount,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Grafik Keterlambatan Bulanan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tren 6 bulan terakhir',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Total: $totalLate6Months',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 170,
              child: CustomPaint(
                painter: _MonthlyLateLinePainter(buckets),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityCard(List<LaporanPresensi> recent) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Aktivitas Presensi Terbaru',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Log check-in, check-out, dan pengajuan terbaru',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada aktivitas presensi.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                ),
              )
            else
              ...recent.map((LaporanPresensi item) {
                final bool isIzin = item.jenis != JenisKehadiran.hadir;
                final Color dotColor = item.adaAnomaliGps
                    ? const Color(0xFFDC2626)
                    : isIzin
                        ? const Color(0xFF7C3AED)
                        : item.waktuKeluar != null
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFF16A34A);
                final String actionText = isIzin
                    ? 'Mengajukan ${item.jenis.name}'
                    : item.waktuKeluar != null
                        ? 'Check-out (${GpsUtils.formatJamSingkat(item.waktuKeluar!)})'
                        : 'Check-in (${item.metode})';

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              item.namaKaryawan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '$actionText • ${item.divisi}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            GpsUtils.formatJamSingkat(item.waktuMasuk),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                          ),
                          if (item.adaAnomaliGps)
                            const Text(
                              'Anomali GPS',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMonitorSummaryCard(
    JadwalKerjaShift schedule,
    int hadirCount,
  ) {
    final int liveCount = widget.controller.liveGpsLocations.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Live Office Monitoring',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Pantauan posisi GPS karyawan real-time',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _liveInfoRow('Lokasi Kantor', schedule.lokasi),
            _liveInfoRow(
              'Radius Geofence',
              '${schedule.radiusMeter.toStringAsFixed(0)} meter',
            ),
            _liveInfoRow('Karyawan Live GPS', '$liveCount aktif'),
            _liveInfoRow('Hadir Hari Ini', '$hadirCount karyawan'),
            _liveInfoRow(
              'Spot-Check',
              schedule.spotCheckAktif ? 'Aktif' : 'Nonaktif',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: widget.onOpenLiveMonitor,
              icon: const Icon(Icons.location_searching_rounded, size: 18),
              label: const Text('Buka Live Monitor'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _liveInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }
}

class _KpiMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color badgeBg;

  const _KpiMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: accentColor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineProgressBar extends StatelessWidget {
  final _EmployeeTimelineEntry entry;
  final JadwalKerjaShift schedule;
  final Color accentColor;

  const _TimelineProgressBar({
    required this.entry,
    required this.schedule,
    required this.accentColor,
  });

  static const int _axisStartMin = 7 * 60; // 07:00
  static const int _axisEndMin = 19 * 60; // 19:00

  double _normalize(DateTime dt) {
    final int mins = dt.hour * 60 + dt.minute;
    return ((mins - _axisStartMin) / (_axisEndMin - _axisStartMin))
        .clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final LaporanPresensi? rep = entry.report;
    if (rep == null || entry.status == _TimelineStatus.izinCuti) {
      return Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          rep == null
              ? 'Belum melakukan presensi hari ini'
              : 'Keterangan: ${rep.catatan}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
      );
    }

    final double startFraction = _normalize(rep.waktuMasuk);
    final DateTime effectiveEnd = rep.waktuKeluar ?? DateTime.now();
    final double rawEndFraction = _normalize(effectiveEnd);
    final double endFraction = math.max(startFraction + 0.04, rawEndFraction)
        .clamp(0.04, 1.0);

    final String checkInLabel = GpsUtils.formatJamSingkat(rep.waktuMasuk);
    final String checkOutLabel = rep.waktuKeluar != null
        ? GpsUtils.formatJamSingkat(rep.waktuKeluar!)
        : 'Aktif';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 18,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double w = constraints.maxWidth;
              final double left = startFraction * w;
              final double barW = math.max(8.0, (endFraction - startFraction) * w);
              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Positioned(
                    left: left,
                    child: Container(
                      width: barW,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor.withAlpha(180),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (left - 5).clamp(0.0, math.max(0.0, w - 10)),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                  if (rep.waktuKeluar != null)
                    Positioned(
                      left: (left + barW - 5).clamp(0.0, math.max(0.0, w - 10)),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D4ED8),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Masuk $checkInLabel',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            Text(
              rep.waktuKeluar != null ? 'Pulang $checkOutLabel' : 'Sedang bekerja',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: rep.waktuKeluar != null
                    ? const Color(0xFF475569)
                    : accentColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MonthlyLateLinePainter extends CustomPainter {
  final List<_MonthlyLateBucket> buckets;

  const _MonthlyLateLinePainter(this.buckets);

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.isEmpty) return;

    const double leftPad = 28;
    const double rightPad = 14;
    const double topPad = 18;
    const double bottomPad = 26;
    final double chartW = math.max(1.0, size.width - leftPad - rightPad);
    final double chartH = math.max(1.0, size.height - topPad - bottomPad);

    int maxLate = 4;
    for (final _MonthlyLateBucket b in buckets) {
      if (b.lateCount > maxLate) maxLate = b.lateCount;
    }

    final Paint gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final double y = topPad + (chartH * i / 4);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW, y),
        gridPaint,
      );
      final int val = ((maxLate * (4 - i)) / 4).round();
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: '$val',
          style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final List<Offset> points = <Offset>[];
    final int n = buckets.length;
    for (int i = 0; i < n; i++) {
      final double x = n == 1 ? leftPad + chartW / 2 : leftPad + (chartW * i / (n - 1));
      final double y = topPad + chartH * (1 - (buckets[i].lateCount / maxLate));
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final Path areaPath = Path()..moveTo(points.first.dx, topPad + chartH);
      for (final Offset p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, topPad + chartH);
      areaPath.close();
      final Paint areaPaint = Paint()
        ..color = const Color(0xFFF59E0B).withAlpha(42)
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      final Path linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      final Paint linePaint = Paint()
        ..color = const Color(0xFFD97706)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    final Paint dotFill = Paint()..color = const Color(0xFFD97706);
    final Paint dotBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length; i++) {
      final Offset p = points[i];
      canvas.drawCircle(p, 4.5, dotFill);
      canvas.drawCircle(p, 4.5, dotBorder);

      final TextPainter valTp = TextPainter(
        text: TextSpan(
          text: '${buckets[i].lateCount}',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF92400E),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valTp.paint(canvas, Offset(p.dx - valTp.width / 2, p.dy - 16));

      final TextPainter lblTp = TextPainter(
        text: TextSpan(
          text: buckets[i].label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lblTp.paint(
        canvas,
        Offset(p.dx - lblTp.width / 2, topPad + chartH + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyLateLinePainter oldDelegate) =>
      oldDelegate.buckets != buckets;
}
