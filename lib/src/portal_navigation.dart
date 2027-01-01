part of '../main.dart';

// ============================================================================
// 7. PORTAL KARYAWAN (DASHBOARD, PRESENSI GPS/QR, & LAPORAN DIGITAL)
// ============================================================================

class _PortalDestination {
  final String label;
  final IconData icon;

  const _PortalDestination({required this.label, required this.icon});
}

Future<void> _confirmLogout(
  BuildContext context,
  VoidCallback onLogout,
) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Row(
        children: <Widget>[
          Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Keluar dari akun?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
      content: const Text(
        'Sesi Anda saat ini akan diakhiri. Anda perlu login kembali untuk mengakses portal PresensiGPS.',
        style: TextStyle(
          fontSize: 13,
          color: Color(0xFF475569),
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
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
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(
            'Ya, Keluar',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    onLogout();
  }
}

class _PortalNavigationShell extends StatelessWidget {
  final UserSession user;
  final String title;
  final String subtitle;
  final int selectedIndex;
  final List<_PortalDestination> destinations;
  final List<Widget> pages;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onLogout;
  final Color? backgroundColor;

  const _PortalNavigationShell({
    required this.user,
    required this.title,
    required this.subtitle,
    required this.selectedIndex,
    required this.destinations,
    required this.pages,
    required this.onDestinationSelected,
    required this.onLogout,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool persistentSidebar = constraints.maxWidth >= 820;

          void selectDestination(int index) {
            if (!persistentSidebar) Navigator.of(context).pop();
            onDestinationSelected(index);
          }

          final Widget sidebar = _PortalSidebar(
            user: user,
            destinations: destinations,
            selectedIndex: selectedIndex,
            onDestinationSelected: selectDestination,
            onLogout: onLogout,
          );

          return Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(
              toolbarHeight: 62,
              shape: const Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
              leading: persistentSidebar
                  ? null
                  : Builder(
                      builder: (BuildContext context) => IconButton(
                        tooltip: 'Buka menu',
                        onPressed: () => Scaffold.of(context).openDrawer(),
                        icon: const Icon(Icons.menu_rounded),
                      ),
                    ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                if (persistentSidebar)
                  Padding(
                    padding: const EdgeInsets.only(right: 18),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF16A34A),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              user.role == UserRole.admin
                                  ? 'Portal HRD'
                                  : 'Portal Karyawan',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            drawer: persistentSidebar
                ? null
                : Drawer(
                    width: math.min(300.0, constraints.maxWidth * 0.86),
                    child: sidebar,
                  ),
            body: Row(
              children: <Widget>[
                if (persistentSidebar)
                  Container(
                    width: 256,
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: sidebar,
                  ),
                Expanded(child: pages[selectedIndex]),
              ],
            ),
          );
        },
      );
}

class _PortalSidebar extends StatelessWidget {
  final UserSession user;
  final List<_PortalDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onLogout;

  const _PortalSidebar({
    required this.user,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> nameParts =
        user.namaLengkap.trim().split(RegExp(r'\s+'));
    final String initials = nameParts
        .where((String part) => part.isNotEmpty)
        .take(2)
        .map((String part) => part[0].toUpperCase())
        .join();

    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF1E3A8A).withAlpha(60),
                            width: 1.5,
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
                                color: const Color(0xFF1E3A8A),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'PresensiGPS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              kNamaPerusahaan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0xFFDBEAFE),
                          child: Text(
                            initials.isEmpty ? 'U' : initials,
                            style: const TextStyle(
                              color: Color(0xFF1E3A8A),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user.namaLengkap,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.role == UserRole.admin
                                    ? 'HRD / Admin'
                                    : 'NIP ${user.nipOrUsername}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 10.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 14, 16, 6),
              child: Text(
                'MENU UTAMA',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                itemCount: destinations.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: 4),
                itemBuilder: (BuildContext context, int index) {
                  final _PortalDestination destination = destinations[index];
                  final bool selected = index == selectedIndex;
                  return Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF1E3A8A)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: selected
                          ? <BoxShadow>[
                              BoxShadow(
                                color: const Color(0xFF1E3A8A).withAlpha(45),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        hoverColor: const Color(0xFFF1F5F9),
                        onTap: () => onDestinationSelected(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11.5,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                destination.icon,
                                size: 19,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  destination.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF334155),
                                    fontSize: 12.8,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: const Color(0xFFB91C1C),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _confirmLogout(context, onLogout),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Keluar dari akun',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountProfileTab extends StatelessWidget {
  final UserSession user;
  final VoidCallback onLogout;

  const _AccountProfileTab({required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final List<String> nameParts =
        user.namaLengkap.trim().split(RegExp(r'\s+'));
    final String initials = nameParts
        .where((String part) => part.isNotEmpty)
        .take(2)
        .map((String part) => part[0].toUpperCase())
        .join();
    final bool isAdmin = user.role == UserRole.admin;

    return Container(
      color: const Color(0xFFF1F5F9),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const Text(
                'IDENTITAS AKUN',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 12),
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
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withAlpha(110),
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 29,
                        backgroundColor: const Color(0xFFDBEAFE),
                        child: Text(
                          initials.isEmpty ? 'U' : initials,
                          style: const TextStyle(
                            color: Color(0xFF1E3A8A),
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.namaLengkap,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(30),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAdmin ? 'HRD / ADMIN' : 'KARYAWAN',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16A34A).withAlpha(55),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAdmin
                                      ? user.nipOrUsername
                                      : 'NIP ${user.nipOrUsername}',
                                  style: const TextStyle(
                                    color: Color(0xFFDCFCE7),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withAlpha(65),
                          width: 1.5,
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
                            return const Icon(
                              Icons.verified_user_rounded,
                              color: Colors.white,
                              size: 20,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: <Widget>[
                    _ProfileDetailRow(
                      icon: Icons.badge_outlined,
                      label: isAdmin ? 'Username HRD' : 'NIP',
                      value: user.nipOrUsername,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileDetailRow(
                      icon: Icons.work_outline_rounded,
                      label: 'Jabatan / Divisi',
                      value: user.divisiAtauJabatan,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileDetailRow(
                      icon: Icons.manage_accounts_outlined,
                      label: 'Tipe Akun',
                      value: isAdmin ? 'Administrator HRD' : 'Karyawan',
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileDetailRow(
                      icon: Icons.tag_rounded,
                      label: isAdmin ? 'ID Akun' : 'ID Karyawan',
                      value: user.id,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'INFORMASI SISTEM & KEBIJAKAN',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: <Widget>[
                    _ProfileDetailRow(
                      icon: Icons.apartment_rounded,
                      label: 'Perusahaan',
                      value: kNamaPerusahaan,
                    ),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileDetailRow(
                      icon: Icons.radar_rounded,
                      label: 'Batas Geofence',
                      value: 'Maks. 50 meter dari titik kantor',
                    ),
                    Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileDetailRow(
                      icon: Icons.qr_code_2_rounded,
                      label: 'Metode Presensi',
                      value: 'Geofencing GPS & Dynamic Rolling QR',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFF1E3A8A),
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Data profil dikelola oleh HRD. Hubungi administrator jika nama, jabatan, divisi, atau kata sandi akun perlu diperbarui.',
                        style: TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontSize: 11.8,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 18, color: const Color(0xFF64748B)),
            const SizedBox(width: 10),
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}

class KaryawanPortalView extends StatefulWidget {
  final PresensiController controller;

  const KaryawanPortalView({
    super.key,
    required this.controller,
  });

  @override
  State<KaryawanPortalView> createState() => _KaryawanPortalViewState();
}

class _KaryawanPortalViewState extends State<KaryawanPortalView> {
  static const List<String> _tabTitles = <String>[
    'Dashboard Karyawan',
    'Hari Ini',
    'Presensi GPS & QR',
    'Laporan Kehadiran',
    'Profil Akun',
  ];

  int _tabIndex = 0;

  void _bukaHalamanAbsen(String idJadwal) {
    widget.controller.pilihJadwal(idJadwal);
    setState(() => _tabIndex = 2);
  }

  void _bukaAbsensiHarian() {
    setState(() => _tabIndex = 1);
  }

  void _bukaHalamanLaporan() {
    setState(() => _tabIndex = 3);
  }

  void _kembaliKeDashboardSelesai() {
    setState(() => _tabIndex = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        content: Text('Kembali ke Dashboard Karyawan.'),
      ),
    );
  }

  Future<void> _logout() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await widget.controller.logout();
    if (error != null && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text('Logout: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final UserSession user = widget.controller.currentUser!;

    final List<Widget> views = <Widget>[
      KaryawanHomeDashboardTab(
        controller: widget.controller,
        onSelectJadwal: _bukaHalamanAbsen,
        onOpenDailyAttendance: _bukaAbsensiHarian,
      ),
      KaryawanAbsensiHarianTab(
        controller: widget.controller,
        onSelectJadwal: _bukaHalamanAbsen,
      ),
      KaryawanPresensiActionTab(
        controller: widget.controller,
        onGoToLaporan: _bukaHalamanLaporan,
        onFinishToHome: _kembaliKeDashboardSelesai,
      ),
      KaryawanLaporanTab(
        controller: widget.controller,
        onFinishToHome: _kembaliKeDashboardSelesai,
      ),
      _AccountProfileTab(user: user, onLogout: _logout),
    ];

    return _PortalNavigationShell(
      user: user,
      title: _tabTitles[_tabIndex],
      subtitle: 'NIP ${user.nipOrUsername} · ${user.divisiAtauJabatan}',
      selectedIndex: _tabIndex,
      destinations: const <_PortalDestination>[
        _PortalDestination(label: 'Dashboard', icon: Icons.space_dashboard),
        _PortalDestination(label: 'Hari Ini', icon: Icons.today),
        _PortalDestination(label: 'Presensi', icon: Icons.my_location),
        _PortalDestination(label: 'Laporan', icon: Icons.fact_check_outlined),
        _PortalDestination(label: 'Profil', icon: Icons.person_outline),
      ],
      pages: views,
      onDestinationSelected: (int index) => setState(() => _tabIndex = index),
      onLogout: _logout,
    );
  }
}