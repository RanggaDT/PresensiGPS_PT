part of '../main.dart';

class KaryawanLaporanTab extends StatelessWidget {
  final PresensiController controller;
  final VoidCallback onFinishToHome;

  const KaryawanLaporanTab({
    super.key,
    required this.controller,
    required this.onFinishToHome,
  });

  @override
  Widget build(BuildContext context) {
    final List<LaporanPresensi> list = controller.riwayatLaporanUserLogin;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const Text(
              'Bukti Kehadiran Saya',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            SoftBadge.purple(
              'Total: ${controller.totalPoinUserLogin} Poin',
              icon: Icons.stars_rounded,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Belum ada riwayat presensi tercatat.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            ),
          )
        else
          ...list.map((LaporanPresensi item) {
            final bool isHadir = item.jenis == JenisKehadiran.hadir;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          isHadir
                              ? SoftBadge.green(
                                  'HADIR • +${item.poinDisiplin} Pts',
                                  icon: Icons.verified_rounded,
                                )
                              : SoftBadge.blue(
                                  '${item.metode} • +${item.poinDisiplin} Pts',
                                ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: item.kodeVerifikasi),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF1E3A8A),
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(
                                    'Kode ${item.kodeVerifikasi} disalin.',
                                  ),
                                ),
                              );
                            },
                            child: SoftBadge.purple(
                              item.kodeVerifikasi,
                              icon: Icons.copy_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.namaKegiatan,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      KeyValueRow(label: 'Metode', value: item.metode),
                      KeyValueRow(
                        label: 'Waktu Masuk',
                        value: GpsUtils.formatWaktuLengkap(item.waktuMasuk),
                      ),
                      if (item.laporanKinerja != null)
                        KeyValueRow(
                          label: 'Catatan & Vote',
                          value:
                              '[${item.pilihanVoting}] ${item.laporanKinerja}',
                        ),
                      KeyValueRow(
                        label: 'Status',
                        value: item.lolosSpotCheck
                            ? 'Terverifikasi + Lolos Uji Petik ✓'
                            : (item.statusVerifikasi ==
                                    StatusVerifikasi.terverifikasi
                                ? 'Terverifikasi ✓'
                                : 'Menunggu HRD'),
                        valueColor: const Color(0xFF15803D),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 8),
        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: onFinishToHome,
            icon: const Icon(Icons.check_circle_rounded, size: 19),
            label: const Text(
              'SELESAI & KEMBALI KE DASHBOARD',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }
}
