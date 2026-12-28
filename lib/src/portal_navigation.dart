part of '../main.dart';

// ============================================================================
// 7. PORTAL KARYAWAN (DASHBOARD, PRESENSI GPS/QR, & LAPORAN DIGITAL)
// ============================================================================

class _PortalDestination {
  final String label;
  final IconData icon;

  const _PortalDestination({required this.label, required this.icon});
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
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFFCBD5E1),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded),
                ),
                const SizedBox(width: 4),
              ],
            ),
            drawer: persistentSidebar
                ? null
                : Drawer(
                    width: math.min(320.0, constraints.maxWidth * 0.88),
                    child: sidebar,
                  ),
            body: Row(
              children: <Widget>[
                if (persistentSidebar) SizedBox(width: 248, child: sidebar),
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
              padding: const EdgeInsets.fromLTRB(19, 20, 16, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1D4ED8),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'NKD',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'PRESENSI / GPS',
                          style: TextStyle(
                            color: Color(0xFF172033),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: const Color(0xFFDBEAFE),
                        child: Text(
                          initials.isEmpty ? 'U' : initials,
                          style: const TextStyle(
                            color: Color(0xFF1D4ED8),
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
                                color: Color(0xFF172033),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.role == UserRole.admin
                                  ? 'HRD / ADMIN'
                                  : 'NIP ${user.nipOrUsername}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE5EAF1)),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                itemCount: destinations.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: 3),
                itemBuilder: (BuildContext context, int index) {
                  final _PortalDestination destination = destinations[index];
                  final bool selected = index == selectedIndex;
                  return Material(
                    color:
                        selected ? const Color(0xFF1D4ED8) : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => onDestinationSelected(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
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
                            Text(
                              destination.label,
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF334155),
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 13),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: const Color(0xFF9A4938),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Keluar dari akun',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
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
      color: const Color(0xFFF4F7FB),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text(
            'IDENTITAS AKUN',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFF142B4D), Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF1D4ED8).withAlpha(24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 31,
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(
                    initials.isEmpty ? 'U' : initials,
                    style: const TextStyle(
                      color: Color(0xFF1D4ED8),
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.namaLengkap,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isAdmin ? 'HRD / ADMIN' : 'KARYAWAN',
                        style: const TextStyle(
                          color: Color(0xFFBFDBFE),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE5EAF1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: <Widget>[
                _ProfileDetailRow(
                  label: isAdmin ? 'Username HRD' : 'NIP',
                  value: user.nipOrUsername,
                ),
                const Divider(height: 1, indent: 15, endIndent: 15),
                _ProfileDetailRow(
                  label: 'Jabatan / Divisi',
                  value: user.divisiAtauJabatan,
                ),
                const Divider(height: 1, indent: 15, endIndent: 15),
                _ProfileDetailRow(
                  label: 'Tipe akun',
                  value: isAdmin ? 'Administrator HRD' : 'Karyawan',
                ),
                const Divider(height: 1, indent: 15, endIndent: 15),
                _ProfileDetailRow(label: 'ID sesi', value: user.id),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Data profil dikelola oleh HRD. Hubungi administrator jika nama, jabatan, atau divisi perlu diperbarui.',
            style: TextStyle(
              color: Color(0xFF716B5F),
              fontSize: 11,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF9A4938),
              side: const BorderSide(color: Color(0xFFB88C7C)),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text(
              'Keluar dari akun',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF172033),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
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
        backgroundColor: Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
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
      title: 'Ruang karyawan',
      subtitle: 'NIP ${user.nipOrUsername} · ${user.divisiAtauJabatan}',
      selectedIndex: _tabIndex,
      destinations: const <_PortalDestination>[
        _PortalDestination(label: 'Dashboard', icon: Icons.space_dashboard),
        _PortalDestination(label: 'Hari ini', icon: Icons.today),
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
