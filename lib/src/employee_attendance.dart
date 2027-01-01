part of '../main.dart';

class KaryawanPresensiActionTab extends StatelessWidget {
  final PresensiController controller;
  final VoidCallback onGoToLaporan;
  final VoidCallback onFinishToHome;

  const KaryawanPresensiActionTab({
    super.key,
    required this.controller,
    required this.onGoToLaporan,
    required this.onFinishToHome,
  });

  Future<void> _eksekusiKehadiran(
    BuildContext context, {
    required bool viaQr,
  }) async {
    final String? err = controller.validasiSebelumAbsen();
    if (err != null) {
      if (err == 'GPS_NONAKTIF') {
        _showGpsPromptDialog(context);
      } else {
        _showFeedbackSnackBar(context, err, isError: true);
      }
      return;
    }

    if (viaQr) {
      _showScanRollingQrDialog(context);
      return;
    }

    final String? apiErr =
        await controller.simpanKehadiran(metode: 'Klik Kehadiran GPS');
    if (!context.mounted) return;
    _showFeedbackSnackBar(
      context,
      apiErr ?? 'Presensi GPS berhasil tercatat.',
      isError: apiErr != null,
    );
  }

  void _showGpsPromptDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        icon: Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: Color(0xFFFEF3C7),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.location_off_rounded,
            color: Color(0xFFB45309),
            size: 28,
          ),
        ),
        title: const Text(
          'Aktifkan Lokasi GPS',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        content: const Text(
          'Lokasi GPS wajib aktif untuk memverifikasi jarak Anda terhadap radius kantor.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.8,
            color: Color(0xFF475569),
            height: 1.45,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.aktifkanGps();
            },
            child: const Text('Aktifkan GPS'),
          ),
        ],
      ),
    );
  }

  void _showScanRollingQrDialog(BuildContext context) {
    final JadwalKerjaShift jadwal = controller.selectedJadwal;
    final String tokenAktif = controller.tokenQrAktifUntukJadwal(jadwal);
    final int sisaDetik = GpsUtils.sisaDetikRollingToken(DateTime.now());
    final TextEditingController kodeCtrl =
        TextEditingController(text: tokenAktif);

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Row(
          children: <Widget>[
            Icon(
              Icons.qr_code_scanner_rounded,
              color: Color(0xFF1E3A8A),
              size: 22,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Scan Rolling QR (30 Detik)',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Column(
                  children: <Widget>[
                    const Icon(
                      Icons.qr_code_2_rounded,
                      size: 52,
                      color: Color(0xFF15803D),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tokenAktif,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: Color(0xFF15803D),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Rotasi dalam $sisaDetik dtk • Jarak ${controller.jarakTerdeteksiMeter.toStringAsFixed(1)}m (Valid)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF166534),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Token Rolling QR Terbaca',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: kodeCtrl,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.vpn_key_outlined, size: 18),
                  hintText: 'Masukkan token QR aktif',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final String? apiErr = await controller.simpanKehadiran(
                metode: 'Rolling QR 30d + GPS',
                tokenQr: kodeCtrl.text.trim(),
              );
              if (!context.mounted) return;
              _showFeedbackSnackBar(
                context,
                apiErr ?? 'Presensi Rolling QR berhasil tercatat.',
                isError: apiErr != null,
              );
            },
            icon: const Icon(Icons.verified_rounded, size: 16),
            label: const Text('Verifikasi QR'),
          ),
        ],
      ),
    );
  }

  void _showCheckOutModal(BuildContext context, LaporanPresensi lap) {
    final JadwalKerjaShift jadwal = controller.selectedJadwal;
    final TextEditingController kinerjaCtrl = TextEditingController();
    String pilihanVote = 'Setuju';

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Row(
                children: <Widget>[
                  Icon(
                    Icons.logout_rounded,
                    color: Color(0xFF1E3A8A),
                    size: 22,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Check-Out & Laporan Kerja',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'KONFIRMASI / VOTING KEGIATAN',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            jadwal.topikVoting,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SegmentedButton<String>(
                            segments: const <ButtonSegment<String>>[
                              ButtonSegment<String>(
                                value: 'Setuju',
                                icon: Icon(Icons.thumb_up_outlined, size: 15),
                                label: Text('Setuju'),
                              ),
                              ButtonSegment<String>(
                                value: 'Revisi',
                                icon: Icon(Icons.edit_outlined, size: 15),
                                label: Text('Revisi'),
                              ),
                            ],
                            selected: <String>{pilihanVote},
                            onSelectionChanged: (Set<String> s) {
                              setModalState(() => pilihanVote = s.first);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Ringkasan Pekerjaan Hari Ini (Wajib)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: kinerjaCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Menyelesaikan tugas harian & koordinasi tim.',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () async {
                    final String? err =
                        await controller.prosesCheckOutDenganLaporan(
                      idLaporan: lap.idLaporan,
                      laporanKinerja: kinerjaCtrl.text,
                      pilihanVoting: pilihanVote,
                    );
                    if (!context.mounted) return;
                    if (err != null) {
                      _showFeedbackSnackBar(context, err, isError: true);
                      return;
                    }
                    Navigator.of(ctx).pop();
                    _showFeedbackSnackBar(
                      context,
                      'Check-out & laporan kinerja tersimpan (+5 Poin)!',
                      isError: false,
                    );
                  },
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Simpan & Check-Out'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showLiveLocationConsentDialog(
    BuildContext context,
    LaporanPresensi lap,
  ) async {
    final bool? consent = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        icon: Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: Color(0xFFDBEAFE),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.location_searching_rounded,
            color: Color(0xFF1E3A8A),
            size: 26,
          ),
        ),
        title: const Text(
          'Bagikan Lokasi GPS Live?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        content: const Text(
          'Jika Anda setuju, koordinat GPS perangkat akan dikirim ke HRD selama shift dan terlihat pada menu Pantau. '
          'Aplikasi hanya memperbarui lokasi saat terbuka di layar (foreground), bukan di latar belakang. '
          'Berbagi otomatis berhenti saat check-out, keluar, GPS dimatikan, atau kapan saja Anda hentikan.',
          style: TextStyle(
            fontSize: 12.8,
            color: Color(0xFF475569),
            height: 1.45,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Tidak Sekarang',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Setuju & Bagikan'),
          ),
        ],
      ),
    );
    if (consent != true || !context.mounted) return;

    final String? error = await controller.mulaiBerbagiLokasi(lap.idLaporan);
    if (!context.mounted) return;
    _showFeedbackSnackBar(
      context,
      error ?? 'Berbagi lokasi GPS live aktif selama aplikasi di layar.',
      isError: error != null,
    );
  }

  Widget _buildLiveLocationSharingCard(
    BuildContext context,
    LaporanPresensi lap,
  ) {
    final bool sharingThisReport = controller.berbagiLokasiAktif &&
        controller.idLaporanLokasiAktif == lap.idLaporan;
    final String? error = controller.liveLocationError;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: sharingThisReport ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: sharingThisReport
              ? const Color(0xFF86EFAC)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: sharingThisReport
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      sharingThisReport
                          ? Icons.gps_fixed_rounded
                          : Icons.share_location_rounded,
                      size: 18,
                      color: sharingThisReport
                          ? const Color(0xFF15803D)
                          : const Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    sharingThisReport
                        ? 'Berbagi Lokasi Aktif'
                        : 'Bagikan Lokasi ke HRD',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              if (sharingThisReport)
                SoftBadge.green('LIVE', icon: Icons.circle),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            !controller.liveLocationDidukung
                ? 'Fitur live GPS menunggu pembaruan server oleh administrator.'
                : sharingThisReport
                    ? 'Lokasi dikirim saat aplikasi terbuka di layar dan otomatis berhenti saat check-out atau aplikasi ditutup.'
                    : 'Opsional. HRD hanya dapat melihat lokasi Anda selama shift setelah Anda menyetujui.',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11.8,
              height: 1.4,
            ),
          ),
          if (error != null && sharingThisReport) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'Pembaruan lokasi gagal: $error',
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 11.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: sharingThisReport
                    ? const Color(0xFFB91C1C)
                    : const Color(0xFF1E3A8A),
                side: BorderSide(
                  color: sharingThisReport
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFFCBD5E1),
                ),
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: !controller.liveLocationDidukung ||
                      controller.memulaiBerbagiLokasi
                  ? null
                  : sharingThisReport
                      ? () async {
                          final String? stopError =
                              await controller.hentikanBerbagiLokasi();
                          if (!context.mounted) return;
                          _showFeedbackSnackBar(
                            context,
                            stopError ?? 'Berbagi lokasi telah dihentikan.',
                            isError: stopError != null,
                          );
                        }
                      : controller.berbagiLokasiAktif
                          ? null
                          : () => _showLiveLocationConsentDialog(
                                context,
                                lap,
                              ),
              icon: controller.memulaiBerbagiLokasi
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      sharingThisReport
                          ? Icons.stop_circle_outlined
                          : Icons.share_location_rounded,
                      size: 16,
                    ),
              label: Text(
                controller.memulaiBerbagiLokasi
                    ? 'Mengaktifkan lokasi...'
                    : sharingThisReport
                        ? 'Hentikan Berbagi Lokasi'
                        : controller.berbagiLokasiAktif
                            ? 'Presensi Lain Sedang Dibagikan'
                            : 'Aktifkan GPS Live',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFormIzinModal(BuildContext context) {
    JenisKehadiran jenis = JenisKehadiran.izin;
    final TextEditingController alasanCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Row(
                children: <Widget>[
                  Icon(
                    Icons.edit_note_rounded,
                    color: Color(0xFF1E3A8A),
                    size: 24,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pengajuan Izin / Sakit',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SegmentedButton<JenisKehadiran>(
                      segments: const <ButtonSegment<JenisKehadiran>>[
                        ButtonSegment<JenisKehadiran>(
                          value: JenisKehadiran.izin,
                          icon: Icon(Icons.description_outlined, size: 15),
                          label: Text('Izin'),
                        ),
                        ButtonSegment<JenisKehadiran>(
                          value: JenisKehadiran.sakit,
                          icon: Icon(Icons.medical_services_outlined, size: 15),
                          label: Text('Sakit'),
                        ),
                      ],
                      selected: <JenisKehadiran>{jenis},
                      onSelectionChanged: (Set<JenisKehadiran> s) {
                        setModalState(() => jenis = s.first);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Alasan Singkat',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: alasanCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tuliskan keterangan izin atau kondisi sakit...',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () async {
                    final String? err = await controller.ajukanIzinAtauSakit(
                      jenis: jenis,
                      alasan: alasanCtrl.text,
                    );
                    if (!context.mounted) return;
                    if (err != null) {
                      _showFeedbackSnackBar(context, err, isError: true);
                      return;
                    }
                    Navigator.of(ctx).pop();
                    _showFeedbackSnackBar(
                      context,
                      'Pengajuan izin berhasil dikirim ke HRD.',
                      isError: false,
                    );
                  },
                  icon: const Icon(Icons.send_rounded, size: 15),
                  label: const Text('Kirim'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFeedbackSnackBar(
    BuildContext context,
    String msg, {
    required bool isError,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            isError ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: <Widget>[
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.2,
                  color: Colors.white,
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
    final JadwalKerjaShift jadwal = controller.selectedJadwal;
    final bool gpsOn = controller.gpsAktif;
    final bool inRadius = controller.dalamRadiusValid;
    final bool isAnomali = controller.anomaliFakeGpsTerdeteksi;
    final double jrk = controller.jarakTerdeteksiMeter;
    final int maks = jadwal.radiusMeter.toInt();
    final LaporanPresensi? lap = controller.laporanUserPadaJadwalTerpilih;
    final String tokenQr = controller.tokenQrAktifUntukJadwal(jadwal);
    final int sisaDetik = GpsUtils.sisaDetikRollingToken(DateTime.now());

    final Widget scheduleCard = Card(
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
                SoftBadge.blue('${jadwal.id} • ${jadwal.kategori}'),
                SoftBadge.purple(
                  'QR: $tokenQr ($sisaDetik dtk)',
                  icon: Icons.sync_lock_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              jadwal.namaKegiatan,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            KeyValueRow(label: 'Lokasi', value: jadwal.lokasi),
            KeyValueRow(
              label: 'Jadwal',
              value:
                  '${GpsUtils.formatTanggal(jadwal.tanggal)} • ${GpsUtils.formatJam(jadwal.jamMulai)} – ${GpsUtils.formatJam(jadwal.jamSelesai)}',
            ),
            KeyValueRow(
              label: 'Batas Radius',
              value:
                  'Maks. ${maks}m • ${jadwal.sesiDibuka ? 'Sesi Dibuka' : 'Sesi Ditutup'}',
              valueColor: jadwal.sesiDibuka
                  ? const Color(0xFF15803D)
                  : const Color(0xFFB91C1C),
            ),
            if (!jadwal.sesiDibuka && lap == null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: const Row(
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: Color(0xFFB91C1C),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sesi presensi ini sedang ditutup oleh HRD.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final Widget gpsCard = Card(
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
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.radar_rounded,
                      size: 19,
                      color: Color(0xFF1E3A8A),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Radar GPS & Anti-Fake GPS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                if (!gpsOn)
                  SoftBadge.amber(
                    'GPS Nonaktif',
                    icon: Icons.location_off_rounded,
                  )
                else if (isAnomali)
                  SoftBadge.red(
                    'Anomali Mock GPS',
                    icon: Icons.warning_amber_rounded,
                  )
                else if (inRadius)
                  SoftBadge.green(
                    'Dalam Radius (${jrk.toStringAsFixed(1)}m)',
                    icon: Icons.my_location_rounded,
                  )
                else
                  SoftBadge.red(
                    'Di Luar >${maks}m (${jrk.toStringAsFixed(1)}m)',
                    icon: Icons.gps_off_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (controller.sedangMendeteksiGps)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: <Widget>[
                    CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF1E3A8A),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Mendeteksi koordinat GPS perangkat...',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else if (!gpsOn) ...<Widget>[
              if (controller.gpsError != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: Color(0xFFB91C1C),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.gpsError!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFFB91C1C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.location_searching_rounded,
                          color: Color(0xFFB45309),
                          size: 19,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Aktifkan GPS untuk memverifikasi jarak Anda terhadap titik kantor dan mencegah lokasi palsu.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF92400E),
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        onPressed: controller.aktifkanGps,
                        icon: const Icon(Icons.my_location_rounded, size: 17),
                        label: const Text('Deteksi Lokasi GPS Asli'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (maks == 0 ? 1.0 : jrk / (maks * 2)).clamp(0.05, 1.0),
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE2E8F0),
                  color: isAnomali
                      ? const Color(0xFF7C2D12)
                      : (inRadius
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFDC2626)),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Koordinat: ${controller.userLat?.toStringAsFixed(6)}, ${controller.userLng?.toStringAsFixed(6)} (Akurasi ±${(controller.akurasiMeter ?? 0).toStringAsFixed(1)}m)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAnomali
                          ? 'Peringatan: Terdeteksi Mock GPS / Kecepatan ${controller.kecepatanPerpindahanMps.toStringAsFixed(1)} m/s'
                          : 'Sensor Asli: Kecepatan ${controller.kecepatanPerpindahanMps.toStringAsFixed(1)} m/s (Normal)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isAnomali
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: controller.aktifkanGps,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Perbarui GPS'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: controller.nonaktifkanGps,
                    icon: const Icon(Icons.location_off_rounded, size: 16),
                    label: const Text('Matikan'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    final Widget? spotCheckCard = (lap != null &&
            lap.jenis == JenisKehadiran.hadir &&
            lap.waktuKeluar == null &&
            (jadwal.spotCheckAktif || lap.lolosSpotCheck))
        ? Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: lap.lolosSpotCheck
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: lap.lolosSpotCheck
                    ? const Color(0xFF15803D)
                    : const Color(0xFF6D28D9),
              ),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      lap.lolosSpotCheck
                          ? Icons.verified_rounded
                          : Icons.radar_rounded,
                      color: lap.lolosSpotCheck
                          ? const Color(0xFF15803D)
                          : const Color(0xFF6D28D9),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        lap.lolosSpotCheck
                            ? 'Lolos Uji Petik Lokasi (+5 Poin)'
                            : 'Uji Petik HRD aktif. Konfirmasi posisi Anda di kantor.',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                          color: lap.lolosSpotCheck
                              ? const Color(0xFF15803D)
                              : const Color(0xFF4C1D95),
                        ),
                      ),
                    ),
                  ],
                ),
                if (!lap.lolosSpotCheck)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6D28D9),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () async {
                      final String? err =
                          await controller.konfirmasiSpotCheckKaryawan(
                        lap.idLaporan,
                      );
                      if (!context.mounted) return;
                      if (err != null) {
                        _showFeedbackSnackBar(context, err, isError: true);
                      } else {
                        _showFeedbackSnackBar(
                          context,
                          'Uji petik terverifikasi (+5 Poin)!',
                          isError: false,
                        );
                      }
                    },
                    child: const Text(
                      'Verifikasi',
                      style: TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          )
        : null;

    final Widget actionOrReceiptCard;
    if (lap == null) {
      actionOrReceiptCard = Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(
                    Icons.fingerprint_rounded,
                    size: 19,
                    color: Color(0xFF1E3A8A),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Metode Presensi',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih verifikasi GPS langsung atau pindai Rolling QR kantor yang berganti setiap 30 detik.',
                style: TextStyle(
                  fontSize: 11.8,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 46),
                ),
                onPressed: () => _eksekusiKehadiran(context, viaQr: false),
                icon: const Icon(Icons.touch_app_rounded, size: 19),
                label: const Text('Catat Kehadiran (GPS)'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 46),
                ),
                onPressed: () => _eksekusiKehadiran(context, viaQr: true),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                label: const Text('Scan Rolling QR (GPS + QR 30 dtk)'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0xFFE2E8F0)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  minimumSize: const Size(double.infinity, 42),
                ),
                onPressed: () => _showFormIzinModal(context),
                icon: const Icon(Icons.edit_note_rounded, size: 19),
                label: const Text('Berhalangan? Ajukan Izin / Sakit'),
              ),
            ],
          ),
        ),
      );
    } else {
      final bool isHadir = lap.jenis == JenisKehadiran.hadir;
      final bool isSakit = lap.jenis == JenisKehadiran.sakit;
      final Color accent = isHadir
          ? const Color(0xFF15803D)
          : (isSakit ? const Color(0xFFB45309) : const Color(0xFF1E3A8A));
      final Color softBg = isHadir
          ? const Color(0xFFF0FDF4)
          : (isSakit ? const Color(0xFFFFFBEB) : const Color(0xFFEFF6FF));
      final Color borderColor = isHadir
          ? const Color(0xFF86EFAC)
          : (isSakit ? const Color(0xFFFCD34D) : const Color(0xFF93C5FD));
      final String headerTitle = isHadir
          ? 'PRESENSI TERCATAT (+${lap.poinDisiplin} PTS)'
          : (isSakit
              ? 'SAKIT TERCATAT (+${lap.poinDisiplin} PTS)'
              : 'IZIN TERCATAT (+${lap.poinDisiplin} PTS)');
      final IconData headerIcon = isHadir
          ? Icons.verified_rounded
          : (isSakit
              ? Icons.medical_services_outlined
              : Icons.description_outlined);

      actionOrReceiptCard = Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: softBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withAlpha(90),
                        width: 1.2,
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
                          return Icon(headerIcon,
                              color: Colors.white, size: 17);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      headerTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(35),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      lap.kodeVerifikasi,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: <Widget>[
                  KeyValueRow(
                    label: 'Karyawan',
                    value: '${lap.namaKaryawan} (NIP: ${lap.nip})',
                  ),
                  KeyValueRow(label: 'Divisi', value: lap.divisi),
                  KeyValueRow(label: 'Kegiatan', value: lap.namaKegiatan),
                  KeyValueRow(label: 'Metode', value: lap.metode),
                  KeyValueRow(
                    label: isHadir ? 'Waktu Masuk' : 'Waktu Pengajuan',
                    value: GpsUtils.formatWaktuLengkap(lap.waktuMasuk),
                  ),
                  if (lap.waktuKeluar != null)
                    KeyValueRow(
                      label: 'Waktu Pulang',
                      value: GpsUtils.formatWaktuLengkap(lap.waktuKeluar!),
                    ),
                  if (isHadir)
                    KeyValueRow(
                      label: 'Jarak GPS',
                      value:
                          '${lap.jarakMeter.toStringAsFixed(1)}m (Maks. ${lap.batasRadiusMeter.toInt()}m)',
                      valueColor: const Color(0xFF15803D),
                    ),
                  KeyValueRow(
                    label: 'Kode Verifikasi',
                    value: '${lap.kodeVerifikasi} (Anti-Edit)',
                    valueColor: const Color(0xFF1E3A8A),
                  ),
                  if (lap.pilihanVoting != null)
                    KeyValueRow(
                      label: 'Catatan & Vote',
                      value: '[${lap.pilihanVoting}] ${lap.laporanKinerja}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (isHadir && lap.waktuKeluar == null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFF1E3A8A)),
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => _showCheckOutModal(context, lap),
                    icon: const Icon(Icons.rate_review_outlined, size: 16),
                    label: const Text('Check-Out'),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    backgroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: onGoToLaporan,
                  icon: const Icon(Icons.fact_check_outlined, size: 16),
                  label: const Text('Lihat Laporan'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: onFinishToHome,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 17,
                  ),
                  label: const Text('Selesai & Dashboard'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final List<Widget> leftColumn = <Widget>[
      scheduleCard,
      const SizedBox(height: 14),
      gpsCard,
    ];

    final List<Widget> rightColumn = <Widget>[
      if (lap != null &&
          lap.jenis == JenisKehadiran.hadir &&
          lap.waktuKeluar == null) ...<Widget>[
        _buildLiveLocationSharingCard(context, lap),
        const SizedBox(height: 14),
      ],
      if (spotCheckCard != null) ...<Widget>[
        spotCheckCard,
        const SizedBox(height: 14),
      ],
      actionOrReceiptCard,
    ];

    return Container(
      color: const Color(0xFFF1F5F9),
      width: double.infinity,
      height: double.infinity,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                if (constraints.maxWidth >= 740) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 11,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leftColumn,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rightColumn,
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ...leftColumn,
                    const SizedBox(height: 14),
                    ...rightColumn,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}