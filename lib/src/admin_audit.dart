part of '../main.dart';

class AdminAuditBuktiView extends StatefulWidget {
  final PresensiController controller;

  const AdminAuditBuktiView({
    super.key,
    required this.controller,
  });

  @override
  State<AdminAuditBuktiView> createState() => _AdminAuditBuktiViewState();
}

class _AdminAuditBuktiViewState extends State<AdminAuditBuktiView> {
  final TextEditingController _kodeCtrl = TextEditingController();
  LaporanPresensi? _hasilVerifikasi;
  bool _sudahDicek = false;

  @override
  void dispose() {
    _kodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _periksaKode() async {
    final LaporanPresensi? hasil =
        await widget.controller.cariLaporanBerdasarkanKode(_kodeCtrl.text);
    if (!mounted) return;
    setState(() {
      _sudahDicek = true;
      _hasilVerifikasi = hasil;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<LaporanPresensi> semua = widget.controller.daftarLaporan;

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
                  'Audit Keaslian Bukti Presensi (FNV-1a)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Verifikasi keaslian Kode Digital (VER-XXXX-XXXX) untuk mencegah manipulasi tangkapan layar.',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kode Verifikasi Bukti',
                  style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _kodeCtrl,
                  onSubmitted: (_) => _periksaKode(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    if (semua.isNotEmpty) ...<Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _kodeCtrl.text = semua.first.kodeVerifikasi;
                            _periksaKode();
                          },
                          child: const Text(
                            'Isi Kode Terbaru',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _periksaKode,
                        icon: const Icon(Icons.verified_user_rounded, size: 17),
                        label: const Text(
                          'Cek Keaslian',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_sudahDicek)
          if (_hasilVerifikasi == null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDC2626)),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.gpp_bad_rounded, color: Color(0xFFB91C1C)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'TIDAK VALID! Kode verifikasi tidak ditemukan atau bukti telah dimodifikasi.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SoftBadge.green(
                    'BUKTI DIGITAL ASLI & TERVERIFIKASI ✓',
                    icon: Icons.verified_rounded,
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'Kode Verifikasi',
                    value: _hasilVerifikasi!.kodeVerifikasi,
                  ),
                  KeyValueRow(
                    label: 'Karyawan',
                    value:
                        '${_hasilVerifikasi!.namaKaryawan} (NIP: ${_hasilVerifikasi!.nip})',
                  ),
                  KeyValueRow(
                    label: 'Divisi',
                    value: _hasilVerifikasi!.divisi,
                  ),
                  KeyValueRow(
                    label: 'Kegiatan',
                    value: _hasilVerifikasi!.namaKegiatan,
                  ),
                  KeyValueRow(
                    label: 'Jarak & Waktu',
                    value:
                        '${_hasilVerifikasi!.jarakMeter.toStringAsFixed(1)}m • ${GpsUtils.formatWaktuLengkap(_hasilVerifikasi!.waktuMasuk)}',
                  ),
                  KeyValueRow(
                    label: 'Poin & Status',
                    value:
                        '+${_hasilVerifikasi!.poinDisiplin} Poin (${_hasilVerifikasi!.lolosSpotCheck ? "Lolos Uji Petik" : "Hadir Valid"})',
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
