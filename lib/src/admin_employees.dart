part of '../main.dart';

// ============================================================================
// 8C. DATABASE KARYAWAN HRD (KPI, FILTER, TABEL RESPONSIF, CRUD, IMPOR CSV)
// ============================================================================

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

  static const List<String> _defaultDivisi = <String>[
    'IT & Engineering',
    'Produk & Desain',
    'Operasional',
    'Keuangan & Akuntansi',
    'HR & General Affairs',
    'Pemasaran',
  ];

  final TextEditingController _cariCtrl = TextEditingController();
  String _query = '';
  String _divisiFilter = 'Semua';
  String _tipeFilter = 'Semua';

  @override
  void dispose() {
    _cariCtrl.dispose();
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

  int _compareNip(String a, String b) {
    final int? numA = int.tryParse(a.trim());
    final int? numB = int.tryParse(b.trim());
    if (numA != null && numB != null) {
      return numA.compareTo(numB);
    }
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  List<String> _collectDivisiOptions(List<DataKaryawan> employees) {
    final Set<String> set = <String>{..._defaultDivisi};
    for (final DataKaryawan k in employees) {
      final String d = k.divisi.trim();
      if (d.isNotEmpty) set.add(d);
    }
    return set.toList();
  }

  Future<void> _bukaDialogImporCsv() async {
    final int? imported = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => _ImporCsvDialog(
        onImport: widget.controller.imporKaryawanDariCsv,
      ),
    );
    if (!mounted || imported == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: imported > 0 ? _green : _amber,
        content: Text(
          imported > 0
              ? '$imported karyawan baru berhasil diimpor ke Supabase.'
              : 'Tidak ada data baru (format salah atau NIP duplikat).',
        ),
      ),
    );
  }

  Future<void> _bukaDialogFormKaryawan({DataKaryawan? existing}) async {
    final bool isEdit = existing != null;
    final List<String> divisiSuggestions =
        _collectDivisiOptions(widget.controller.databaseKaryawan);

    final bool? saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => _FormKaryawanDialog(
        existing: existing,
        divisiSuggestions: divisiSuggestions,
        onSubmit: ({
          required String nip,
          required String namaLengkap,
          required String divisi,
          required String jabatan,
          required String tipeKaryawan,
        }) {
          if (isEdit) {
            return widget.controller.editKaryawanAdmin(
              nip: existing.nip,
              namaLengkap: namaLengkap,
              divisi: divisi,
              jabatan: jabatan,
              tipeKaryawan: tipeKaryawan,
            );
          }
          return widget.controller.tambahKaryawanAdmin(
            nip: nip,
            namaLengkap: namaLengkap,
            divisi: divisi,
            jabatan: jabatan,
            tipeKaryawan: tipeKaryawan,
          );
        },
      ),
    );

    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        content: Text(
          isEdit
              ? 'Data karyawan (${existing.nip}) diperbarui.'
              : 'Karyawan baru berhasil ditambahkan.',
        ),
      ),
    );
  }

  Future<void> _konfirmasiHapusKaryawan(DataKaryawan k) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Karyawan?',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _slateDark,
          ),
        ),
        content: Text(
          'Hapus ${k.namaLengkap} (NIP: ${k.nip}) beserta seluruh riwayat '
          'presensinya dari Supabase? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: _slateBody),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final String? err = await widget.controller.hapusKaryawanAdmin(k.nip);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: err == null ? _green : _red,
        content: Text(err ?? 'Karyawan ${k.nip} berhasil dihapus.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<DataKaryawan> all =
        List<DataKaryawan>.from(widget.controller.databaseKaryawan)
          ..sort((DataKaryawan a, DataKaryawan b) => _compareNip(a.nip, b.nip));

    final Set<String> divisiSet = <String>{
      'Semua',
      ..._collectDivisiOptions(all),
    };
    final List<String> divisiOptions = divisiSet.toList();
    final String activeDivisi =
        divisiOptions.contains(_divisiFilter) ? _divisiFilter : 'Semua';

    final int tetapCount = all
        .where(
          (DataKaryawan k) => k.tipeKaryawan.trim().toLowerCase() == 'tetap',
        )
        .length;
    final int kontrakCount = all
        .where(
          (DataKaryawan k) => k.tipeKaryawan.trim().toLowerCase() == 'kontrak',
        )
        .length;
    final int activeDivisiCount = all
        .map((DataKaryawan k) => k.divisi.trim())
        .where((String d) => d.isNotEmpty)
        .toSet()
        .length;

    final List<DataKaryawan> filtered = all.where((DataKaryawan k) {
      if (activeDivisi != 'Semua' && k.divisi != activeDivisi) return false;
      if (_tipeFilter != 'Semua' &&
          k.tipeKaryawan.trim().toLowerCase() != _tipeFilter.toLowerCase()) {
        return false;
      }
      if (_query.isNotEmpty) {
        final bool match = k.namaLengkap.toLowerCase().contains(_query) ||
            k.nip.toLowerCase().contains(_query) ||
            k.divisi.toLowerCase().contains(_query) ||
            k.jabatan.toLowerCase().contains(_query);
        if (!match) return false;
      }
      return true;
    }).toList();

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
                  _buildHeader(total: all.length, shown: filtered.length),
                  const SizedBox(height: 16),
                  _buildSummaryStrip(
                    total: all.length,
                    tetap: tetapCount,
                    kontrak: kontrakCount,
                    divisi: activeDivisiCount,
                  ),
                  const SizedBox(height: 16),
                  _buildFilterCard(
                    divisiOptions: divisiOptions,
                    activeDivisi: activeDivisi,
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _buildEmptyState(all.isEmpty)
                  else if (isWide)
                    _buildDesktopTable(filtered)
                  else
                    Column(
                      children: filtered
                          .map(
                            (DataKaryawan k) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildMobileCard(k),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({required int total, required int shown}) {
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
                  Icons.badge_rounded,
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
                      'Database Karyawan',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shown == total
                          ? '$total karyawan terdaftar di sistem'
                          : 'Menampilkan $shown dari $total karyawan',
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
                onPressed: _bukaDialogImporCsv,
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: const Text(
                  'Impor CSV',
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
                onPressed: () => _bukaDialogFormKaryawan(),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                label: const Text(
                  'Tambah Karyawan',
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
    required int tetap,
    required int kontrak,
    required int divisi,
  }) {
    final List<Widget> tiles = <Widget>[
      _summaryTile(
        label: 'Total Karyawan',
        value: '$total',
        icon: Icons.groups_rounded,
        color: _navy,
        bg: _navySoft,
      ),
      _summaryTile(
        label: 'Karyawan Tetap',
        value: '$tetap',
        icon: Icons.verified_user_rounded,
        color: _green,
        bg: _greenSoft,
      ),
      _summaryTile(
        label: 'Karyawan Kontrak',
        value: '$kontrak',
        icon: Icons.work_history_rounded,
        color: _amber,
        bg: _amberSoft,
      ),
      _summaryTile(
        label: 'Divisi Aktif',
        value: '$divisi',
        icon: Icons.apartment_rounded,
        color: _sky,
        bg: _skySoft,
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
    required List<String> divisiOptions,
    required String activeDivisi,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _cariCtrl,
                    onChanged: (String v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                    style: const TextStyle(fontSize: 12.8),
                    decoration: InputDecoration(
                      hintText: 'Cari NIP, nama, divisi, atau jabatan...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12.5,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Bersihkan',
                              icon: const Icon(Icons.close_rounded, size: 17),
                              onPressed: () {
                                _cariCtrl.clear();
                                setState(() => _query = '');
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
                    items: divisiOptions
                        .map(
                          (String div) => DropdownMenuItem<String>(
                            value: div,
                            child: Text(div == 'Semua' ? 'Semua Divisi' : div),
                          ),
                        )
                        .toList(),
                    onChanged: (String? val) {
                      if (val != null) {
                        setState(() => _divisiFilter = val);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <String>['Semua', 'Tetap', 'Kontrak'].map((String tipe) {
              final bool selected = _tipeFilter == tipe;
              return ChoiceChip(
                label: Text(tipe == 'Semua' ? 'Semua Status' : tipe),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => setState(() => _tipeFilter = tipe),
                selectedColor: _navy,
                backgroundColor: _surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                side: BorderSide(color: selected ? _navy : _border),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _slateBody,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(List<DataKaryawan> employees) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: _surface,
              border: Border(bottom: BorderSide(color: _border)),
            ),
            child: const Row(
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: Text(
                    'KARYAWAN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _slateMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    'NIP',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _slateMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'DIVISI & JABATAN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _slateMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    'STATUS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _slateMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: Text(
                    'AKSI',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _slateMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < employees.length; i++) ...<Widget>[
            _buildDesktopRow(employees[i]),
            if (i < employees.length - 1)
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopRow(DataKaryawan k) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _navySoft,
                  child: Text(
                    _initialsFromName(k.namaLengkap),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    k.namaLengkap,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.2,
                      fontWeight: FontWeight.w700,
                      color: _slateDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              k.nip,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.4,
                fontWeight: FontWeight.w700,
                color: _slateBody,
                fontFamily: 'monospace',
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  k.jabatan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.8,
                    fontWeight: FontWeight.w600,
                    color: _slateDark,
                  ),
                ),
                Text(
                  k.divisi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.6,
                    color: _slateMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _tipeBadge(k.tipeKaryawan),
            ),
          ),
          SizedBox(
            width: 92,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _bukaDialogFormKaryawan(existing: k),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: _navy,
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _konfirmasiHapusKaryawan(k),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: _red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCard(DataKaryawan k) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 20,
            backgroundColor: _navySoft,
            child: Text(
              _initialsFromName(k.namaLengkap),
              style: const TextStyle(
                fontSize: 12,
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
                  k.namaLengkap,
                  style: const TextStyle(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w800,
                    color: _slateDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${k.jabatan} • ${k.divisi}',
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
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _border),
                      ),
                      child: Text(
                        'NIP ${k.nip}',
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w700,
                          color: _slateBody,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    _tipeBadge(k.tipeKaryawan),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                tooltip: 'Edit',
                visualDensity: VisualDensity.compact,
                onPressed: () => _bukaDialogFormKaryawan(existing: k),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: _navy,
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                visualDensity: VisualDensity.compact,
                onPressed: () => _konfirmasiHapusKaryawan(k),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: _red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tipeBadge(String tipe) {
    final String normalized = tipe.trim().toLowerCase();
    final Color fg = normalized == 'tetap'
        ? _green
        : normalized == 'kontrak'
            ? _amber
            : _navy;
    final Color bg = normalized == 'tetap'
        ? _greenSoft
        : normalized == 'kontrak'
            ? _amberSoft
            : _navySoft;
    final Color border = normalized == 'tetap'
        ? _greenBorder
        : normalized == 'kontrak'
            ? _amberBorder
            : _navyBorder;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        tipe,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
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
              Icons.groups_rounded,
              color: _slateMuted,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            noDataAtAll
                ? 'Database karyawan masih kosong'
                : 'Tidak ada karyawan sesuai filter',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _slateDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            noDataAtAll
                ? 'Tambahkan karyawan satu per satu atau impor batch lewat CSV.'
                : 'Coba ubah kata kunci pencarian, divisi, atau filter status.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: _slateMuted),
          ),
          const SizedBox(height: 14),
          if (noDataAtAll)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              onPressed: () => _bukaDialogFormKaryawan(),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
              label: const Text(
                'Tambah Karyawan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _navy,
                side: const BorderSide(color: _navyBorder),
              ),
              onPressed: () {
                _cariCtrl.clear();
                setState(() {
                  _query = '';
                  _divisiFilter = 'Semua';
                  _tipeFilter = 'Semua';
                });
              },
              child: const Text(
                'Reset Filter',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _ImporCsvDialog extends StatefulWidget {
  final Future<int> Function(String csvText) onImport;

  const _ImporCsvDialog({required this.onImport});

  @override
  State<_ImporCsvDialog> createState() => _ImporCsvDialogState();
}

class _ImporCsvDialogState extends State<_ImporCsvDialog> {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateBody = Color(0xFF475569);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _borderInput = Color(0xFFCBD5E1);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  late final TextEditingController _csvCtrl;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _csvCtrl = TextEditingController(
      text: '1031,Gilang Ramadhan,IT & Engineering,Data Engineer\n'
          '1032,Nabila Azzahra,Keuangan & Akuntansi,Accounting Staff',
    );
  }

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  int get _nonEmptyLineCount => _csvCtrl.text
      .split('\n')
      .where((String line) => line.trim().isNotEmpty)
      .length;

  Future<void> _submit() async {
    if (_submitting) return;
    if (_nonEmptyLineCount == 0) {
      setState(() => _errorText = 'Tempel minimal 1 baris data CSV.');
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final int imported = await widget.onImport(_csvCtrl.text);
      if (!mounted) return;
      Navigator.of(context).pop(imported);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = 'Gagal mengimpor CSV: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int lineCount = _nonEmptyLineCount;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: _navySoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _navyBorder),
                    ),
                    child: const Icon(
                      Icons.upload_file_rounded,
                      color: _navy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Impor CSV Database Karyawan',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: _slateDark,
                          ),
                        ),
                        Text(
                          'Format: NIP,Nama,Divisi,Jabatan',
                          style: TextStyle(
                            fontSize: 11.8,
                            color: _slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: _slateMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: _navySoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _navyBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Satu baris per karyawan tanpa header.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$lineCount baris',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _csvCtrl,
                maxLines: 6,
                enabled: !_submitting,
                onChanged: (_) => setState(() => _errorText = null),
                style: const TextStyle(
                  fontSize: 12.2,
                  fontFamily: 'monospace',
                  color: _slateDark,
                ),
                decoration: InputDecoration(
                  hintText: '1031,Nama Karyawan,Divisi,Jabatan',
                  filled: true,
                  fillColor: _surface,
                  contentPadding: const EdgeInsets.all(12),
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
                    borderSide: const BorderSide(color: _navy, width: 1.4),
                  ),
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: _redSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _redBorder),
                  ),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: _red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: _slateBody),
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 17),
                    label: Text(
                      _submitting ? 'Mengimpor...' : 'Impor Sekarang',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormKaryawanDialog extends StatefulWidget {
  final DataKaryawan? existing;
  final List<String> divisiSuggestions;
  final Future<String?> Function({
    required String nip,
    required String namaLengkap,
    required String divisi,
    required String jabatan,
    required String tipeKaryawan,
  }) onSubmit;

  const _FormKaryawanDialog({
    required this.existing,
    required this.divisiSuggestions,
    required this.onSubmit,
  });

  @override
  State<_FormKaryawanDialog> createState() => _FormKaryawanDialogState();
}

class _FormKaryawanDialogState extends State<_FormKaryawanDialog> {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateBody = Color(0xFF475569);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _borderInput = Color(0xFFCBD5E1);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  late final TextEditingController _nipCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _divisiCtrl;
  late final TextEditingController _jabatanCtrl;
  late String _tipe;
  bool _submitting = false;
  String? _errorText;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final DataKaryawan? k = widget.existing;
    _nipCtrl = TextEditingController(text: k?.nip ?? '');
    _namaCtrl = TextEditingController(text: k?.namaLengkap ?? '');
    _divisiCtrl =
        TextEditingController(text: k?.divisi ?? 'IT & Engineering');
    _jabatanCtrl = TextEditingController(text: k?.jabatan ?? '');
    _tipe = k?.tipeKaryawan ?? 'Tetap';
  }

  @override
  void dispose() {
    _nipCtrl.dispose();
    _namaCtrl.dispose();
    _divisiCtrl.dispose();
    _jabatanCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
      filled: true,
      fillColor: _surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
        borderSide: const BorderSide(color: _navy, width: 1.4),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _slateBody,
        ),
      ),
    );
  }

  Widget _tipeToggleOption(String value) {
    final bool selected = _tipe == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _submitting ? null : () => setState(() => _tipe = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _navy : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : _slateBody,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final String nip = _nipCtrl.text.trim();
    final String nama = _namaCtrl.text.trim();
    final String divisi = _divisiCtrl.text.trim();
    final String jabatan = _jabatanCtrl.text.trim();

    if (!_isEdit && nip.isEmpty) {
      setState(() => _errorText = 'NIP wajib diisi.');
      return;
    }
    if (nama.isEmpty) {
      setState(() => _errorText = 'Nama lengkap wajib diisi.');
      return;
    }
    if (divisi.isEmpty) {
      setState(() => _errorText = 'Divisi wajib diisi.');
      return;
    }
    if (jabatan.isEmpty) {
      setState(() => _errorText = 'Jabatan wajib diisi.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final String? err = await widget.onSubmit(
        nip: _isEdit ? widget.existing!.nip : nip,
        namaLengkap: nama,
        divisi: divisi,
        jabatan: jabatan,
        tipeKaryawan: _tipe,
      );
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _submitting = false;
          _errorText = err;
        });
        return;
      }
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = 'Gagal menyimpan data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = _isEdit
        ? 'Edit Karyawan (${widget.existing!.nip})'
        : 'Tambah Karyawan Baru';

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: _navySoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _navyBorder),
                    ),
                    child: Icon(
                      _isEdit
                          ? Icons.edit_outlined
                          : Icons.person_add_alt_1_rounded,
                      color: _navy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: _slateDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: _slateMuted),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (!_isEdit) ...<Widget>[
                _fieldLabel('NIP'),
                TextField(
                  controller: _nipCtrl,
                  enabled: !_submitting,
                  onChanged: (_) => setState(() => _errorText = null),
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: 'monospace',
                    color: _slateDark,
                  ),
                  decoration: _inputDeco('Contoh: 1033'),
                ),
                const SizedBox(height: 12),
              ],
              _fieldLabel('Nama Lengkap'),
              TextField(
                controller: _namaCtrl,
                enabled: !_submitting,
                onChanged: (_) => setState(() => _errorText = null),
                style: const TextStyle(fontSize: 13, color: _slateDark),
                decoration: _inputDeco('Masukkan nama lengkap karyawan'),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Divisi'),
              TextField(
                controller: _divisiCtrl,
                enabled: !_submitting,
                onChanged: (_) => setState(() => _errorText = null),
                style: const TextStyle(fontSize: 13, color: _slateDark),
                decoration: _inputDeco('Contoh: IT & Engineering'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.divisiSuggestions.take(6).map((String div) {
                  final bool isCurrent = _divisiCtrl.text.trim() == div;
                  return ActionChip(
                    label: Text(div),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: isCurrent ? _navySoft : _surface,
                    side: BorderSide(
                      color: isCurrent ? _navyBorder : _border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? _navy : _slateBody,
                    ),
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                              _divisiCtrl.text = div;
                              _errorText = null;
                            }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Jabatan'),
              TextField(
                controller: _jabatanCtrl,
                enabled: !_submitting,
                onChanged: (_) => setState(() => _errorText = null),
                style: const TextStyle(fontSize: 13, color: _slateDark),
                decoration: _inputDeco('Contoh: Data Engineer'),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Status Karyawan'),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderInput),
                ),
                child: Row(
                  children: <Widget>[
                    _tipeToggleOption('Tetap'),
                    const SizedBox(width: 4),
                    _tipeToggleOption('Kontrak'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: _slateMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isEdit
                            ? 'Kata sandi akun karyawan dikelola langsung di Supabase Auth.'
                            : 'Buat akun Auth dengan email <NIP>@presensigps.invalid '
                                'di Supabase Dashboard, lalu tautkan ke profil sesuai '
                                'supabase/SETUP.md.',
                        style: const TextStyle(
                          fontSize: 11.4,
                          color: _slateBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: _redSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _redBorder),
                  ),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: _red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: _slateBody),
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isEdit ? Icons.save_rounded : Icons.add_rounded,
                            size: 17,
                          ),
                    label: Text(
                      _submitting
                          ? 'Menyimpan...'
                          : _isEdit
                              ? 'Simpan Perubahan'
                              : 'Tambah Karyawan',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}