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
      apiErr ?? 'Presensi GPS berhasil tercatat ke Supabase!',
      isError: apiErr != null,
    );
  }

  void _showGpsPromptDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: const Icon(
          Icons.location_off_rounded,
          color: Color(0xFFD97706),
          size: 38,
        ),
        title: const Text(
          'Aktifkan Lokasi GPS',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Lokasi GPS wajib aktif untuk memverifikasi radius kantor.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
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
        title: const Text(
          'Scan Rolling QR (30 Detik)',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF16A34A)),
              ),
              child: Column(
                children: <Widget>[
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 48,
                    color: Color(0xFF15803D),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Token: $tokenAktif (Rotasi ${sisaDetik}d)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                  Text(
                    'Jarak GPS: ${controller.jarakTerdeteksiMeter.toStringAsFixed(1)}m (Valid)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF166534),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Token Rolling QR Terbaca:',
              style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(controller: kodeCtrl),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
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
                apiErr ?? 'Presensi Rolling QR berhasil tercatat ke Supabase!',
                isError: apiErr != null,
              );
            },
            child: const Text('Verifikasi QR'),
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
              title: const Text(
                'Check-Out & Kuorum Rapat',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Voting Kuorum Karyawan Dalam Radius:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            jadwal.topikVoting,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: const <ButtonSegment<String>>[
                              ButtonSegment<String>(
                                value: 'Setuju',
                                label: Text('Setuju'),
                              ),
                              ButtonSegment<String>(
                                value: 'Revisi',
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
                    const SizedBox(height: 12),
                    const Text(
                      'Ringkasan Pekerjaan Hari Ini (Wajib):',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(controller: kinerjaCtrl, maxLines: 2),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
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
                      'Check-Out & laporan kinerja tersimpan (+5 Poin)!',
                      isError: false,
                    );
                  },
                  child: const Text('Simpan & Check-Out'),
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
        icon: const Icon(
          Icons.location_searching_rounded,
          color: Color(0xFF1E3A8A),
          size: 36,
        ),
        title: const Text(
          'Bagikan lokasi GPS?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Jika Anda setuju, koordinat GPS perangkat akan dikirim ke HRD selama shift dan terlihat pada menu Pantau. '
          'Aplikasi hanya memperbarui lokasi saat terbuka di layar (foreground), bukan saat berjalan di latar. '
          'Berbagi berhenti saat Anda check-out, keluar, mematikan GPS, atau aplikasi masuk ke latar. '
          'Anda dapat menghentikannya kapan saja.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tidak sekarang'),
          ),
          FilledButton(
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
    return Card(
      color:
          sharingThisReport ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  sharingThisReport
                      ? Icons.gps_fixed_rounded
                      : Icons.location_on_outlined,
                  color: sharingThisReport
                      ? const Color(0xFF15803D)
                      : const Color(0xFF1E3A8A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sharingThisReport
                        ? 'Berbagi lokasi sedang aktif'
                        : 'Bagikan lokasi ke HRD',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (sharingThisReport)
                  SoftBadge.green(
                    'LIVE',
                    icon: Icons.circle,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              !controller.liveLocationDidukung
                  ? 'Fitur live GPS menunggu backend terbaru dipasang oleh admin.'
                  : sharingThisReport
                      ? 'Lokasi dikirim saat aplikasi berada di layar. Berhenti otomatis saat check-out atau aplikasi masuk ke latar.'
                      : 'Opsional. HRD melihat lokasi hanya setelah Anda menyetujui.',
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 11,
                height: 1.35,
              ),
            ),
            if (error != null && sharingThisReport) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'Pembaruan lokasi gagal: $error',
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: OutlinedButton.icon(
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
                        size: 17,
                      ),
                label: Text(
                  controller.memulaiBerbagiLokasi
                      ? 'Mengaktifkan lokasi...'
                      : sharingThisReport
                          ? 'Hentikan berbagi lokasi'
                          : controller.berbagiLokasiAktif
                              ? 'Lokasi presensi lain sedang dibagikan'
                              : 'Aktifkan berbagi GPS live',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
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
              title: const Text(
                'Pengajuan Izin / Sakit',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SegmentedButton<JenisKehadiran>(
                    segments: const <ButtonSegment<JenisKehadiran>>[
                      ButtonSegment<JenisKehadiran>(
                        value: JenisKehadiran.izin,
                        label: Text('Izin'),
                      ),
                      ButtonSegment<JenisKehadiran>(
                        value: JenisKehadiran.sakit,
                        label: Text('Sakit'),
                      ),
                    ],
                    selected: <JenisKehadiran>{jenis},
                    onSelectionChanged: (Set<JenisKehadiran> s) {
                      setModalState(() => jenis = s.first);
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Alasan Singkat:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  TextField(controller: alasanCtrl, maxLines: 2),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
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
                      'Pengajuan izin dikirim ke HRD.',
                      isError: false,
                    );
                  },
                  child: const Text('Kirim'),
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
        content: Text(
          msg,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    SoftBadge.blue('${jadwal.id} • ${jadwal.kategori}'),
                    SoftBadge.purple(
                      'QR: $tokenQr (${sisaDetik}d)',
                      icon: Icons.sync_lock_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  jadwal.namaKegiatan,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                KeyValueRow(label: 'Lokasi', value: jadwal.lokasi),
                KeyValueRow(
                  label: 'Waktu',
                  value:
                      '${GpsUtils.formatTanggal(jadwal.tanggal)} (${GpsUtils.formatJam(jadwal.jamMulai)} – ${GpsUtils.formatJam(jadwal.jamSelesai)})',
                ),
                KeyValueRow(
                  label: 'Radius Kantor',
                  value:
                      'Maks ${maks}m • Sesi ${jadwal.sesiDibuka ? "Dibuka" : "Ditutup"}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Text(
                      'Radar GPS & Anti-Fake GPS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    if (!gpsOn)
                      SoftBadge.amber('GPS Nonaktif', icon: Icons.location_off)
                    else if (isAnomali)
                      SoftBadge.red(
                        'Anomali Mock GPS!',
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
                const SizedBox(height: 10),
                if (controller.sedangMendeteksiGps)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                else if (!gpsOn) ...<Widget>[
                  if (controller.gpsError != null) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(9),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        controller.gpsError!,
                        style: const TextStyle(
                          fontSize: 11.2,
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: controller.aktifkanGps,
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text(
                        'Deteksi Lokasi GPS Asli',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ] else ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (jrk / (maks * 2)).clamp(0.05, 1.0),
                      minHeight: 7,
                      backgroundColor: const Color(0xFFE2E8F0),
                      color: isAnomali
                          ? const Color(0xFF7C2D12)
                          : (inRadius
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFDC2626)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Koordinat: ${controller.userLat?.toStringAsFixed(6)}, ${controller.userLng?.toStringAsFixed(6)} (Akurasi ±${(controller.akurasiMeter ?? 0).toStringAsFixed(1)}m)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAnomali
                        ? 'Peringatan: Terdeteksi Mock GPS / Kecepatan ${controller.kecepatanPerpindahanMps.toStringAsFixed(1)} m/s'
                        : 'Sensor Asli: Kecepatan ${controller.kecepatanPerpindahanMps.toStringAsFixed(1)} m/s (Normal)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isAnomali
                          ? const Color(0xFFB91C1C)
                          : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: controller.aktifkanGps,
                          icon: const Icon(Icons.refresh_rounded, size: 15),
                          label: const Text(
                            'Perbarui GPS',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB91C1C),
                          ),
                          onPressed: controller.nonaktifkanGps,
                          icon:
                              const Icon(Icons.location_off_rounded, size: 15),
                          label: const Text(
                            'Matikan',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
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
        const SizedBox(height: 12),
        if (lap != null &&
            lap.jenis == JenisKehadiran.hadir &&
            lap.waktuKeluar == null) ...<Widget>[
          _buildLiveLocationSharingCard(context, lap),
          const SizedBox(height: 12),
        ],
        if (lap != null &&
            lap.jenis == JenisKehadiran.hadir &&
            lap.waktuKeluar == null &&
            (jadwal.spotCheckAktif || lap.lolosSpotCheck)) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: lap.lolosSpotCheck
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: lap.lolosSpotCheck
                    ? const Color(0xFF15803D)
                    : const Color(0xFF6D28D9),
              ),
            ),
            child: Row(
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
                Expanded(
                  child: Text(
                    lap.lolosSpotCheck
                        ? 'Lolos Uji Petik Lokasi (+5 Poin)'
                        : 'Uji Petik HRD Aktif! Konfirmasi posisi di kantor.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: lap.lolosSpotCheck
                          ? const Color(0xFF15803D)
                          : const Color(0xFF4C1D95),
                    ),
                  ),
                ),
                if (!lap.lolosSpotCheck)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6D28D9),
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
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
                          'Uji Petik terverifikasi (+5 Poin)!',
                          isError: false,
                        );
                      }
                    },
                    child: const Text(
                      'Verifikasi',
                      style: TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (lap == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'Metode Presensi',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () =>
                          _eksekusiKehadiran(context, viaQr: false),
                      icon: const Icon(Icons.touch_app_rounded, size: 19),
                      label: const Text(
                        'Klik Absen Kehadiran (GPS)',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _eksekusiKehadiran(context, viaQr: true),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                      label: const Text(
                        'Scan Rolling QR (GPS + QR 30d)',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _showFormIzinModal(context),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text(
                      'Berhalangan? Ajukan Izin / Sakit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF15803D),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.verified_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lap.jenis == JenisKehadiran.hadir
                              ? 'PRESENSI TERCATAT (+${lap.poinDisiplin} PTS)'
                              : 'IZIN TERCATAT (+${lap.poinDisiplin} PTS)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      Text(
                        lap.kodeVerifikasi,
                        style: const TextStyle(
                          color: Color(0xFFDCFCE7),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                KeyValueRow(
                  label: 'Karyawan',
                  value: '${lap.namaKaryawan} (NIP: ${lap.nip})',
                ),
                KeyValueRow(label: 'Divisi', value: lap.divisi),
                KeyValueRow(label: 'Kegiatan', value: lap.namaKegiatan),
                KeyValueRow(label: 'Metode', value: lap.metode),
                KeyValueRow(
                  label: 'Waktu Masuk',
                  value: GpsUtils.formatWaktuLengkap(lap.waktuMasuk),
                ),
                if (lap.waktuKeluar != null)
                  KeyValueRow(
                    label: 'Waktu Pulang',
                    value: GpsUtils.formatWaktuLengkap(lap.waktuKeluar!),
                  ),
                if (lap.jenis == JenisKehadiran.hadir)
                  KeyValueRow(
                    label: 'Jarak GPS',
                    value:
                        '${lap.jarakMeter.toStringAsFixed(1)}m (Maks ${lap.batasRadiusMeter.toInt()}m)',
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
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    if (lap.jenis == JenisKehadiran.hadir &&
                        lap.waktuKeluar == null) ...<Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF1E3A8A),
                            side: const BorderSide(color: Color(0xFF1E3A8A)),
                          ),
                          onPressed: () => _showCheckOutModal(context, lap),
                          icon:
                              const Icon(Icons.rate_review_outlined, size: 16),
                          label: const Text(
                            'Check-Out',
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
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: onFinishToHome,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 17,
                        ),
                        label: const Text(
                          'Selesai & Dashboard',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
