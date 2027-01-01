part of '../main.dart';

// ============================================================================
// 8D. AUDIT KEASLIAN BUKTI PRESENSI (FNV-1a VERIFIER & RIWAYAT KODE TERBARU)
// ============================================================================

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

  final TextEditingController _kodeCtrl = TextEditingController();
  LaporanPresensi? _hasilVerifikasi;
  String _kodeTerakhirDicek = '';
  bool _sudahDicek = false;
  bool _loading = false;
  String? _validationError;
  String? _errorMessage;

  @override
  void dispose() {
    _kodeCtrl.dispose();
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

  String _keteranganKehadiran(LaporanPresensi l) {
    if (l.jenis == JenisKehadiran.sakit) return 'Pengajuan Sakit';
    if (l.jenis == JenisKehadiran.izin) return 'Pengajuan Izin';
    if (l.statusVerifikasi == StatusVerifikasi.ditolak) return 'Ditolak Admin';
    if (l.lolosSpotCheck) return 'Lolos Uji Petik';
    if (l.adaAnomaliGps) return 'Perlu Tinjauan GPS';
    return 'Hadir Valid';
  }

  Future<void> _periksaKode([String? overrideKode]) async {
    if (_loading) return;
    final String kode = (overrideKode ?? _kodeCtrl.text).trim();
    if (overrideKode != null) {
      _kodeCtrl.text = kode;
      _kodeCtrl.selection = TextSelection.collapsed(offset: kode.length);
    }

    if (kode.isEmpty) {
      setState(() {
        _validationError =
            'Masukkan kode verifikasi terlebih dahulu (contoh: VER-XXXX-XXXX).';
      });
      return;
    }

    setState(() {
      _loading = true;
      _validationError = null;
      _errorMessage = null;
    });

    try {
      final LaporanPresensi? hasil =
          await widget.controller.cariLaporanBerdasarkanKode(kode);
      if (!mounted) return;
      setState(() {
        _sudahDicek = true;
        _kodeTerakhirDicek = kode;
        _hasilVerifikasi = hasil;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Gagal memeriksa kode ke server: $e';
      });
    }
  }

  Future<void> _tempelDariClipboard() async {
    try {
      final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      final String text = (data?.text ?? '').trim();
      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: _amber,
            content: Text('Clipboard kosong. Salin kode verifikasi dulu.'),
          ),
        );
        return;
      }
      setState(() {
        _kodeCtrl.text = text;
        _kodeCtrl.selection = TextSelection.collapsed(offset: text.length);
        _validationError = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _slateDark,
          content: Text('Akses clipboard dibatasi browser. Gunakan Ctrl+V.'),
        ),
      );
    }
  }

  void _salinTeks(String teks, String pesan) {
    Clipboard.setData(ClipboardData(text: teks));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        content: Text(pesan),
      ),
    );
  }

  void _salinRingkasanAudit(LaporanPresensi hasil) {
    final bool isHadir = hasil.jenis == JenisKehadiran.hadir;
    final DateTime? pulang = hasil.waktuKeluar;
    final String ringkasan = <String>[
      'HASIL AUDIT BUKTI PRESENSI ($kNamaPerusahaan)',
      'Kode Verifikasi : ${hasil.kodeVerifikasi}',
      'Status Record   : ${_verifikasiLabel(hasil.statusVerifikasi)} (${_keteranganKehadiran(hasil)})',
      'Karyawan        : ${hasil.namaKaryawan} (NIP: ${hasil.nip})',
      'Divisi          : ${hasil.divisi}',
      'Kegiatan        : ${hasil.namaKegiatan}',
      'Jenis / Metode  : ${_jenisLabel(hasil)} • ${hasil.metode}',
      'Waktu Masuk     : ${GpsUtils.formatWaktuLengkap(hasil.waktuMasuk)}',
      'Waktu Pulang    : ${pulang == null ? '-' : GpsUtils.formatWaktuLengkap(pulang)}',
      'Jarak GPS       : ${isHadir ? '${hasil.jarakMeter.toStringAsFixed(1)} meter' : '-'}',
      'Anomali GPS     : ${hasil.adaAnomaliGps ? 'Ya' : 'Tidak'}',
      'Poin Disiplin   : +${hasil.poinDisiplin} Pts',
      'Catatan         : ${hasil.catatan}',
    ].join('\n');
    _salinTeks(ringkasan, 'Ringkasan audit ${hasil.kodeVerifikasi} disalin.');
  }

  void _resetPencarian() {
    _kodeCtrl.clear();
    setState(() {
      _hasilVerifikasi = null;
      _kodeTerakhirDicek = '';
      _sudahDicek = false;
      _validationError = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<LaporanPresensi> sorted =
        List<LaporanPresensi>.from(widget.controller.daftarLaporan)
          ..sort(
            (LaporanPresensi a, LaporanPresensi b) =>
                b.waktuMasuk.compareTo(a.waktuMasuk),
          );

    final int totalTerverifikasi = sorted
        .where(
          (LaporanPresensi l) =>
              l.statusVerifikasi == StatusVerifikasi.terverifikasi,
        )
        .length;
    final int totalAnomali =
        sorted.where((LaporanPresensi l) => l.adaAnomaliGps).length;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final bool isWide = outer.maxWidth >= 920;
        final Widget mainColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildVerifierCard(sorted),
            const SizedBox(height: 16),
            _buildResultSection(),
          ],
        );
        final Widget sideColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildRecentCodesCard(sorted.take(8).toList()),
            const SizedBox(height: 16),
            _buildGuideCard(),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeader(
                    totalLaporan: sorted.length,
                    totalTerverifikasi: totalTerverifikasi,
                    totalAnomali: totalAnomali,
                  ),
                  const SizedBox(height: 16),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 7, child: mainColumn),
                        const SizedBox(width: 20),
                        Expanded(flex: 5, child: sideColumn),
                      ],
                    )
                  else ...<Widget>[
                    mainColumn,
                    const SizedBox(height: 16),
                    sideColumn,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({
    required int totalLaporan,
    required int totalTerverifikasi,
    required int totalAnomali,
  }) {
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
                  Icons.verified_user_rounded,
                  color: _navy,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Audit Keaslian Bukti Presensi',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Verifikasi tanda tangan digital FNV-1a (VER-XXXX-XXXX) '
                      'untuk mencegah manipulasi tangkapan layar',
                      style: TextStyle(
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
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _pill(
                '$totalLaporan Arsip',
                _navy,
                _navySoft,
                borderColor: _navyBorder,
              ),
              _pill(
                '$totalTerverifikasi Terverifikasi',
                _green,
                _greenSoft,
                borderColor: _greenBorder,
              ),
              if (totalAnomali > 0)
                _pill(
                  '$totalAnomali Anomali GPS',
                  _red,
                  _redSoft,
                  borderColor: _redBorder,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVerifierCard(List<LaporanPresensi> sorted) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Periksa Kode Verifikasi Bukti',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Masukkan atau tempel kode yang tertera pada bukti presensi karyawan.',
            style: TextStyle(fontSize: 12.2, color: _slateMuted),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _kodeCtrl,
            enabled: !_loading,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onChanged: (_) {
              setState(() {
                if (_validationError != null) _validationError = null;
              });
            },
            onSubmitted: (_) => _periksaKode(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
              color: _slateDark,
              letterSpacing: 0.6,
            ),
            decoration: InputDecoration(
              hintText: 'VER-XXXX-XXXX',
              hintStyle: const TextStyle(
                color: Color(0xFF94A3B8),
                fontFamily: 'monospace',
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (_kodeCtrl.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Bersihkan',
                      onPressed: _loading ? null : _resetPencarian,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  IconButton(
                    tooltip: 'Tempel dari Clipboard',
                    onPressed: _loading ? null : _tempelDariClipboard,
                    icon: const Icon(Icons.content_paste_rounded, size: 18),
                  ),
                ],
              ),
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _borderInput),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _borderInput),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _navy, width: 1.6),
              ),
            ),
          ),
          if (_validationError != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _validationError!,
              style: const TextStyle(
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
                color: _red,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (sorted.isNotEmpty)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _navy,
                    backgroundColor: _navySoft,
                    side: const BorderSide(color: _navyBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _loading
                      ? null
                      : () => _periksaKode(sorted.first.kodeVerifikasi),
                  icon: const Icon(Icons.bolt_rounded, size: 17),
                  label: const Text(
                    'Uji Kode Terbaru',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _loading ? null : () => _periksaKode(),
                icon: _loading
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified_user_rounded, size: 18),
                label: Text(
                  _loading ? 'Memeriksa...' : 'Cek Keaslian',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultSection() {
    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _amberSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _amberBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.wifi_off_rounded, color: _amber, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Pemeriksaan Gagal Terhubung',
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w800,
                      color: _amber,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(fontSize: 12.2, color: _slateBody),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (!_sudahDicek) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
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
                Icons.fact_check_outlined,
                color: _slateMuted,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Siap Memverifikasi Bukti Presensi',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: _slateDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hasil pencocokan kode, waktu masuk/pulang, jarak GPS, '
              'dan status persetujuan admin akan tampil di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.4, color: _slateMuted),
            ),
          ],
        ),
      );
    }

    final LaporanPresensi? hasil = _hasilVerifikasi;
    if (hasil == null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _redSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _redBorder, width: 1.4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _redBorder),
              ),
              child: const Icon(
                Icons.gpp_bad_rounded,
                color: _red,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Kode Tidak Valid atau Tidak Ditemukan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kode "$_kodeTerakhirDicek" tidak tercatat di database '
                    'presensi. Periksa kembali penulisan atau curigai potensi '
                    'manipulasi tangkapan layar.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _slateBody,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final bool isHadir = hasil.jenis == JenisKehadiran.hadir;
    final bool isDitolak = hasil.statusVerifikasi == StatusVerifikasi.ditolak;
    final bool isMenunggu =
        hasil.statusVerifikasi == StatusVerifikasi.menungguAdmin;
    final DateTime? pulang = hasil.waktuKeluar;
    final String? kinerja = hasil.laporanKinerja;

    final Color bannerFg;
    final Color bannerBg;
    final Color bannerBorder;
    final IconData bannerIcon;
    final String bannerTitle;
    final String bannerSub;

    if (isDitolak) {
      bannerFg = _red;
      bannerBg = _redSoft;
      bannerBorder = _redBorder;
      bannerIcon = Icons.block_rounded;
      bannerTitle = 'Kode Cocok • Presensi Ditolak Admin';
      bannerSub =
          'Bukti berasal dari database, namun status pengajuan telah ditolak.';
    } else if (isMenunggu) {
      bannerFg = _amber;
      bannerBg = _amberSoft;
      bannerBorder = _amberBorder;
      bannerIcon = Icons.pending_actions_rounded;
      bannerTitle = 'Kode Cocok • Menunggu Verifikasi Admin';
      bannerSub =
          'Kode terdaftar resmi di server, namun masih perlu persetujuan HRD.';
    } else if (hasil.adaAnomaliGps) {
      bannerFg = _amber;
      bannerBg = _amberSoft;
      bannerBorder = _amberBorder;
      bannerIcon = Icons.warning_amber_rounded;
      bannerTitle = 'Kode Cocok • Terdeteksi Anomali GPS';
      bannerSub =
          'Bukti tercatat di server, tetapi sistem menandai anomali lokasi GPS.';
    } else {
      bannerFg = _green;
      bannerBg = _greenSoft;
      bannerBorder = _greenBorder;
      bannerIcon = Icons.verified_rounded;
      bannerTitle = 'Bukti Digital Asli & Terverifikasi';
      bannerSub = 'Tanda tangan FNV-1a cocok dengan arsip resmi di database.';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bannerBorder, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            color: bannerBg,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: bannerBorder),
                  ),
                  child: Icon(bannerIcon, color: bannerFg, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        bannerTitle,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: bannerFg,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bannerSub,
                        style: const TextStyle(
                          fontSize: 12.2,
                          color: _slateBody,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: _navySoft,
                      child: Text(
                        _initialsFromName(hasil.namaKaryawan),
                        style: const TextStyle(
                          fontSize: 13,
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
                            hasil.namaKaryawan,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _slateDark,
                            ),
                          ),
                          Text(
                            'NIP ${hasil.nip} • ${hasil.divisi}',
                            style: const TextStyle(
                              fontSize: 12.2,
                              color: _slateMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _verifikasiBadge(hasil.statusVerifikasi),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    _pill(
                      hasil.kodeVerifikasi,
                      _navy,
                      _navySoft,
                      borderColor: _navyBorder,
                      monospace: true,
                    ),
                    _pill(
                      _keteranganKehadiran(hasil),
                      isHadir ? _green : _sky,
                      isHadir ? _greenSoft : _skySoft,
                      borderColor: isHadir ? _greenBorder : _skyBorder,
                    ),
                    _pill(
                      '+${hasil.poinDisiplin} Pts',
                      _navy,
                      _surface,
                      borderColor: _border,
                    ),
                    if (hasil.adaAnomaliGps)
                      _pill(
                        'Anomali GPS',
                        _red,
                        _redSoft,
                        borderColor: _redBorder,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: <Widget>[
                      _detailRow('ID Laporan', hasil.idLaporan,
                          monospace: true),
                      _detailRow('Kegiatan', hasil.namaKegiatan),
                      _detailRow('Metode Presensi', hasil.metode),
                      _detailRow(
                        'Waktu Masuk',
                        GpsUtils.formatWaktuLengkap(hasil.waktuMasuk),
                      ),
                      _detailRow(
                        'Waktu Pulang',
                        pulang == null
                            ? 'Belum check-out'
                            : GpsUtils.formatWaktuLengkap(pulang),
                      ),
                      _detailRow(
                        'Jarak GPS',
                        isHadir
                            ? '${hasil.jarakMeter.toStringAsFixed(1)} meter'
                            : '-',
                      ),
                      _detailRow(
                        'Catatan / Lokasi',
                        hasil.catatan,
                        isLast: kinerja == null || kinerja.trim().isEmpty,
                      ),
                      if (kinerja != null && kinerja.trim().isNotEmpty)
                        _detailRow(
                          'Kinerja & Voting',
                          '[${hasil.pilihanVoting}] $kinerja',
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _slateBody,
                        side: const BorderSide(color: _borderInput),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _salinTeks(
                        hasil.kodeVerifikasi,
                        'Kode ${hasil.kodeVerifikasi} disalin.',
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text(
                        'Salin Kode',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _salinRingkasanAudit(hasil),
                      icon: const Icon(Icons.assignment_turned_in_rounded,
                          size: 16),
                      label: const Text(
                        'Salin Ringkasan Audit',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool monospace = false,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: _slateMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
                color: _slateDark,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCodesCard(List<LaporanPresensi> recent) {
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
          const Text(
            'Kode Verifikasi Terbaru',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Klik salah satu arsip untuk langsung memeriksa keasliannya.',
            style: TextStyle(fontSize: 11.8, color: _slateMuted),
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Belum ada arsip presensi yang bisa diaudit.',
                  style: TextStyle(fontSize: 12.2, color: _slateMuted),
                ),
              ),
            )
          else
            ...recent.map((LaporanPresensi item) {
              final bool selected = _sudahDicek &&
                  _hasilVerifikasi?.idLaporan == item.idLaporan;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: selected ? _navySoft : _surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _loading
                        ? null
                        : () => _periksaKode(item.kodeVerifikasi),
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? _navyBorder : _border,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: selected ? _navy : _navySoft,
                            child: Text(
                              _initialsFromName(item.namaKaryawan),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : _navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.namaKaryawan,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.4,
                                    fontWeight: FontWeight.w700,
                                    color: _slateDark,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${item.kodeVerifikasi} • '
                                  '${GpsUtils.formatJamSingkat(item.waktuMasuk)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.8,
                                    color: _slateMuted,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            item.statusVerifikasi == StatusVerifikasi.ditolak
                                ? Icons.block_rounded
                                : item.statusVerifikasi ==
                                        StatusVerifikasi.menungguAdmin
                                    ? Icons.pending_outlined
                                    : item.adaAnomaliGps
                                        ? Icons.warning_amber_rounded
                                        : Icons.verified_rounded,
                            size: 18,
                            color: item.statusVerifikasi ==
                                    StatusVerifikasi.ditolak
                                ? _red
                                : item.statusVerifikasi ==
                                            StatusVerifikasi.menungguAdmin ||
                                        item.adaAnomaliGps
                                    ? _amber
                                    : _green,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildGuideCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Panduan Arti Status Audit',
            style: TextStyle(
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 10),
          _guideItem(
            _green,
            'Terverifikasi',
            'Kode FNV-1a cocok dan catatan sudah sah di server.',
          ),
          const SizedBox(height: 8),
          _guideItem(
            _amber,
            'Menunggu / Anomali GPS',
            'Kode tercatat, namun perlu pengecekan lanjutan oleh HRD.',
          ),
          const SizedBox(height: 8),
          _guideItem(
            _red,
            'Tidak Valid / Ditolak',
            'Kode tidak ditemukan di database atau pengajuan sudah ditolak.',
          ),
        ],
      ),
    );
  }

  Widget _guideItem(Color dotColor, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          margin: const EdgeInsets.only(top: 5),
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _slateDark,
                ),
              ),
              Text(
                desc,
                style: const TextStyle(fontSize: 11.4, color: _slateMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _verifikasiBadge(StatusVerifikasi status) {
    switch (status) {
      case StatusVerifikasi.terverifikasi:
        return _pill(
          _verifikasiLabel(status),
          _green,
          _greenSoft,
          borderColor: _greenBorder,
        );
      case StatusVerifikasi.menungguAdmin:
        return _pill(
          _verifikasiLabel(status),
          _amber,
          _amberSoft,
          borderColor: _amberBorder,
        );
      case StatusVerifikasi.ditolak:
        return _pill(
          _verifikasiLabel(status),
          _red,
          _redSoft,
          borderColor: _redBorder,
        );
    }
  }

  Widget _pill(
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