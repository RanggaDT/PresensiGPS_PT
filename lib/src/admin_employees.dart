part of '../main.dart';

class AdminDatabaseKaryawanView extends StatefulWidget {
  final PresensiController controller;

  const AdminDatabaseKaryawanView({
    super.key,
    required this.controller,
  });

  @override
  State<AdminDatabaseKaryawanView> createState() =>
      _AdminDatabaseKaryawanViewState();
}

class _AdminDatabaseKaryawanViewState extends State<AdminDatabaseKaryawanView> {
  final TextEditingController _cariCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

  void _bukaDialogImporCsv(BuildContext context) {
    final TextEditingController csvCtrl = TextEditingController(
      text:
          '1031,Gilang Ramadhan,IT & Engineering,Data Engineer\n1032,Nabila Azzahra,Keuangan & Akuntansi,Accounting Staff',
    );

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text(
          'Impor CSV Database Karyawan',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Tempel baris CSV (Format: NIP,Nama,Divisi,Jabatan):',
              style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(controller: csvCtrl, maxLines: 4),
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
              final int jml =
                  await widget.controller.imporKaryawanDariCsv(csvCtrl.text);
              if (!mounted || !ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: jml > 0
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB45309),
                  content: Text(
                    jml > 0
                        ? '$jml karyawan baru berhasil diimpor ke Supabase.'
                        : 'Tidak ada data baru (format salah atau NIP duplikat).',
                  ),
                ),
              );
            },
            child: const Text('Impor Sekarang'),
          ),
        ],
      ),
    );
  }

  void _bukaDialogFormKaryawan(BuildContext context, {DataKaryawan? existing}) {
    final bool isEdit = existing != null;
    final TextEditingController nipCtrl =
        TextEditingController(text: existing?.nip ?? '');
    final TextEditingController namaCtrl =
        TextEditingController(text: existing?.namaLengkap ?? '');
    final TextEditingController divisiCtrl =
        TextEditingController(text: existing?.divisi ?? 'IT & Engineering');
    final TextEditingController jabatanCtrl =
        TextEditingController(text: existing?.jabatan ?? '');
    String tipe = existing?.tipeKaryawan ?? 'Tetap';

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return AlertDialog(
              title: Text(
                isEdit
                    ? 'Edit Karyawan (${existing.nip})'
                    : 'Tambah Karyawan Baru',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (!isEdit) ...<Widget>[
                      const Text('NIP',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TextField(controller: nipCtrl),
                      const SizedBox(height: 8),
                    ],
                    const Text('Nama Lengkap',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: namaCtrl),
                    const SizedBox(height: 8),
                    const Text('Divisi',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: divisiCtrl),
                    const SizedBox(height: 8),
                    const Text('Jabatan',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TextField(controller: jabatanCtrl),
                    const SizedBox(height: 8),
                    const Text('Status Karyawan',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    SegmentedButton<String>(
                      segments: const <ButtonSegment<String>>[
                        ButtonSegment<String>(
                            value: 'Tetap', label: Text('Tetap')),
                        ButtonSegment<String>(
                            value: 'Kontrak', label: Text('Kontrak')),
                      ],
                      selected: <String>{tipe},
                      onSelectionChanged: (Set<String> s) =>
                          setModalState(() => tipe = s.first),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isEdit
                          ? 'Kata sandi dikelola di Supabase Auth.'
                          : 'Buat akun Auth dengan email '
                              '<NIP>@presensigps.invalid di Supabase Dashboard, '
                              'lalu tautkan ke profil sesuai supabase/SETUP.md.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Batal')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white),
                  onPressed: () async {
                    final String? err = isEdit
                        ? await widget.controller.editKaryawanAdmin(
                            nip: existing.nip,
                            namaLengkap: namaCtrl.text,
                            divisi: divisiCtrl.text,
                            jabatan: jabatanCtrl.text,
                            tipeKaryawan: tipe,
                          )
                        : await widget.controller.tambahKaryawanAdmin(
                            nip: nipCtrl.text,
                            namaLengkap: namaCtrl.text,
                            divisi: divisiCtrl.text,
                            jabatan: jabatanCtrl.text,
                            tipeKaryawan: tipe,
                          );
                    if (!mounted || !ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                            backgroundColor: const Color(0xFFB91C1C),
                            content: Text(err)),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF15803D),
                        content: Text(isEdit
                            ? 'Data karyawan diperbarui.'
                            : 'Karyawan baru berhasil ditambahkan.'),
                      ),
                    );
                  },
                  child: Text(isEdit ? 'Simpan' : 'Tambah'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _konfirmasiHapusKaryawan(BuildContext context, DataKaryawan k) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Hapus Karyawan?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Text(
            'Hapus ${k.namaLengkap} (NIP: ${k.nip}) beserta seluruh riwayat presensinya dari Supabase?'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final String? err =
                  await widget.controller.hapusKaryawanAdmin(k.nip);
              if (!mounted) return;
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(
                  backgroundColor: err == null
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C),
                  content: Text(err ?? 'Karyawan ${k.nip} berhasil dihapus.'),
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
    final List<DataKaryawan> all = widget.controller.databaseKaryawan;
    final List<DataKaryawan> filtered = _query.isEmpty
        ? all
        : all
            .where(
              (DataKaryawan k) =>
                  k.namaLengkap.toLowerCase().contains(_query) ||
                  k.nip.contains(_query) ||
                  k.divisi.toLowerCase().contains(_query),
            )
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Database Karyawan (${all.length})',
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
                  onPressed: () => _bukaDialogFormKaryawan(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 15),
                  label: const Text(
                    'Tambah',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () => _bukaDialogImporCsv(context),
                  icon: const Icon(Icons.upload_file_rounded, size: 15),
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
        TextField(
          controller: _cariCtrl,
          onChanged: (String v) =>
              setState(() => _query = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded, size: 20),
            labelText: 'Cari NIP, Nama, atau Divisi',
          ),
        ),
        const SizedBox(height: 10),
        ...filtered.map((DataKaryawan k) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(
                    k.nip.substring(k.nip.length - 2),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
                title: Text(
                  '${k.namaLengkap} (NIP: ${k.nip})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  '${k.jabatan} • ${k.divisi}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SoftBadge.blue(k.tipeKaryawan),
                    IconButton(
                      tooltip: 'Edit',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.edit_outlined,
                          size: 18, color: Color(0xFF1E3A8A)),
                      onPressed: () =>
                          _bukaDialogFormKaryawan(context, existing: k),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: Color(0xFFDC2626)),
                      onPressed: () => _konfirmasiHapusKaryawan(context, k),
                    ),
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
// TAB 4 ADMIN: AUDIT KEASLIAN BUKTI DIGITAL (DIGITAL SIGNATURE VERIFIER)
// ----------------------------------------------------------------------------
