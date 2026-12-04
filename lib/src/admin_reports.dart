part of '../main.dart';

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
  String _divisiFilter = 'Semua';

  String _buatCsv(List<LaporanPresensi> data) {
    final StringBuffer sb = StringBuffer();
    sb.writeln(
      'ID,KodeVerifikasi,NIP,Nama,Divisi,Kegiatan,Metode,Jarak(m),Poin,Status,Masuk,Pulang',
    );
    for (final LaporanPresensi l in data) {
      sb.writeln(
        '"${l.idLaporan}","${l.kodeVerifikasi}","${l.nip}","${l.namaKaryawan}","${l.divisi}","${l.namaKegiatan}","${l.metode}","${l.jarakMeter.toStringAsFixed(1)}","${l.poinDisiplin}","${l.statusVerifikasi.name}","${GpsUtils.formatWaktuLengkap(l.waktuMasuk)}","${l.waktuKeluar == null ? '-' : GpsUtils.formatWaktuLengkap(l.waktuKeluar!)}"',
      );
    }
    return sb.toString();
  }

  void _bukaPratinjauCetak(BuildContext context, List<LaporanPresensi> data) {
    final int hadir = data
        .where((LaporanPresensi l) => l.jenis == JenisKehadiran.hadir)
        .length;
    final int izinSakit = data
        .where((LaporanPresensi l) => l.jenis != JenisKehadiran.hadir)
        .length;

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F172A),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'PRATINJAU CETAK — REKAP PRESENSI KARYAWAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$kNamaPerusahaan • Tanggal Cetak: ${GpsUtils.formatTanggal(DateTime.now())}',
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      SoftBadge.blue('Total Tercatat: ${data.length} Baris'),
                      SoftBadge.green('Hadir: $hadir'),
                      SoftBadge.amber('Izin/Sakit: $izinSakit'),
                      SoftBadge.purple(
                        'Database: ${widget.controller.databaseKaryawan.length} Karyawan',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowHeight: 36,
                        dataRowMinHeight: 34,
                        dataRowMaxHeight: 42,
                        columnSpacing: 16,
                        columns: const <DataColumn>[
                          DataColumn(label: Text('NIP')),
                          DataColumn(label: Text('Nama Karyawan')),
                          DataColumn(label: Text('Divisi')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Masuk')),
                          DataColumn(label: Text('Jarak')),
                          DataColumn(label: Text('Kode Verifikasi')),
                        ],
                        rows: data.map((LaporanPresensi l) {
                          return DataRow(
                            cells: <DataCell>[
                              DataCell(Text(l.nip)),
                              DataCell(Text(l.namaKaryawan)),
                              DataCell(Text(l.divisi)),
                              DataCell(
                                Text(
                                  l.jenis == JenisKehadiran.hadir
                                      ? 'Hadir'
                                      : l.metode.replaceAll('Pengajuan ', ''),
                                ),
                              ),
                              DataCell(Text(
                                  GpsUtils.formatJamSingkat(l.waktuMasuk))),
                              DataCell(
                                Text(
                                  l.jenis == JenisKehadiran.hadir
                                      ? '${l.jarakMeter.toStringAsFixed(1)}m'
                                      : '-',
                                ),
                              ),
                              DataCell(Text(l.kodeVerifikasi)),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Tutup'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Clipboard.setData(
                              ClipboardData(text: _buatCsv(data)));
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF15803D),
                              behavior: SnackBarBehavior.floating,
                              content: Text(
                                'Siap cetak! ${data.length} baris rekap CSV disalin ke Clipboard.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.print_rounded, size: 16),
                        label: const Text('Salin Siap Cetak (CSV/Excel)'),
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

  @override
  Widget build(BuildContext context) {
    final List<LaporanPresensi> semua = widget.controller.daftarLaporan;
    final List<String> daftarDivisi = <String>[
      'Semua',
      'IT & Engineering',
      'Produk & Desain',
      'Operasional',
      'Keuangan & Akuntansi',
      'HR & General Affairs',
      'Pemasaran',
    ];

    final List<LaporanPresensi> filtered = _divisiFilter == 'Semua'
        ? semua
        : semua
            .where((LaporanPresensi l) => l.divisi == _divisiFilter)
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Rekap Kehadiran (${filtered.length})',
              style:
                  const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
            Row(
              children: <Widget>[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () => _bukaPratinjauCetak(context, filtered),
                  icon: const Icon(Icons.print_rounded, size: 15),
                  label: const Text(
                    'Cetak',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _buatCsv(filtered)));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF15803D),
                        content: Text(
                          '${filtered.length} baris rekap CSV disalin ke Clipboard.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text(
                    'CSV',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: daftarDivisi.map((String div) {
              final bool active = _divisiFilter == div;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    div,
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
                  onSelected: (_) => setState(() => _divisiFilter = div),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        ...filtered.map((LaporanPresensi item) {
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
                        Expanded(
                          child: Text(
                            '${item.namaKaryawan} (${item.nip})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SoftBadge.purple(
                          '${item.kodeVerifikasi} • +${item.poinDisiplin} Pts',
                        ),
                        IconButton(
                          tooltip: 'Hapus Laporan',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: Color(0xFFDC2626)),
                          onPressed: () {
                            showDialog<void>(
                              context: context,
                              builder: (BuildContext ctx) => AlertDialog(
                                title: const Text('Hapus Laporan Presensi?',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                                content: Text(
                                    'Hapus catatan presensi ${item.namaKaryawan} (${item.idLaporan}) dari Supabase?'),
                                actions: <Widget>[
                                  TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      child: const Text('Batal')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFDC2626),
                                        foregroundColor: Colors.white),
                                    onPressed: () async {
                                      Navigator.of(ctx).pop();
                                      final String? err = await widget
                                          .controller
                                          .hapusLaporanAdmin(item.idLaporan);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          backgroundColor: err == null
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFFB91C1C),
                                          content: Text(err ??
                                              'Laporan ${item.idLaporan} berhasil dihapus.'),
                                        ),
                                      );
                                    },
                                    child: const Text('Hapus'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    KeyValueRow(
                      label: 'Divisi',
                      value: '${item.divisi} • ${item.metode}',
                    ),
                    KeyValueRow(label: 'Info Lokasi', value: item.catatan),
                    KeyValueRow(
                      label: 'Waktu Masuk',
                      value: GpsUtils.formatWaktuLengkap(item.waktuMasuk),
                    ),
                    if (item.laporanKinerja != null)
                      KeyValueRow(
                        label: 'Kinerja & Vote',
                        value: '[${item.pilihanVoting}] ${item.laporanKinerja}',
                      ),
                    if (item.statusVerifikasi ==
                        StatusVerifikasi.menungguAdmin) ...<Widget>[
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF15803D),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  widget.controller.verifikasiIzinOlehAdmin(
                                item.idLaporan,
                                StatusVerifikasi.terverifikasi,
                              ),
                              child: const Text('Setujui Izin'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  widget.controller.verifikasiIzinOlehAdmin(
                                item.idLaporan,
                                StatusVerifikasi.ditolak,
                              ),
                              child: const Text('Tolak'),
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
        }),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// TAB 3 ADMIN: DATABASE KARYAWAN (30 DATA AWAL + IMPOR CSV DATASET KAGGLE)
// ----------------------------------------------------------------------------
