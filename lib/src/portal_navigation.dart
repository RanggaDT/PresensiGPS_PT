part of '../main.dart';

// ============================================================================
// 7. NAVIGASI PORTAL, PROFIL AKUN, & SHELL KARYAWAN (LIGHT MODE NAVY-SLATE)
// ============================================================================

String _portalInitials(String name) {
  final List<String> words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String w) => RegExp(r'[A-Za-z0-9]').hasMatch(w))
      .toList();
  if (words.isEmpty) return 'U';
  return words.take(2).map((String w) {
    final Match? match = RegExp(r'[A-Za-z0-9]').firstMatch(w);
    return (match?.group(0) ?? w[0]).toUpperCase();
  }).join();
}

class _PortalDestination {
  final String label;
  final IconData icon;
  final IconData? activeIcon;
  const _PortalDestination({
    required this.label,
    required this.icon,
    this.activeIcon,
  });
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
      title: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: const Icon(
              Icons.logout_rounded,
              color: Color(0xFFDC2626),
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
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
        'Sesi Anda saat ini akan diakhiri. Anda perlu login kembali untuk '
        'mengakses portal PresensiGPS.',
        style: TextStyle(
          fontSize: 13,
          color: Color(0xFF475569),
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF475569),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(
            'Batal',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
            elevation: 0,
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
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateBody = Color(0xFF475569);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _canvas = Color(0xFFF1F5F9);
  static const Color _greenDot = Color(0xFF16A34A);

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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool persistentSidebar = constraints.maxWidth >= 900;
        final int safeIndex = pages.isEmpty
            ? 0
            : selectedIndex.clamp(0, pages.length - 1);
        final int safeDestIndex = destinations.isEmpty
            ? 0
            : selectedIndex.clamp(0, destinations.length - 1);

        return Scaffold(
          backgroundColor: backgroundColor ?? _canvas,
          appBar: AppBar(
            toolbarHeight: 64,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            automaticallyImplyLeading: false,
            iconTheme: const IconThemeData(color: _slateDark),
            shape: const Border(
              bottom: BorderSide(color: _border),
            ),
            leading: persistentSidebar
                ? null
                : Builder(
                    builder: (BuildContext menuContext) => IconButton(
                      tooltip: 'Buka menu',
                      onPressed: () => Scaffold.of(menuContext).openDrawer(),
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
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _slateDark,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.6,
                    color: _slateMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              if (persistentSidebar)
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (constraints.maxWidth >= 1120) ...<Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 12.5,
                                color: _slateMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                GpsUtils.formatTanggal(DateTime.now()),
                                style: const TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w600,
                                  color: _slateBody,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _navySoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _navyBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: _greenDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              user.role == UserRole.admin
                                  ? 'Portal HRD'
                                  : 'Portal Karyawan',
                              style: const TextStyle(
                                fontSize: 11.2,
                                fontWeight: FontWeight.w700,
                                color: _navy,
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
          drawer: persistentSidebar
              ? null
              : Drawer(
                  width: math.min(300.0, constraints.maxWidth * 0.86),
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  child: Builder(
                    builder: (BuildContext drawerCtx) => _PortalSidebar(
                      user: user,
                      destinations: destinations,
                      selectedIndex: safeDestIndex,
                      onDestinationSelected: (int index) {
                        Scaffold.maybeOf(drawerCtx)?.closeDrawer();
                        onDestinationSelected(index);
                      },
                      onRequestLogout: () {
                        Scaffold.maybeOf(drawerCtx)?.closeDrawer();
                        _confirmLogout(context, onLogout);
                      },
                    ),
                  ),
                ),
          body: Row(
            children: <Widget>[
              if (persistentSidebar)
                Container(
                  width: 256,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right: BorderSide(color: _border),
                    ),
                  ),
                  child: _PortalSidebar(
                    user: user,
                    destinations: destinations,
                    selectedIndex: safeDestIndex,
                    onDestinationSelected: onDestinationSelected,
                    onRequestLogout: () => _confirmLogout(context, onLogout),
                  ),
                ),
              Expanded(
                child: pages.isEmpty
                    ? const SizedBox.shrink()
                    : pages[safeIndex],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PortalSidebar extends StatelessWidget {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateDark = Color(0xFF0F172A);
  static const Color _slateBody = Color(0xFF334155);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _red = Color(0xFFB91C1C);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  final UserSession user;
  final List<_PortalDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onRequestLogout;

  const _PortalSidebar({
    required this.user,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onRequestLogout,
  });

  @override
  Widget build(BuildContext context) {
    final String initials = _portalInitials(user.namaLengkap);
    final bool isAdmin = user.role == UserRole.admin;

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
                          border: Border.all(color: _navyBorder, width: 1.5),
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
                                color: _navy,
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
                                color: _slateDark,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.1,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              kNamaPerusahaan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _slateMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: _navySoft,
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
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
                                  color: _slateDark,
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAdmin
                                    ? 'HRD / Admin'
                                    : 'NIP ${user.nipOrUsername}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _slateMuted,
                                  fontSize: 10.5,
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
            const Divider(height: 1, color: _border),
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
                  final IconData displayIcon = selected
                      ? (destination.activeIcon ?? destination.icon)
                      : destination.icon;

                  return Semantics(
                    button: true,
                    selected: selected,
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? _navy : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: selected
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: _navy.withAlpha(40),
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
                          hoverColor: selected ? null : _surface,
                          onTap: () => onDestinationSelected(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11.5,
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  displayIcon,
                                  size: 19,
                                  color: selected ? Colors.white : _slateMuted,
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    destination.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          selected ? Colors.white : _slateBody,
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
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: _red,
                  backgroundColor: _redSoft,
                  side: const BorderSide(color: _redBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onRequestLogout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Keluar dari akun',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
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
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFF1D4ED8);
  static const Color _navySoft = Color(0xFFEFF6FF);
  static const Color _navyBorder = Color(0xFFBFDBFE);
  static const Color _slateMuted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _canvas = Color(0xFFF1F5F9);
  static const Color _green = Color(0xFF15803D);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  final UserSession user;
  final VoidCallback onLogout;

  const _AccountProfileTab({
    required this.user,
    required this.onLogout,
  });

  void _salinNilai(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        content: Text('$label disalin ke Clipboard.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String initials = _portalInitials(user.namaLengkap);
    final bool isAdmin = user.role == UserRole.admin;

    final Widget detailAkunCard = _buildSectionCard(
      title: 'IDENTITAS AKUN',
      children: <Widget>[
        _ProfileDetailRow(
          icon: Icons.badge_outlined,
          label: isAdmin ? 'Username HRD' : 'NIP',
          value: user.nipOrUsername,
          monospace: true,
          onCopy: () => _salinNilai(
            context,
            isAdmin ? 'Username HRD' : 'NIP',
            user.nipOrUsername,
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16, color: _border),
        _ProfileDetailRow(
          icon: Icons.work_outline_rounded,
          label: 'Jabatan / Divisi',
          value: user.divisiAtauJabatan,
        ),
        const Divider(height: 1, indent: 16, endIndent: 16, color: _border),
        _ProfileDetailRow(
          icon: Icons.manage_accounts_outlined,
          label: 'Tipe Akun',
          value: isAdmin ? 'Administrator HRD' : 'Karyawan',
        ),
        const Divider(height: 1, indent: 16, endIndent: 16, color: _border),
        _ProfileDetailRow(
          icon: Icons.tag_rounded,
          label: isAdmin ? 'ID Akun' : 'ID Karyawan',
          value: user.id,
          monospace: true,
          onCopy: () => _salinNilai(
            context,
            isAdmin ? 'ID Akun' : 'ID Karyawan',
            user.id,
          ),
        ),
      ],
    );

    final Widget kebijakanCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSectionCard(
          title: 'INFORMASI SISTEM & KEBIJAKAN',
          children: const <Widget>[
            _ProfileDetailRow(
              icon: Icons.apartment_rounded,
              label: 'Perusahaan',
              value: kNamaPerusahaan,
            ),
            Divider(height: 1, indent: 16, endIndent: 16, color: _border),
            _ProfileDetailRow(
              icon: Icons.radar_rounded,
              label: 'Batas Geofence',
              value: 'Maks. 50 meter dari titik kantor',
            ),
            Divider(height: 1, indent: 16, endIndent: 16, color: _border),
            _ProfileDetailRow(
              icon: Icons.qr_code_2_rounded,
              label: 'Metode Presensi',
              value: 'Geofencing GPS & Dynamic Rolling QR',
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _navySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _navyBorder),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, color: _navy, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Data profil dikelola oleh HRD. Hubungi administrator jika '
                  'nama, jabatan, divisi, atau kata sandi akun perlu diperbarui.',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 12,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      color: _canvas,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints outer) {
          final bool isWide = outer.maxWidth >= 860;
          return SingleChildScrollView(
            padding: EdgeInsets.all(isWide ? 24 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeroCard(initials: initials, isAdmin: isAdmin),
                    const SizedBox(height: 18),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: detailAkunCard),
                          const SizedBox(width: 18),
                          Expanded(flex: 5, child: kebijakanCard),
                        ],
                      )
                    else ...<Widget>[
                      detailAkunCard,
                      const SizedBox(height: 16),
                      kebijakanCard,
                    ],
                    const SizedBox(height: 18),
                    Align(
                      alignment:
                          isWide ? Alignment.centerRight : Alignment.center,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _red,
                          backgroundColor: _redSoft,
                          side: const BorderSide(color: _redBorder),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _confirmLogout(context, onLogout),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text(
                          'Keluar dari Akun',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroCard({
    required String initials,
    required bool isAdmin,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[_navy, _navyLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _navy.withAlpha(40),
            blurRadius: 16,
            offset: const Offset(0, 6),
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
                color: Colors.white.withAlpha(115),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: _navySoft,
              child: Text(
                initials,
                style: const TextStyle(
                  color: _navy,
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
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
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(34),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isAdmin ? 'HRD / ADMIN' : 'KARYAWAN',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.2,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withAlpha(65),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isAdmin
                            ? user.nipOrUsername
                            : 'NIP ${user.nipOrUsername}',
                        style: const TextStyle(
                          color: Color(0xFFDCFCE7),
                          fontSize: 10.4,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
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
                color: Colors.white.withAlpha(70),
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
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Text(
              title,
              style: const TextStyle(
                color: _slateMuted,
                fontSize: 10.8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const Divider(height: 1, color: _border),
          ...children,
        ],
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool monospace;
  final VoidCallback? onCopy;

  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.monospace = false,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFF64748B)),
          ),
          const SizedBox(width: 11),
          SizedBox(
            width: 108,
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
              style: TextStyle(
                color: const Color(0xFF0F172A),
                fontSize: 12.4,
                fontWeight: FontWeight.w700,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Salin $label',
              visualDensity: VisualDensity.compact,
              onPressed: onCopy,
              icon: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: Color(0xFF1E3A8A),
              ),
            ),
        ],
      ),
    );
  }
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
    if (!mounted) return;
    setState(() => _tabIndex = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF0F172A),
        duration: Duration(seconds: 2),
        content: Text('Kembali ke Dashboard Karyawan.'),
      ),
    );
  }

  Future<void> _logout() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await widget.controller.logout();
    if (error != null && messenger.mounted) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFDC2626),
          content: Text('Logout gagal: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final UserSession? user = widget.controller.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final int safeIndex = _tabIndex.clamp(0, _tabTitles.length - 1);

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
      title: _tabTitles[safeIndex],
      subtitle: 'NIP ${user.nipOrUsername} · ${user.divisiAtauJabatan}',
      selectedIndex: safeIndex,
      destinations: const <_PortalDestination>[
        _PortalDestination(
          label: 'Dashboard',
          icon: Icons.space_dashboard_outlined,
          activeIcon: Icons.space_dashboard_rounded,
        ),
        _PortalDestination(
          label: 'Hari Ini',
          icon: Icons.today_outlined,
          activeIcon: Icons.today_rounded,
        ),
        _PortalDestination(
          label: 'Presensi',
          icon: Icons.my_location_rounded,
          activeIcon: Icons.my_location_rounded,
        ),
        _PortalDestination(
          label: 'Laporan',
          icon: Icons.fact_check_outlined,
          activeIcon: Icons.fact_check_rounded,
        ),
        _PortalDestination(
          label: 'Profil',
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
        ),
      ],
      pages: views,
      onDestinationSelected: (int index) => setState(() => _tabIndex = index),
      onLogout: _logout,
    );
  }
}