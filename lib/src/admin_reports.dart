part of '../main.dart';

// ============================================================================
// 8B. REKAP & LAPORAN PRESENSI HRD (FILTER, VERIFIKASI, CETAK, EKSPOR CSV)
// ============================================================================

enum _ReportStatusFilter {
  semua,
  menunggu,
  terverifikasi,
  ditolak,
  anomaliGps,
}

class AdminRekapLaporanView extends StatefulWidget {
  final PresensiController controller;

  const AdminRekapLaporanView({
    super.key,
    required this.controller,
  });

  @override
  State<AdminRekapLaporanView> createState() => _AdminRekapLaporanViewState();
}

class _AdminRekapLaporanViewState extends State<AdminRekapLaporanView> {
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
  static const Color _skyBorder = Color(0xFFBAE6FD);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  static const List<String> _defaultDivisi = <String>[
    'IT & Engineering',
    'Produk & Desain',
    'Operasional',
    'Keuangan & Akuntansi',
    'HR & General Affairs',
    'Pemasaran',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  String _divisiFilter = 'Semua';
  _ReportStatusFilter _statusFilter = _ReportStatusFilter.semua;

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

  String _csvCell(String raw) {
    final String cleaned =
        raw.replaceAll('\r\n', ' ').replaceAll('\n', ' ').replaceAll('\r', ' ');
    final String escaped = cleaned.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _jenisLabel(LaporanPresensi l) {
    if (l.jenis == JenisKehadiran.hadir) return 'Hadir';
    if (l.jenis == JenisKehadiran.sakit) return 'Sakit';
    return 'Izin';
  }

  String _verifikasiLabel(StatusVerifikasi status) {
    switch (status) {
      case StatusVerifikasi.terverifikasi:
        return 'Terverifikasi';
      case StatusVerifikasi.menungguAdmin:
        return 'Menunggu Admin';
      case StatusVerifikasi.ditolak:
        return 'Ditolak';
    }
  }

  String _buatCsv(List<LaporanPresensi> data) {
    final StringBuffer sb = StringBuffer();
    sb.writeln(
      'ID,KodeVerifikasi,NIP,Nama,Divisi,Kegiatan,Metode,Jarak(m),Poin,Status,Masuk,Pulang,Jenis,AnomaliGPS,Catatan',
    );
    for (final LaporanPresensi l in data) {
      final String jarak = l.jenis == JenisKehadiran.hadir
          ? l.jarakMeter.toStringAsFixed(1)
          : '-';
      final String pulang = l.waktuKeluar == null
          ? '-'
          : GpsUtils.formatWaktuLengkap(l.waktuKeluar!);
      final List<String> row = <String>[
        l.idLaporan,
        l.kodeVerifikasi,
        l.nip,
        l.namaKaryawan,
        l.divisi,
        l.namaKegiatan,
        l.metode,
        jarak,
        '${l.poinDisiplin}',
        l.statusVerifikasi.name,
        GpsUtils.formatWaktuLengkap(l.waktuMasuk),
        pulang,
        _jenisLabel(l),
        l.adaAnomaliGps ? 'Ya' : 'Tidak',
        l.catatan,
      ];
      sb.writeln(row.map(_csvCell).join(','));
    }
    return sb.toString();
  }

  void _salinCsv(BuildContext context, List<LaporanPresensi> data,
      {bool fromPreview = false}) {
    if (data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _amber,
          content: Text('Tidak ada baris data untuk disalin ke CSV.'),
        ),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: _buatCsv(data)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        content: Text(
          fromPreview
              ? 'Siap cetak! ${data.length} baris rekap CSV disalin ke Clipboard.'
              : '${data.length} baris rekap CSV disalin ke Clipboard.',
        ),
      ),
    );
  }

  void _bukaPratinjauCetak(BuildContext context, List<LaporanPresensi> data) {
    final int hadir = data
        .where((LaporanPresensi l) => l.jenis == JenisKehadiran.hadir)
        .length;
    final int izinSakit = data
        .where((LaporanPresensi l) => l.jenis != JenisKehadiran.hadir)
        .length;
    final int menunggu = data
        .where((LaporanPresensi l) =>
            l.statusVerifikasi == StatusVerifikasi.menungguAdmin)
        .length;

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920, maxHeight: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: const BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(32),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.print_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Pratinjau Cetak — Rekap Presensi Karyawan',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$kNamaPerusahaan • Dicetak '
                              '${GpsUtils.formatTanggal(DateTime.now())}',
                              style: const TextStyle(
                                color: Color(0xFFDBEAFE),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _statusPill(
                        'Total: ${data.length} baris',
                        _navy,
                        _navySoft,
                        borderColor: _navyBorder,
                      ),
                      _statusPill(
                        'Hadir: $hadir',
                        _green,
                        _greenSoft,
                        borderColor: _greenBorder,
                      ),
                      _statusPill(
                        'Izin / Sakit: $izinSakit',
                        _sky,
                        _skySoft,
                        borderColor: _skyBorder,
                      ),
                      if (menunggu > 0)
                        _statusPill(
                          'Menunggu: $menunggu',
                          _amber,
                          _amberSoft,
                          borderColor: _amberBorder,
                        ),
                      _statusPill(
                        'Database: ${widget.controller.databaseKaryawan.length} karyawan',
                        _slateBody,
                        _surface,
                        borderColor: _border,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: _border),
                Expanded(
                  child: data.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Tidak ada data presensi sesuai filter untuk dicetak.',
                              style: TextStyle(
                                color: _slateMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(14),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowHeight: 40,
                              dataRowMinHeight: 38,
                              dataRowMaxHeight: 48,
                              columnSpacing: 20,
                              horizontalMargin: 14,
                              dividerThickness: 0.7,
                              headingTextStyle: const TextStyle(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w800,
                                color: _slateDark,
                              ),
                              dataTextStyle: const TextStyle(
                                fontSize: 11.8,
                                color: _slateBody,
                              ),
                              columns: const <DataColumn>[
                                DataColumn(label: Text('NIP')),
                                DataColumn(label: Text('Nama Karyawan')),
                                DataColumn(label: Text('Divisi')),
                                DataColumn(label: Text('Jenis')),
                                DataColumn(label: Text('Masuk')),
                                DataColumn(label: Text('Pulang')),
                                DataColumn(label: Text('Jarak')),
                                DataColumn(label: Text('Verifikasi')),
                                DataColumn(label: Text('Kode')),
                              ],
                              rows: data.map((LaporanPresensi l) {
                                final DateTime? pulang = l.waktuKeluar;
                                return DataRow(
                                  cells: <DataCell>[
                                    DataCell(Text(l.nip)),
                                    DataCell(
                                      Text(
                                        l.namaKaryawan,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _slateDark,
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(l.divisi)),
                                    DataCell(Text(_jenisLabel(l))),
                                    DataCell(
                                      Text(
                                        GpsUtils.formatJamSingkat(l.waktuMasuk),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        pulang == null
                                            ? '-'
                                            : GpsUtils.formatJamSingkat(pulang),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        l.jenis == JenisKehadiran.hadir
                                            ? '${l.jarakMeter.toStringAsFixed(1)} m'
                                            : '-',
                                      ),
                                    ),
                                    DataCell(
                                      _verifikasiBadge(l.statusVerifikasi),
                                    ),
                                    DataCell(
                                      Text(
                                        l.kodeVerifikasi,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w700,
                                          color: _navy,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                ),
                const Divider(height: 1, color: _border),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: <Widget>[
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _slateBody,
                          side: const BorderSide(color: _borderInput),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: data.isEmpty
                            ? null
                            : () {
                                Navigator.of(ctx).pop();
                                _salinCsv(context, data, fromPreview: true);
                              },
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: const Text(
                          'Salin Siap Cetak (CSV / Excel)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _konfirmasiTolakIzin(BuildContext context, LaporanPresensi item) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Tolak Pengajuan Izin / Sakit?',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _slateDark,
          ),
        ),
        content: Text(
          'Pengajuan ${_jenisLabel(item).toLowerCase()} dari '
          '${item.namaKaryawan} (${item.nip}) akan ditandai sebagai Ditolak.',
          style: const TextStyle(fontSize: 13, color: _slateBody),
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
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.controller.verifikasiIzinOlehAdmin(
                item.idLaporan,
                StatusVerifikasi.ditolak,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: _slateDark,
                  content: Text(
                    'Keputusan penolakan dikirim untuk ${item.namaKaryawan}.',
                  ),
                ),
              );
            },
            child: const Text('Ya, Tolak'),
          ),
        ],
      ),
    );
  }

  void _konfirmasiHapusLaporan(BuildContext context, LaporanPresensi item) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Laporan Presensi?',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _slateDark,
          ),
        ),
        content: Text(
          'Hapus catatan presensi ${item.namaKaryawan} (${item.idLaporan}) '
          'dari database Supabase? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: _slateBody),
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
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final String? err =
                  await widget.controller.hapusLaporanAdmin(item.idLaporan);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: err == null ? _green : _red,
                  content: Text(
                    err ?? 'Laporan ${item.idLaporan} berhasil dihapus.',
                  ),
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
    final List<LaporanPresensi> semua =
        List<LaporanPresensi>.from(widget.controller.daftarLaporan)
          ..sort(
            (LaporanPresensi a, LaporanPresensi b) =>
                b.waktuMasuk.compareTo(a.waktuMasuk),
          );

    final Set<String> divisiSet = <String>{'Semua', ..._defaultDivisi};
    for (final LaporanPresensi l in semua) {
      if (l.divisi.trim().isNotEmpty) divisiSet.add(l.divisi);
    }
    final List<String> daftarDivisi = divisiSet.toList();
    final String activeDivisi =
        daftarDivisi.contains(_divisiFilter) ? _divisiFilter : 'Semua';

    final int menungguTotal = semua
        .where((LaporanPresensi l) =>
            l.statusVerifikasi == StatusVerifikasi.menungguAdmin)
        .length;
    final int anomaliTotal =
        semua.where((LaporanPresensi l) => l.adaAnomaliGps).length;

    final String query = _searchCtrl.text.trim().toLowerCase();
    final List<LaporanPresensi> filtered = semua.where((LaporanPresensi l) {
      if (activeDivisi != 'Semua' && l.divisi != activeDivisi) return false;
      switch (_statusFilter) {
        case _ReportStatusFilter.semua:
          break;
        case _ReportStatusFilter.menunggu:
          if (l.statusVerifikasi != StatusVerifikasi.menungguAdmin) {
            return false;
          }
        case _ReportStatusFilter.terverifikasi:
          if (l.statusVerifikasi != StatusVerifikasi.terverifikasi) {
            return false;
          }
        case _ReportStatusFilter.ditolak:
          if (l.statusVerifikasi != StatusVerifikasi.ditolak) return false;
        case _ReportStatusFilter.anomaliGps:
          if (!l.adaAnomaliGps) return false;
      }
      if (query.isNotEmpty) {
        final bool match = l.namaKaryawan.toLowerCase().contains(query) ||
            l.nip.toLowerCase().contains(query) ||
            l.kodeVerifikasi.toLowerCase().contains(query) ||
            l.namaKegiatan.toLowerCase().contains(query) ||
            l.idLaporan.toLowerCase().contains(query);
        if (!match) return false;
      }
      return true;
    }).toList();

    final int hadirCount = filtered
        .where((LaporanPresensi l) => l.jenis == JenisKehadiran.hadir)
        .length;
    final int izinSakitCount = filtered
        .where((LaporanPresensi l) => l.jenis != JenisKehadiran.hadir)
        .length;
    final int menungguFiltered = filtered
        .where((LaporanPresensi l) =>
            l.statusVerifikasi == StatusVerifikasi.menungguAdmin)
        .length;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final bool isWide = outer.maxWidth >= 880;
        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeader(context, filtered),
                  const SizedBox(height: 16),
                  _buildSummaryStrip(
                    total: filtered.length,
                    hadir: hadirCount,
                    izinSakit: izinSakitCount,
                    menunggu: menungguFiltered,
                  ),
                  const SizedBox(height: 16),
                  _buildFilterCard(
                    daftarDivisi: daftarDivisi,
                    activeDivisi: activeDivisi,
                    menungguTotal: menungguTotal,
                    anomaliTotal: anomaliTotal,
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _buildEmptyState(semua.isEmpty)
                  else
                    ...filtered.map(
                      (LaporanPresensi item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildReportCard(context, item, isWide),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    List<LaporanPresensi> filtered,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _navySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _navyBorder),
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: _navy,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Rekap & Laporan Presensi',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Menampilkan ${filtered.length} baris laporan • '
                      '${widget.controller.databaseKaryawan.length} karyawan terdaftar',
                      style: const TextStyle(
                        fontSize: 12.2,
                        color: _slateMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _navy,
                  backgroundColor: _navySoft,
                  side: const BorderSide(color: _navyBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _salinCsv(context, filtered),
                icon: const Icon(Icons.download_rounded, size: 17),
                label: const Text(
                  'Salin CSV',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _bukaPratinjauCetak(context, filtered),
                icon: const Icon(Icons.print_rounded, size: 17),
                label: const Text(
                  'Pratinjau Cetak',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip({
    required int total,
    required int hadir,
    required int izinSakit,
    required int menunggu,
  }) {
    final List<Widget> tiles = <Widget>[
      _summaryTile(
        label: 'Total Tercatat',
        value: '$total',
        icon: Icons.receipt_long_rounded,
        color: _navy,
        bg: _navySoft,
      ),
      _summaryTile(
        label: 'Hadir',
        value: '$hadir',
        icon: Icons.check_circle_rounded,
        color: _green,
        bg: _greenSoft,
      ),
      _summaryTile(
        label: 'Izin / Sakit',
        value: '$izinSakit',
        icon: Icons.event_note_rounded,
        color: _sky,
        bg: _skySoft,
      ),
      _summaryTile(
        label: 'Menunggu Verifikasi',
        value: '$menunggu',
        icon: Icons.pending_actions_rounded,
        color: _amber,
        bg: _amberSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 720) {
          return Row(
            children: <Widget>[
              for (int i = 0; i < tiles.length; i++) ...<Widget>[
                Expanded(child: tiles[i]),
                if (i < tiles.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }
        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: tiles[0]),
                const SizedBox(width: 10),
                Expanded(child: tiles[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: tiles[2]),
                const SizedBox(width: 10),
                Expanded(child: tiles[3]),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _summaryTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.4,
                    fontWeight: FontWeight.w600,
                    color: _slateMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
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

  Widget _buildFilterCard({
    required List<String> daftarDivisi,
    required String activeDivisi,
    required int menungguTotal,
    required int anomaliTotal,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 12.8),
                    decoration: InputDecoration(
                      hintText: 'Cari nama, NIP, kegiatan, atau kode...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12.5,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Bersihkan',
                              icon: const Icon(Icons.close_rounded, size: 17),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            ),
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
              ),
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderInput),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: activeDivisi,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _slateDark,
                      fontWeight: FontWeight.w600,
                    ),
                    items: daftarDivisi
                        .map(
                          (String div) => DropdownMenuItem<String>(
                            value: div,
                            child: Text(div == 'Semua' ? 'Semua Divisi' : div),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() => _divisiFilter = value);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _statusChip('Semua Status', _ReportStatusFilter.semua),
              _statusChip(
                menungguTotal > 0 ? 'Menunggu ($menungguTotal)' : 'Menunggu',
                _ReportStatusFilter.menunggu,
              ),
              _statusChip('Terverifikasi', _ReportStatusFilter.terverifikasi),
              _statusChip('Ditolak', _ReportStatusFilter.ditolak),
              _statusChip(
                anomaliTotal > 0
                    ? 'Anomali GPS ($anomaliTotal)'
                    : 'Anomali GPS',
                _ReportStatusFilter.anomaliGps,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String label, _ReportStatusFilter value) {
    final bool selected = _statusFilter == value;
    final Color activeBg = value == _ReportStatusFilter.anomaliGps
        ? _red
        : value == _ReportStatusFilter.menunggu
            ? _amber
            : _navy;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _statusFilter = value),
      selectedColor: activeBg,
      backgroundColor: _surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: selected ? activeBg : _border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : _slateBody,
      ),
    );
  }

  Widget _buildEmptyState(bool noDataAtAll) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(color: _border),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: _slateMuted,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            noDataAtAll
                ? 'Belum ada laporan presensi masuk'
                : 'Tidak ada laporan sesuai filter',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            noDataAtAll
                ? 'Data check-in, izin, dan sakit dari portal karyawan akan tampil di sini.'
                : 'Coba ubah kata kunci pencarian, divisi, atau filter status.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: _slateMuted),
          ),
          if (!noDataAtAll) ...<Widget>[
            const SizedBox(height: 14),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _navy,
                side: const BorderSide(color: _navyBorder),
              ),
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _divisiFilter = 'Semua';
                  _statusFilter = _ReportStatusFilter.semua;
                });
              },
              child: const Text(
                'Reset Filter',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    LaporanPresensi item,
    bool isWide,
  ) {
    final bool isHadir = item.jenis == JenisKehadiran.hadir;
    final Color jenisColor = isHadir ? _green : _sky;
    final Color jenisBg = isHadir ? _greenSoft : _skySoft;
    final Color jenisBorder = isHadir ? _greenBorder : _skyBorder;
    final DateTime? pulang = item.waktuKeluar;
    final String? kinerja = item.laporanKinerja;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.statusVerifikasi == StatusVerifikasi.menungguAdmin
              ? _amberBorder
              : item.adaAnomaliGps
                  ? _redBorder
                  : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: _navySoft,
                child: Text(
                  _initialsFromName(item.namaKaryawan),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.namaKaryawan,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.nip} • ${item.divisi} • ${item.metode}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _slateMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        _statusPill(
                          _jenisLabel(item),
                          jenisColor,
                          jenisBg,
                          borderColor: jenisBorder,
                        ),
                        _verifikasiBadge(item.statusVerifikasi),
                        _statusPill(
                          '${item.kodeVerifikasi} • +${item.poinDisiplin} Pts',
                          _navy,
                          _navySoft,
                          borderColor: _navyBorder,
                          monospace: true,
                        ),
                        if (item.adaAnomaliGps)
                          _statusPill(
                            'Anomali GPS',
                            _red,
                            _redSoft,
                            borderColor: _redBorder,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus Laporan',
                onPressed: () => _konfirmasiHapusLaporan(context, item),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: _red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Wrap(
              spacing: 18,
              runSpacing: 10,
              children: <Widget>[
                _metaItem(
                  icon: Icons.event_available_rounded,
                  label: 'Kegiatan',
                  value: item.namaKegiatan,
                  width: isWide ? 240 : 280,
                ),
                _metaItem(
                  icon: Icons.access_time_rounded,
                  label: 'Waktu Masuk',
                  value: GpsUtils.formatWaktuLengkap(item.waktuMasuk),
                  width: isWide ? 220 : 280,
                ),
                _metaItem(
                  icon: Icons.logout_rounded,
                  label: 'Waktu Pulang',
                  value: pulang == null
                      ? 'Belum check-out'
                      : GpsUtils.formatWaktuLengkap(pulang),
                  width: isWide ? 220 : 280,
                ),
                _metaItem(
                  icon: Icons.straighten_rounded,
                  label: 'Jarak GPS',
                  value: isHadir
                      ? '${item.jarakMeter.toStringAsFixed(1)} meter'
                      : '-',
                  width: isWide ? 160 : 140,
                ),
                _metaItem(
                  icon: Icons.location_on_outlined,
                  label: 'Info Lokasi / Catatan',
                  value: item.catatan,
                  width: isWide ? 340 : 280,
                ),
              ],
            ),
          ),
          if (kinerja != null && kinerja.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _navySoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _navyBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.how_to_vote_rounded,
                    size: 16,
                    color: _navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '[${item.pilihanVoting}] $kinerja',
                      style: const TextStyle(
                        fontSize: 12.2,
                        color: _slateDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (item.statusVerifikasi ==
              StatusVerifikasi.menungguAdmin) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      widget.controller.verifikasiIzinOlehAdmin(
                        item.idLaporan,
                        StatusVerifikasi.terverifikasi,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: _green,
                          content: Text(
                            'Persetujuan izin dikirim untuk ${item.namaKaryawan}.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Setujui Izin',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _red,
                      backgroundColor: _redSoft,
                      side: const BorderSide(color: _redBorder),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => _konfirmasiTolakIzin(context, item),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text(
                      'Tolak',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _metaItem({
    required IconData icon,
    required String label,
    required String value,
    required double width,
  }) {
    return SizedBox(
      width: width,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: _slateMuted),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.8,
                    fontWeight: FontWeight.w600,
                    color: _slateMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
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

  Widget _verifikasiBadge(StatusVerifikasi status) {
    switch (status) {
      case StatusVerifikasi.terverifikasi:
        return _statusPill(
          _verifikasiLabel(status),
          _green,
          _greenSoft,
          borderColor: _greenBorder,
        );
      case StatusVerifikasi.menungguAdmin:
        return _statusPill(
          _verifikasiLabel(status),
          _amber,
          _amberSoft,
          borderColor: _amberBorder,
        );
      case StatusVerifikasi.ditolak:
        return _statusPill(
          _verifikasiLabel(status),
          _red,
          _redSoft,
          borderColor: _redBorder,
        );
    }
  }

  Widget _statusPill(
    String text,
    Color textColor,
    Color bgColor, {
    Color? borderColor,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null ? null : Border.all(color: borderColor),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
          fontFamily: monospace ? 'monospace' : null,
        ),
      ),
    );
  }
}