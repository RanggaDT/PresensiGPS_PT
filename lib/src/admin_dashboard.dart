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

class _TimelineAxis {
  final int startMin;
  final int endMin;
  final int shiftStartMin;
  final int shiftEndMin;
  final List<String> labels;

  const _TimelineAxis({
    required this.startMin,
    required this.endMin,
    required this.shiftStartMin,
    required this.shiftEndMin,
    required this.labels,
  });

  static String _formatMinute(int minutes) {
    final int wrapped = ((minutes % 1440) + 1440) % 1440;
    final String h = (wrapped ~/ 60).toString().padLeft(2, '0');
    final String m = (wrapped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  factory _TimelineAxis.fromSchedule(JadwalKerjaShift schedule) {
    final int rawStart = GpsUtils.toMinutes(schedule.jamMulai);
    int rawEnd = GpsUtils.toMinutes(schedule.jamSelesai);
    if (rawEnd <= rawStart) {
      rawEnd += 24 * 60;
    }

    final int axisStart = (rawStart ~/ 60) * 60;
    final int roundedEnd = ((rawEnd + 59) ~/ 60) * 60;
    int totalHours = (roundedEnd - axisStart) ~/ 60;
    if (totalHours < 4) {
      totalHours = 4;
    }

    final int stepHours;
    if (totalHours <= 6) {
      stepHours = 1;
    } else if (totalHours <= 12) {
      stepHours = 2;
      if (totalHours.isOdd) totalHours += 1;
    } else if (totalHours <= 18) {
      stepHours = 3;
      final int rem = totalHours % 3;
      if (rem != 0) totalHours += 3 - rem;
    } else {
      stepHours = 4;
      final int rem = totalHours % 4;
      if (rem != 0) totalHours += 4 - rem;
    }

    final int axisEnd = axisStart + totalHours * 60;
    final List<String> labels = <String>[
      for (int m = axisStart; m <= axisEnd; m += stepHours * 60)
        _formatMinute(m),
    ];

    return _TimelineAxis(
      startMin: axisStart,
      endMin: axisEnd,
      shiftStartMin: rawStart,
      shiftEndMin: rawEnd,
      labels: labels,
    );
  }

  double normalizeMinute(int rawMinutes) {
    int mins = rawMinutes;
    if (endMin > 1440 && mins < startMin - 180) {
      mins += 1440;
    }
    return ((mins - startMin) / math.max(1, endMin - startMin))
        .clamp(0.0, 1.0);
  }

  double normalizeDateTime(DateTime dt) =>
      normalizeMinute(dt.hour * 60 + dt.minute);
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
  static const Color _sky = Color(0xFF0284C7);
  static const Color _skySoft = Color(0xFFF0F9FF);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);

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

  String _initialsFromName(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => RegExp(r'[A-Za-z0-9]').hasMatch(w))
        .toList();
    if (words.isEmpty) return 'K';
    return words.take(2).map((String w) {
      final Match? match = RegExp(r'[A-Za-z0-9]').firstMatch(w);
      return (match?.group(0) ?? w[0]).toUpperCase();
    }).join();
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
    final int endMinutes = GpsUtils.toMinutes(schedule.jamSelesai);
    int checkInMinutes = report.waktuMasuk.hour * 60 + report.waktuMasuk.minute;
    if (endMinutes <= startMinutes &&
        checkInMinutes < startMinutes &&
        checkInMinutes <= endMinutes) {
      checkInMinutes += 24 * 60;
    }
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

  Widget _panelCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: child,
    );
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
    final _TimelineAxis axis = _TimelineAxis.fromSchedule(activeSchedule);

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
          ..sort(
            (LaporanPresensi a, LaporanPresensi b) =>
                b.waktuMasuk.compareTo(a.waktuMasuk),
          );

    final int totalEmployees = employees.length;
    String pct(int count) {
      if (totalEmployees == 0) return '0%';
      return '${((count / totalEmployees) * 100).round()}%';
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final bool isWide = outer.maxWidth >= 880;
        return RefreshIndicator(
          onRefresh: _handleRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isWide ? 24 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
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
                      axis: axis,
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        final bool twoColumns = constraints.maxWidth >= 860;
                        final Widget weeklyCard =
                            _buildWeeklyChartCard(weeklyBuckets);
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
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        final bool twoColumns = constraints.maxWidth >= 860;
                        final Widget activityCard = _buildRecentActivityCard(
                          recentActivities.take(7).toList(),
                        );
                        final Widget liveCard = _buildLiveMonitorSummaryCard(
                          activeSchedule,
                          hadirCount,
                        );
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(DateTime today, JadwalKerjaShift schedule) {
    return _panelCard(
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Ringkasan Kehadiran Hari Ini',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _slateDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${GpsUtils.formatTanggal(today)} • ${schedule.namaKegiatan} '
                '(${GpsUtils.formatJam(schedule.jamMulai)} – '
                '${GpsUtils.formatJam(schedule.jamSelesai)})',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: _slateMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: schedule.sesiDibuka
                      ? _greenSoft
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: schedule.sesiDibuka ? _greenBorder : _border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: schedule.sesiDibuka
                            ? const Color(0xFF16A34A)
                            : _slateMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      schedule.sesiDibuka ? 'Sesi Shift Aktif' : 'Sesi Ditutup',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: schedule.sesiDibuka ? _green : _slateBody,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _navy,
                  side: const BorderSide(color: _navyBorder),
                  backgroundColor: _navySoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _refreshing ? null : _handleRefresh,
                icon: _refreshing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 17),
                label: const Text(
                  'Perbarui',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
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
        accentColor: _navy,
        badgeBg: _navySoft,
      ),
      _KpiMetricCard(
        title: 'Hadir Hari Ini',
        value: '$hadirCount',
        subtitle: '${pct(hadirCount)} dari total',
        icon: Icons.check_circle_rounded,
        accentColor: _green,
        badgeBg: _greenSoft,
      ),
      _KpiMetricCard(
        title: 'Terlambat',
        value: '$terlambatCount',
        subtitle: '${pct(terlambatCount)} melewati jam masuk',
        icon: Icons.schedule_rounded,
        accentColor: _amber,
        badgeBg: _amberSoft,
      ),
      _KpiMetricCard(
        title: 'Izin / Sakit',
        value: '$izinCutiCount',
        subtitle: '${pct(izinCutiCount)} izin atau sakit',
        icon: Icons.event_note_rounded,
        accentColor: _sky,
        badgeBg: _skySoft,
      ),
      _KpiMetricCard(
        title: 'Belum Presensi',
        value: '$belumPresensiCount',
        subtitle: '${pct(belumPresensiCount)} belum check-in',
        icon: Icons.person_off_rounded,
        accentColor: _red,
        badgeBg: _redSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= 1020
            ? 5
            : width >= 660
                ? 3
                : 2;
        const double spacing = 12;
        final double itemWidth = math.max(
          120.0,
          (width - spacing * (columns - 1) - 0.5) / columns,
        );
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
    required _TimelineAxis axis,
  }) {
    return _panelCard(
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
                    'Linimasa Kehadiran Hari Ini',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: _slateDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Menampilkan $filteredCount karyawan terhadap jadwal '
                    '${GpsUtils.formatJam(schedule.jamMulai)} – '
                    '${GpsUtils.formatJam(schedule.jamSelesai)}',
                    style: const TextStyle(fontSize: 12, color: _slateMuted),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 210,
                    height: 38,
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: 'Cari nama / NIP...',
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12.5,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        filled: true,
                        fillColor: _surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 0,
                        ),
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
                          borderSide:
                              const BorderSide(color: _navy, width: 1.4),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _borderInput),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: divisions.contains(_selectedDivision)
                            ? _selectedDivision
                            : 'Semua Divisi',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _slateDark,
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
              _buildStatusFilterChip('Izin / Sakit', _TimelineStatus.izinCuti),
              _buildStatusFilterChip(
                'Belum Presensi',
                _TimelineStatus.belumPresensi,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text(
                  'Tidak ada data karyawan sesuai filter.',
                  style: TextStyle(color: _slateMuted, fontSize: 13),
                ),
              ),
            )
          else ...<Widget>[
            _buildTimelineAxisHeader(axis),
            const Divider(height: 16, color: _border),
            ...visibleEntries.map(
              (_EmployeeTimelineEntry entry) => _buildTimelineRow(entry, axis),
            ),
          ],
          if (filteredCount > 8) ...<Widget>[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: _navy),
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
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusFilterChip(String label, _TimelineStatus? status) {
    final bool selected = _statusFilter == status;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _statusFilter = status),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : _slateBody,
      ),
      selectedColor: _navy,
      backgroundColor: _surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: selected ? _navy : _border),
    );
  }

  Widget _buildTimelineAxisHeader(_TimelineAxis axis) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 620) {
          return const SizedBox.shrink();
        }
        return Row(
          children: <Widget>[
            const SizedBox(
              width: 220,
              child: Text(
                'Karyawan',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _slateMuted,
                ),
              ),
            ),
            const SizedBox(
              width: 125,
              child: Text(
                'Status',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _slateMuted,
                ),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: axis.labels
                    .map(
                      (String h) => Text(
                        h,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _slateMuted,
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
    _TimelineAxis axis,
  ) {
    final Color statusColor;
    final Color statusBg;
    final String statusLabel;

    switch (entry.status) {
      case _TimelineStatus.hadir:
        statusColor = _green;
        statusBg = _greenSoft;
        statusLabel = 'Hadir';
      case _TimelineStatus.terlambat:
        statusColor = _amber;
        statusBg = _amberSoft;
        statusLabel = 'Telat ${entry.lateMinutes ?? 0} mnt';
      case _TimelineStatus.izinCuti:
        statusColor = _sky;
        statusBg = _skySoft;
        statusLabel =
            entry.report?.jenis == JenisKehadiran.sakit ? 'Sakit' : 'Izin';
      case _TimelineStatus.belumPresensi:
        statusColor = _red;
        statusBg = _redSoft;
        statusLabel = 'Belum Presensi';
    }

    final String initials = _initialsFromName(entry.employee.namaLengkap);

    final Widget employeeInfo = Row(
      children: <Widget>[
        CircleAvatar(
          radius: 17,
          backgroundColor: _navySoft,
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _navy,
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
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                  color: _slateDark,
                ),
              ),
              Text(
                '${entry.employee.nip} • ${entry.employee.divisi}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.2,
                  color: _slateMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final Widget statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
      axis: axis,
      accentColor: statusColor,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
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
              SizedBox(width: 220, child: employeeInfo),
              SizedBox(
                width: 125,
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

    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Grafik Kehadiran Mingguan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _slateDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '7 hari terakhir',
                    style: TextStyle(fontSize: 12, color: _slateMuted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _chartLegend(_navy, 'Hadir'),
                  const SizedBox(width: 10),
                  _chartLegend(_sky, 'Izin / Sakit'),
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
                            color: _slateBody,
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
                                          color: _sky,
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
                                            ? _border
                                            : _navy,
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
                            color: _slateMuted,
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
    );
  }

  Widget _buildMonthlyLateChartCard(List<_MonthlyLateBucket> buckets) {
    final int totalLate6Months = buckets.fold<int>(
      0,
      (int sum, _MonthlyLateBucket item) => sum + item.lateCount,
    );

    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Tren Keterlambatan Bulanan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '6 bulan terakhir',
                      style: TextStyle(fontSize: 12, color: _slateMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _amberSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _amberBorder),
                ),
                child: Text(
                  'Total: $totalLate6Months',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _amber,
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
    );
  }

  Widget _buildRecentActivityCard(List<LaporanPresensi> recent) {
    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Aktivitas Presensi Terbaru',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Catatan check-in, check-out, dan pengajuan terbaru',
            style: TextStyle(fontSize: 12, color: _slateMuted),
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada aktivitas presensi.',
                  style: TextStyle(color: _slateMuted, fontSize: 13),
                ),
              ),
            )
          else
            ...recent.map((LaporanPresensi item) {
              final bool isIzin = item.jenis != JenisKehadiran.hadir;
              final Color dotColor = item.adaAnomaliGps
                  ? _red
                  : isIzin
                      ? _sky
                      : item.waktuKeluar != null
                          ? _navy
                          : const Color(0xFF16A34A);
              final String actionText = isIzin
                  ? 'Mengajukan ${item.jenis.name}'
                  : item.waktuKeluar != null
                      ? 'Check-out (${GpsUtils.formatJamSingkat(item.waktuKeluar!)})'
                      : 'Check-in (${item.metode})';

              return Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 9,
                      height: 9,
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
                              color: _slateDark,
                            ),
                          ),
                          Text(
                            '$actionText • ${item.divisi}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: _slateMuted,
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
                            color: _slateBody,
                          ),
                        ),
                        if (item.adaAnomaliGps)
                          const Text(
                            'Anomali GPS',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _red,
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
    );
  }

  Widget _buildLiveMonitorSummaryCard(
    JadwalKerjaShift schedule,
    int hadirCount,
  ) {
    final int liveCount = widget.controller.liveGpsLocations.length;
    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _navySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.radar_rounded, color: _navy),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Pantauan Lokasi GPS',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    Text(
                      'Status posisi GPS karyawan hari ini',
                      style: TextStyle(fontSize: 12, color: _slateMuted),
                    ),
                  ],
                ),
              ),
            ],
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
              children: <Widget>[
                _liveInfoRow('Lokasi Kantor', schedule.lokasi),
                _liveInfoRow(
                  'Radius Geofence',
                  '${schedule.radiusMeter.toStringAsFixed(0)} meter',
                ),
                _liveInfoRow('GPS Langsung', '$liveCount aktif'),
                _liveInfoRow('Hadir Hari Ini', '$hadirCount karyawan'),
                _liveInfoRow(
                  'Uji Petik Lokasi',
                  schedule.spotCheckAktif ? 'Aktif' : 'Nonaktif',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: widget.onOpenLiveMonitor,
              icon: const Icon(Icons.location_searching_rounded, size: 18),
              label: const Text(
                'Buka Live Monitor',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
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
            style: const TextStyle(fontSize: 12.2, color: _slateMuted),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
                color: _slateDark,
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
            color: _slateBody,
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
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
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
              const SizedBox(width: 6),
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
    );
  }
}

class _TimelineProgressBar extends StatelessWidget {
  final _EmployeeTimelineEntry entry;
  final _TimelineAxis axis;
  final Color accentColor;

  const _TimelineProgressBar({
    required this.entry,
    required this.axis,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final LaporanPresensi? rep = entry.report;
    if (rep == null || entry.status == _TimelineStatus.izinCuti) {
      final bool isIzin = entry.status == _TimelineStatus.izinCuti;
      return Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isIzin ? const Color(0xFFF0F9FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isIzin ? const Color(0xFFBAE6FD) : const Color(0xFFE2E8F0),
          ),
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          rep == null
              ? 'Belum melakukan presensi hari ini'
              : 'Alasan: ${rep.catatan}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            color: isIzin ? const Color(0xFF0369A1) : const Color(0xFF64748B),
            fontWeight: isIzin ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      );
    }

    final double shiftStartFrac = axis.normalizeMinute(axis.shiftStartMin);
    final double shiftEndFrac = axis.normalizeMinute(axis.shiftEndMin);
    final double startFraction = axis.normalizeDateTime(rep.waktuMasuk);
    final DateTime effectiveEnd = rep.waktuKeluar ?? DateTime.now();
    final double rawEndFraction = axis.normalizeDateTime(effectiveEnd);
    final double endFraction = math
        .max(startFraction + 0.04, rawEndFraction)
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
              final double shiftLeft = shiftStartFrac * w;
              final double shiftW =
                  math.max(0.0, (shiftEndFrac - shiftStartFrac) * w);
              final double left = startFraction * w;
              final double barW =
                  math.max(8.0, (endFraction - startFraction) * w);
              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Positioned(
                    left: shiftLeft,
                    child: Container(
                      width: shiftW,
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFBFDBFE),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Positioned(
                    left: left,
                    child: Container(
                      width: barW,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor.withAlpha(200),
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
                      left:
                          (left + barW - 5).clamp(0.0, math.max(0.0, w - 10)),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E3A8A),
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
              rep.waktuKeluar != null
                  ? 'Pulang $checkOutLabel'
                  : 'Sedang bekerja',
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
    const double topPad = 22;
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
      final double x = n == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i / (n - 1));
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
        ..color = const Color(0xFFF59E0B).withAlpha(38)
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      final Path linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      final Paint linePaint = Paint()
        ..color = const Color(0xFFB45309)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    final Paint dotFill = Paint()..color = const Color(0xFFB45309);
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
      valTp.paint(canvas, Offset(p.dx - valTp.width / 2, p.dy - 17));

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