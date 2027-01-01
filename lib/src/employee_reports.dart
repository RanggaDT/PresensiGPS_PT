part of '../main.dart';

class KaryawanLaporanTab extends StatefulWidget {
  final PresensiController controller;
  final VoidCallback onFinishToHome;

  const KaryawanLaporanTab({
    super.key,
    required this.controller,
    required this.onFinishToHome,
  });

  @override
  State<KaryawanLaporanTab> createState() => _KaryawanLaporanTabState();
}

class _KaryawanLaporanTabState extends State<KaryawanLaporanTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = 'Semua';
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _filter = 'Semua';
      _query = '';
      _searchCtrl.clear();
    });
  }

  void _salinKode(String kode) {
    Clipboard.setData(ClipboardData(text: kode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E3A8A),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: <Widget>[
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Kode $kode berhasil disalin.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _salinRekap(List<LaporanPresensi> filtered) {
    if (filtered.isEmpty) return;
    final UserSession? user = widget.controller.currentUser;
    final StringBuffer buffer = StringBuffer()
      ..writeln('Rekap Kehadiran — PresensiGPS')
      ..writeln('Nama: ${user?.namaLengkap ?? '-'}')
      ..writeln('NIP: ${user?.nipOrUsername ?? '-'}')
      ..writeln('Filter: $_filter (${filtered.length} catatan)')
      ..writeln('Total Poin: ${widget.controller.totalPoinUserLogin} Pts')
      ..writeln('---');

    for (final LaporanPresensi item in filtered) {
      final String jenisLabel = item.jenis == JenisKehadiran.hadir
          ? 'Hadir'
          : (item.jenis == JenisKehadiran.sakit ? 'Sakit' : 'Izin');
      buffer.writeln(
        '• ${GpsUtils.formatWaktuLengkap(item.waktuMasuk)} | $jenisLabel | '
        '${item.namaKegiatan} | ${item.kodeVerifikasi} (+${item.poinDisiplin} Pts)',
      );
    }

    Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF15803D),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: <Widget>[
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Rekap kehadiran berhasil disalin ke clipboard.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<LaporanPresensi> allList =
        List<LaporanPresensi>.of(widget.controller.riwayatLaporanUserLogin)
          ..sort(
            (LaporanPresensi a, LaporanPresensi b) =>
                b.waktuMasuk.compareTo(a.waktuMasuk),
          );

    final int jmlHadir = allList
        .where((LaporanPresensi item) => item.jenis == JenisKehadiran.hadir)
        .length;
    final int jmlIzinSakit = allList.length - jmlHadir;
    final int totalPoin = widget.controller.totalPoinUserLogin;

    final String q = _query.trim().toLowerCase();
    final List<LaporanPresensi> filtered = allList.where((LaporanPresensi item) {
      if (_filter == 'Hadir' && item.jenis != JenisKehadiran.hadir) {
        return false;
      }
      if (_filter == 'Izin' && item.jenis != JenisKehadiran.izin) {
        return false;
      }
      if (_filter == 'Sakit' && item.jenis != JenisKehadiran.sakit) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.namaKegiatan.toLowerCase().contains(q) ||
          item.kodeVerifikasi.toLowerCase().contains(q) ||
          item.metode.toLowerCase().contains(q) ||
          item.catatan.toLowerCase().contains(q);
    }).toList();

    final bool hasActiveFilter = _filter != 'Semua' || q.isNotEmpty;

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
                              'RIWAYAT & BUKTI KEHADIRAN',
                              style: TextStyle(
                                color: Color(0xFFBFDBFE),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Laporan Kehadiran Saya',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Arsip bukti presensi terverifikasi, pengajuan izin/sakit, dan perolehan poin disiplin.',
                            style: TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withAlpha(70),
                          width: 1.8,
                        ),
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
                                Icons.fact_check_outlined,
                                color: Colors.white,
                                size: 26,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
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
                        child: _ReportStatCard(
                          label: 'Total Catatan',
                          value: '${allList.length}',
                          color: const Color(0xFF1E3A8A),
                          icon: Icons.receipt_long_rounded,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _ReportStatCard(
                          label: 'Hadir',
                          value: '$jmlHadir',
                          color: const Color(0xFF15803D),
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _ReportStatCard(
                          label: 'Izin / Sakit',
                          value: '$jmlIzinSakit',
                          color: const Color(0xFF0F766E),
                          icon: Icons.description_outlined,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _ReportStatCard(
                          label: 'Total Poin',
                          value: '$totalPoin',
                          color: const Color(0xFFB45309),
                          icon: Icons.stars_rounded,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (String value) =>
                            setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText:
                              'Cari nama kegiatan, metode, atau kode verifikasi...',
                          hintStyle: const TextStyle(
                            fontSize: 12.2,
                            color: Color(0xFF94A3B8),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: <String>['Semua', 'Hadir', 'Izin', 'Sakit']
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
                                onSelected: (_) =>
                                    setState(() => _filter = f),
                              );
                            }).toList(),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: <Widget>[
                              if (hasActiveFilter)
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF64748B),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: _resetFilters,
                                  icon: const Icon(
                                    Icons.filter_list_off_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Reset',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF1E3A8A),
                                  side: const BorderSide(
                                    color: Color(0xFFBFDBFE),
                                  ),
                                  backgroundColor: const Color(0xFFEFF6FF),
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: filtered.isEmpty
                                    ? null
                                    : () => _salinRekap(filtered),
                                icon: const Icon(
                                  Icons.copy_all_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Salin Rekap',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (allList.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 34,
                    ),
                    child: Column(
                      children: <Widget>[
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: Color(0xFFF1F5F9),
                          child: Icon(
                            Icons.inbox_outlined,
                            color: Color(0xFF64748B),
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada riwayat presensi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Bukti kehadiran GPS, QR, maupun pengajuan izin akan tersimpan di halaman ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: widget.onFinishToHome,
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: const Text('Kembali ke Dashboard'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 30,
                    ),
                    child: Column(
                      children: <Widget>[
                        const Icon(
                          Icons.filter_list_off_rounded,
                          color: Color(0xFF94A3B8),
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Tidak ada catatan yang cocok dengan filter atau pencarian.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _resetFilters,
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Reset Filter'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...<Widget>[
                ...filtered.map((LaporanPresensi item) {
                  final bool isHadir = item.jenis == JenisKehadiran.hadir;
                  final bool isSakit = item.jenis == JenisKehadiran.sakit;
                  final bool isVerified =
                      item.statusVerifikasi == StatusVerifikasi.terverifikasi;
                  final String statusText = item.lolosSpotCheck
                      ? 'Terverifikasi + Lolos Uji Petik'
                      : (isVerified
                          ? 'Terverifikasi'
                          : 'Menunggu Verifikasi HRD');
                  final String kinerja = item.laporanKinerja?.trim() ?? '';
                  final String vote = item.pilihanVoting?.trim() ?? '';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                if (isHadir)
                                  SoftBadge.green(
                                    'Hadir • +${item.poinDisiplin} Pts',
                                    icon: Icons.verified_rounded,
                                  )
                                else if (isSakit)
                                  SoftBadge.amber(
                                    'Sakit • +${item.poinDisiplin} Pts',
                                    icon: Icons.medical_services_outlined,
                                  )
                                else
                                  SoftBadge.blue(
                                    'Izin • +${item.poinDisiplin} Pts',
                                    icon: Icons.description_outlined,
                                  ),
                                Tooltip(
                                  message: 'Salin kode verifikasi',
                                  child: Material(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () =>
                                          _salinKode(item.kodeVerifikasi),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            const Icon(
                                              Icons.copy_rounded,
                                              size: 13,
                                              color: Color(0xFF1E3A8A),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              item.kodeVerifikasi,
                                              style: const TextStyle(
                                                color: Color(0xFF0F172A),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.namaKegiatan,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            KeyValueRow(label: 'Metode', value: item.metode),
                            KeyValueRow(
                              label: isHadir
                                  ? 'Waktu Masuk'
                                  : 'Waktu Pengajuan',
                              value:
                                  GpsUtils.formatWaktuLengkap(item.waktuMasuk),
                            ),
                            if (isHadir && item.waktuKeluar != null)
                              KeyValueRow(
                                label: 'Waktu Pulang',
                                value: GpsUtils.formatWaktuLengkap(
                                  item.waktuKeluar!,
                                ),
                              ),
                            if (isHadir)
                              KeyValueRow(
                                label: 'Jarak GPS',
                                value:
                                    '${item.jarakMeter.toStringAsFixed(1)}m (Maks. ${item.batasRadiusMeter.toInt()}m)',
                                valueColor: const Color(0xFF15803D),
                              ),
                            if (!isHadir && item.catatan.trim().isNotEmpty)
                              KeyValueRow(
                                label: 'Alasan',
                                value: item.catatan.trim(),
                              ),
                            if (kinerja.isNotEmpty)
                              KeyValueRow(
                                label: 'Catatan & Vote',
                                value: vote.isNotEmpty
                                    ? '[$vote] $kinerja'
                                    : kinerja,
                              ),
                            KeyValueRow(
                              label: 'Status',
                              value: statusText,
                              valueColor: (isVerified || item.lolosSpotCheck)
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Menampilkan ${filtered.length} dari ${allList.length} catatan',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF1E3A8A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      onPressed: widget.onFinishToHome,
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text(
                        'Kembali ke Dashboard',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _ReportStatCard({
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