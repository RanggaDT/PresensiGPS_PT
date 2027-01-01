part of '../main.dart';

// ============================================================================
// 4. ROOT MATERIAL APP & TEMA KORPORAT MINIMALIS
// ============================================================================

class PresensiGpsRootApp extends StatefulWidget {
  const PresensiGpsRootApp({super.key});

  @override
  State<PresensiGpsRootApp> createState() => _PresensiGpsRootAppState();
}

class _PresensiGpsRootAppState extends State<PresensiGpsRootApp>
    with WidgetsBindingObserver {
  final PresensiController _controller = PresensiController();
  Timer? _rollingQrTimer;
  Timer? _liveGpsRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_controller.restoreSession());
    _rollingQrTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _controller.currentUser != null) {
        setState(() {});
      }
    });
    _liveGpsRefreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(_controller.refreshLiveLocations());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _controller.setAppForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rollingQrTimer?.cancel();
    _liveGpsRefreshTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? child) {
        final ColorScheme scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.light,
        );

        return MaterialApp(
          title: 'PresensiGPS — $kNamaPerusahaan',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: scheme,
            scaffoldBackgroundColor: const Color(0xFFF1F5F9),
            dividerTheme: const DividerThemeData(
              color: Color(0xFFE2E8F0),
              thickness: 1,
              space: 1,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Color(0xFF0F172A),
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              centerTitle: false,
              iconTheme: IconThemeData(color: Color(0xFF334155)),
            ),
            cardTheme: CardThemeData(
              elevation: 0,
              color: Colors.white,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
                elevation: 0,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1E3A8A),
                minimumSize: const Size(0, 44),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            snackBarTheme: SnackBarThemeData(
              backgroundColor: const Color(0xFF0F172A),
              behavior: SnackBarBehavior.floating,
              contentTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF1E3A8A),
                  width: 1.6,
                ),
              ),
            ),
          ),
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    final UserSession? u = _controller.currentUser;
    if (u == null) {
      return LoginView(controller: _controller);
    }
    if (u.role == UserRole.admin) {
      return AdminPortalView(controller: _controller);
    }
    return KaryawanPortalView(controller: _controller);
  }
}

// ============================================================================
// 5. REUSABLE UI COMPONENTS (RINGKAS & INFORMATIF)
// ============================================================================

class SoftBadge extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;

  const SoftBadge({
    super.key,
    required this.text,
    required this.fg,
    required this.bg,
    this.icon,
  });

  factory SoftBadge.green(String text, {IconData? icon}) => SoftBadge(
        text: text,
        fg: const Color(0xFF15803D),
        bg: const Color(0xFFDCFCE7),
        icon: icon,
      );

  factory SoftBadge.red(String text, {IconData? icon}) => SoftBadge(
        text: text,
        fg: const Color(0xFFB91C1C),
        bg: const Color(0xFFFEE2E2),
        icon: icon,
      );

  factory SoftBadge.amber(String text, {IconData? icon}) => SoftBadge(
        text: text,
        fg: const Color(0xFFB45309),
        bg: const Color(0xFFFEF3C7),
        icon: icon,
      );

  factory SoftBadge.blue(String text, {IconData? icon}) => SoftBadge(
        text: text,
        fg: const Color(0xFF1E3A8A),
        bg: const Color(0xFFDBEAFE),
        icon: icon,
      );

  factory SoftBadge.purple(String text, {IconData? icon}) => SoftBadge(
        text: text,
        fg: const Color(0xFF6D28D9),
        bg: const Color(0xFFEDE9FE),
        icon: icon,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withAlpha(40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 114,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valueColor ?? const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}