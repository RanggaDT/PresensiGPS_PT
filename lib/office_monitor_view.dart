import 'dart:math' as math;

import 'package:flutter/material.dart';

class OfficeGpsSnapshot {
  final String id;
  final String name;
  final String department;
  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final DateTime? checkedOutAt;
  final bool isLive;
  final double? accuracyMeters;

  const OfficeGpsSnapshot({
    required this.id,
    required this.name,
    required this.department,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.checkedOutAt,
    this.isLive = false,
    this.accuracyMeters,
  });
}

class OfficeMonitorTab extends StatefulWidget {
  final List<OfficeGpsSnapshot> snapshots;
  final int registeredStaffCount;
  final String officeName;
  final double officeLatitude;
  final double officeLongitude;
  final double radiusMeters;
  final Future<void> Function() onRefresh;
  final String? liveLocationError;

  const OfficeMonitorTab({
    super.key,
    required this.snapshots,
    required this.registeredStaffCount,
    required this.officeName,
    required this.officeLatitude,
    required this.officeLongitude,
    required this.radiusMeters,
    required this.onRefresh,
    this.liveLocationError,
  });

  @override
  State<OfficeMonitorTab> createState() => _OfficeMonitorTabState();
}

class _OfficeMonitorTabState extends State<OfficeMonitorTab> {
  static const double _mapWidth = 760;
  static const double _mapHeight = 460;
  static const double _mapRadiusFactor = 0.40;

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
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFEF2F2);
  static const Color _redBorder = Color(0xFFFECACA);

  final TextEditingController _searchController = TextEditingController();
  final TransformationController _transformationController =
      TransformationController();

  String _search = '';
  String _filter = 'Semua';
  String? _selectedId;
  bool _loading = false;
  bool _userChangedZoom = false;
  double _zoom = 0.8;
  double _fitZoom = 0.8;
  double _viewportWidth = 0;
  double _viewportHeight = 0;
  String? _errorMessage;

  String _initialsFor(String name) {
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

  double _distanceMeters(OfficeGpsSnapshot snapshot) {
    const double earthRadius = 6371000;
    final double lat1 = widget.officeLatitude * math.pi / 180;
    final double lat2 = snapshot.latitude * math.pi / 180;
    final double dLat =
        (snapshot.latitude - widget.officeLatitude) * math.pi / 180;
    final double dLon =
        (snapshot.longitude - widget.officeLongitude) * math.pi / 180;
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double get _mapExtentMeters {
    double extent = math.max(widget.radiusMeters * 1.45, 30).toDouble();
    for (final OfficeGpsSnapshot snapshot in widget.snapshots) {
      extent = math.max(extent, _distanceMeters(snapshot) * 1.15).toDouble();
    }
    return extent;
  }

  Offset _mapPosition(OfficeGpsSnapshot snapshot) {
    final double latitudeRadians = widget.officeLatitude * math.pi / 180;
    final double eastMeters = (snapshot.longitude - widget.officeLongitude) *
        111320 *
        math.cos(latitudeRadians);
    final double northMeters =
        (snapshot.latitude - widget.officeLatitude) * 110540;
    final double scale =
        math.min(_mapWidth, _mapHeight) * _mapRadiusFactor / _mapExtentMeters;
    return Offset(
      (_mapWidth / 2 + eastMeters * scale).clamp(28, _mapWidth - 28).toDouble(),
      (_mapHeight / 2 - northMeters * scale)
          .clamp(28, _mapHeight - 28)
          .toDouble(),
    );
  }

  List<OfficeGpsSnapshot> get _visibleSnapshots {
    final String query = _search.trim().toLowerCase();
    return widget.snapshots.where((OfficeGpsSnapshot snapshot) {
      final bool inRadius = _distanceMeters(snapshot) <= widget.radiusMeters;
      final bool matchesFilter = _filter == 'Semua' ||
          (_filter == 'Dalam radius' && inRadius) ||
          (_filter == 'Di luar radius' && !inRadius);
      final bool matchesSearch = query.isEmpty ||
          snapshot.name.toLowerCase().contains(query) ||
          snapshot.department.toLowerCase().contains(query);
      return matchesFilter && matchesSearch;
    }).toList()
      ..sort(
        (OfficeGpsSnapshot a, OfficeGpsSnapshot b) =>
            b.recordedAt.compareTo(a.recordedAt),
      );
  }

  OfficeGpsSnapshot? get _selectedSnapshot {
    for (final OfficeGpsSnapshot snapshot in widget.snapshots) {
      if (snapshot.id == _selectedId) return snapshot;
    }
    return null;
  }

  void _applyCenteredMatrix(double scale) {
    final double tx = math.max(0.0, (_viewportWidth - _mapWidth * scale) / 2);
    final double ty = math.max(0.0, (_viewportHeight - _mapHeight * scale) / 2);
    _transformationController.value = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(tx, ty, 0);
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      await widget.onRefresh();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setZoom(double scale) {
    final double next = scale.clamp(0.42, 1.85).toDouble();
    setState(() {
      _userChangedZoom = true;
      _zoom = next;
    });
    _applyCenteredMatrix(next);
  }

  void _resetZoom() {
    setState(() {
      _userChangedZoom = false;
      _zoom = _fitZoom;
    });
    _applyCenteredMatrix(_fitZoom);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<OfficeGpsSnapshot> visible = _visibleSnapshots;
    final int inRadius = widget.snapshots
        .where(
          (OfficeGpsSnapshot s) => _distanceMeters(s) <= widget.radiusMeters,
        )
        .length;
    final int outsideRadius = widget.snapshots.length - inRadius;
    final int notCheckedIn =
        math.max(0, widget.registeredStaffCount - widget.snapshots.length);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final bool isWide = outer.maxWidth >= 960;
        final Widget mapCard = _buildMapCard(visible);
        final Widget sideColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildGpsLog(visible),
            const SizedBox(height: 16),
            _buildDirectory(visible),
          ],
        );

        return Container(
          color: const Color(0xFFF1F5F9),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isWide ? 24 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildDailySummary(inRadius, outsideRadius, notCheckedIn),
                    const SizedBox(height: 16),
                    _buildFilters(),
                    if (widget.liveLocationError != null) ...<Widget>[
                      const SizedBox(height: 10),
                      _errorBanner(widget.liveLocationError!),
                    ],
                    if (_errorMessage != null) ...<Widget>[
                      const SizedBox(height: 10),
                      _errorBanner(_errorMessage!),
                    ],
                    const SizedBox(height: 14),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 7, child: mapCard),
                          const SizedBox(width: 20),
                          Expanded(flex: 5, child: sideColumn),
                        ],
                      )
                    else ...<Widget>[
                      mapCard,
                      const SizedBox(height: 16),
                      sideColumn,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final bool hasLive =
        widget.snapshots.any((OfficeGpsSnapshot s) => s.isLive);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Wrap(
        spacing: 12,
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
                  Icons.radar_rounded,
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
                      'Pantau GPS Presensi',
                      style: TextStyle(
                        color: _slateDark,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.officeName} • Radius geofence '
                      '${widget.radiusMeters.toStringAsFixed(0)} m',
                      style: const TextStyle(
                        color: _slateMuted,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: hasLive ? _greenSoft : _navySoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: hasLive ? _greenBorder : _navyBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: hasLive ? const Color(0xFF16A34A) : _navy,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  hasLive ? 'LIVE GPS Aktif' : 'Mode Check-in GPS',
                  style: TextStyle(
                    color: hasLive ? _green : _navy,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySummary(int inRadius, int outsideRadius, int notCheckedIn) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final List<Widget> items = <Widget>[
          _summaryTile(
            label: 'GPS Masuk',
            value: '${widget.snapshots.length}',
            icon: Icons.my_location_rounded,
            color: _navy,
            bgColor: _navySoft,
          ),
          _summaryTile(
            label: 'Dalam Radius',
            value: '$inRadius',
            icon: Icons.check_circle_outline_rounded,
            color: _green,
            bgColor: _greenSoft,
          ),
          _summaryTile(
            label: 'Di Luar Radius',
            value: '$outsideRadius',
            icon: Icons.warning_amber_rounded,
            color: _amber,
            bgColor: _amberSoft,
          ),
          _summaryTile(
            label: 'Belum Presensi',
            value: '$notCheckedIn',
            icon: Icons.person_off_outlined,
            color: _red,
            bgColor: _redSoft,
          ),
        ];

        if (constraints.maxWidth >= 680) {
          return Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                Expanded(child: items[i]),
                if (i < items.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }

        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: items[0]),
                const SizedBox(width: 10),
                Expanded(child: items[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: items[2]),
                const SizedBox(width: 10),
                Expanded(child: items[3]),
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
    required Color bgColor,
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
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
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
                    color: _slateMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    color: _slateDark,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: <String>[
            'Semua',
            'Dalam radius',
            'Di luar radius',
          ].map((String filter) {
            final bool selected = filter == _filter;
            return ChoiceChip(
              label: Text(filter),
              selected: selected,
              showCheckmark: false,
              onSelected: (_) => setState(() => _filter = filter),
              selectedColor: _navy,
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              side: BorderSide(color: selected ? _navy : _border),
              labelStyle: TextStyle(
                color: selected ? Colors.white : _slateBody,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            );
          }).toList(),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _navy,
            backgroundColor: _navySoft,
            side: const BorderSide(color: _navyBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _loading ? null : _refresh,
          icon: _loading
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 17),
          label: const Text(
            'Perbarui',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildMapCard(List<OfficeGpsSnapshot> visible) {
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
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              const Text(
                'Radar Geofence Kantor',
                style: TextStyle(
                  color: _slateDark,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: <Widget>[
                  _legendDot(const Color(0xFF16A34A), 'Dalam radius'),
                  _legendDot(const Color(0xFFD97706), 'Di luar radius'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double vw = constraints.maxWidth;
              final double vh =
                  math.max(300.0, math.min(460.0, vw * (_mapHeight / _mapWidth)));
              final double scaleX = vw / _mapWidth;
              final double scaleY = vh / _mapHeight;
              final double baseZoom =
                  math.min(scaleX, scaleY).clamp(0.42, 1.35).toDouble();

              final bool sizeChanged = (vw - _viewportWidth).abs() > 1 ||
                  (vh - _viewportHeight).abs() > 1;
              _viewportWidth = vw;
              _viewportHeight = vh;
              _fitZoom = baseZoom;

              if (!_userChangedZoom &&
                  (sizeChanged || (_zoom - baseZoom).abs() > 0.01)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || _userChangedZoom) return;
                  setState(() => _zoom = baseZoom);
                  _applyCenteredMatrix(baseZoom);
                });
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    height: vh,
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InteractiveViewer(
                      transformationController: _transformationController,
                      constrained: false,
                      alignment: Alignment.topLeft,
                      minScale: 0.42,
                      maxScale: 1.85,
                      boundaryMargin: const EdgeInsets.all(64),
                      child: SizedBox(
                        width: _mapWidth,
                        height: _mapHeight,
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _GpsMapPainter(
                                  officeName: widget.officeName,
                                  radiusMeters: widget.radiusMeters,
                                  extentMeters: _mapExtentMeters,
                                  snapshotsCount: widget.snapshots.length,
                                  radiusFactor: _mapRadiusFactor,
                                ),
                              ),
                            ),
                            for (final OfficeGpsSnapshot snapshot in visible)
                              Positioned(
                                left: _mapPosition(snapshot).dx - 21,
                                top: _mapPosition(snapshot).dy - 21,
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _selectedId = snapshot.id,
                                  ),
                                  child: _GpsMarker(
                                    initials: _initialsFor(snapshot.name),
                                    selected: snapshot.id == _selectedId,
                                    inRadius: _distanceMeters(snapshot) <=
                                        widget.radiusMeters,
                                    isLive: snapshot.isLive,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const Text(
                        'Geser atau perbesar peta untuk memeriksa detail titik.',
                        style: TextStyle(color: _slateMuted, fontSize: 11.2),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Perkecil',
                            visualDensity: VisualDensity.compact,
                            color: _slateBody,
                            onPressed: () => _setZoom(_zoom - 0.15),
                            icon: const Icon(Icons.remove_rounded, size: 18),
                          ),
                          Text(
                            '${(_zoom * 100).round()}%',
                            style: const TextStyle(
                              color: _slateBody,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Perbesar',
                            visualDensity: VisualDensity.compact,
                            color: _slateBody,
                            onPressed: () => _setZoom(_zoom + 0.15),
                            icon: const Icon(Icons.add_rounded, size: 18),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: _navy,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: _resetZoom,
                            child: const Text(
                              'Reset',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          if (widget.snapshots.isEmpty)
            _messageCard('Belum ada catatan GPS presensi hari ini.')
          else if (_selectedSnapshot != null)
            _selectedLocationCard(_selectedSnapshot!)
          else
            _messageCard(
              'Klik salah satu penanda inisial di peta atau daftar karyawan untuk melihat koordinat detail.',
            ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: _slateBody,
            fontSize: 11.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _messageCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _navySoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _navyBorder),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.info_outline_rounded, color: _navy, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _navy,
                fontSize: 11.8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectedLocationCard(OfficeGpsSnapshot snapshot) {
    final double distance = _distanceMeters(snapshot);
    final bool inRadius = distance <= widget.radiusMeters;
    final Color statusColor = inRadius ? _green : _amber;
    final Color bgColor = inRadius ? _greenSoft : _amberSoft;
    final Color borderColor = inRadius ? _greenBorder : _amberBorder;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 20,
            backgroundColor: statusColor,
            child: Text(
              _initialsFor(snapshot.name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        snapshot.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _slateDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (snapshot.isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _green,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${snapshot.department} • ${snapshot.isLive ? "LIVE" : "Check-in"} '
                  '${_formatTime(snapshot.recordedAt)} • '
                  '${distance.toStringAsFixed(1)} m dari kantor',
                  style: const TextStyle(
                    color: _slateBody,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${snapshot.latitude.toStringAsFixed(6)}, '
                  '${snapshot.longitude.toStringAsFixed(6)}'
                  '${snapshot.isLive && snapshot.accuracyMeters != null ? " • Akurasi ±${snapshot.accuracyMeters!.toStringAsFixed(1)} m" : ""}',
                  style: const TextStyle(
                    color: _slateMuted,
                    fontSize: 10.8,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          Icon(
            inRadius ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            color: statusColor,
          ),
        ],
      ),
    );
  }

  Widget _buildGpsLog(List<OfficeGpsSnapshot> visible) {
    return _panel(
      title: 'Log GPS Terbaru Hari Ini',
      child: visible.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada lokasi presensi yang cocok dengan filter.',
                style: TextStyle(color: _slateMuted, fontSize: 12.2),
              ),
            )
          : Column(
              children: visible.take(6).map((OfficeGpsSnapshot snapshot) {
                final bool inRadius =
                    _distanceMeters(snapshot) <= widget.radiusMeters;
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFF1F5F9)),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Text(
                        _formatTime(snapshot.recordedAt),
                        style: const TextStyle(
                          color: _slateMuted,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: inRadius
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFD97706),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${snapshot.name} • '
                          '${snapshot.isLive ? "LIVE" : "Check-in"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _slateDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: inRadius ? _greenSoft : _amberSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          inRadius ? 'Dalam' : 'Luar',
                          style: TextStyle(
                            color: inRadius ? _green : _amber,
                            fontSize: 10.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildDirectory(List<OfficeGpsSnapshot> visible) {
    return _panel(
      title: 'Daftar Karyawan Terpantau (${visible.length})',
      child: Column(
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (String value) => setState(() => _search = value),
            style: const TextStyle(fontSize: 12.8),
            decoration: InputDecoration(
              hintText: 'Cari nama atau divisi...',
              hintStyle: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 12.5,
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              filled: true,
              fillColor: _surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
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
                borderSide: const BorderSide(color: _navy, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Tidak ada catatan GPS pada filter ini.',
                style: TextStyle(color: _slateMuted, fontSize: 12.2),
              ),
            )
          else
            ...visible.map((OfficeGpsSnapshot snapshot) {
              final double distance = _distanceMeters(snapshot);
              final bool inRadius = distance <= widget.radiusMeters;
              final bool selected = snapshot.id == _selectedId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: selected ? _navySoft : _surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedId = snapshot.id),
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
                            backgroundColor: inRadius ? _greenSoft : _amberSoft,
                            child: Text(
                              _initialsFor(snapshot.name),
                              style: TextStyle(
                                color: inRadius ? _green : _amber,
                                fontSize: 11,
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
                                  snapshot.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _slateDark,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  '${snapshot.department} • '
                                  '${distance.toStringAsFixed(1)} m • '
                                  '${_formatTime(snapshot.recordedAt)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _slateMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            inRadius
                                ? Icons.check_circle_rounded
                                : Icons.warning_amber_rounded,
                            color: inRadius ? _green : _amber,
                            size: 18,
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

  Widget _panel({required String title, required Widget child}) {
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
          Text(
            title,
            style: const TextStyle(
              color: _slateDark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _redSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _redBorder),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded, color: _red, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Gagal memperbarui data GPS: $message',
              style: const TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _GpsMarker extends StatelessWidget {
  final String initials;
  final bool selected;
  final bool inRadius;
  final bool isLive;

  const _GpsMarker({
    required this.initials,
    required this.selected,
    required this.inRadius,
    required this.isLive,
  });

  @override
  Widget build(BuildContext context) {
    final Color color =
        inRadius ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: selected ? 44 : 38,
          height: selected ? 44 : 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: selected ? 3 : 2.2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withAlpha(selected ? 110 : 75),
                blurRadius: selected ? 14 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (isLive)
          Positioned(
            top: -8,
            right: -16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF15803D),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GpsMapPainter extends CustomPainter {
  final String officeName;
  final double radiusMeters;
  final double extentMeters;
  final int snapshotsCount;
  final double radiusFactor;

  const _GpsMapPainter({
    required this.officeName,
    required this.radiusMeters,
    required this.extentMeters,
    required this.snapshotsCount,
    required this.radiusFactor,
  });

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    Color color = const Color(0xFF0F172A),
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w700,
    int? maxWidth,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth?.toDouble() ?? double.infinity);
    painter.paint(canvas, offset);
  }

  void _drawPill(
    Canvas canvas,
    Offset topLeft,
    String title, {
    String? subtitle,
    Color titleColor = const Color(0xFF0F172A),
    Color subtitleColor = const Color(0xFF15803D),
    double maxWidth = 180,
  }) {
    final TextPainter titlePainter = TextPainter(
      text: TextSpan(
        text: title,
        style: TextStyle(
          color: titleColor,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    TextPainter? subPainter;
    if (subtitle != null) {
      subPainter = TextPainter(
        text: TextSpan(
          text: subtitle,
          style: TextStyle(
            color: subtitleColor,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: maxWidth);
    }

    final double contentW = math.max(
      titlePainter.width,
      subPainter?.width ?? 0,
    );
    final double contentH =
        titlePainter.height + (subPainter == null ? 0 : subPainter.height + 1);

    final RRect pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(topLeft.dx, topLeft.dy, contentW + 16, contentH + 10),
      const Radius.circular(8),
    );
    final Paint bg = Paint()..color = const Color(0xF2FFFFFF);
    final Paint border = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(pill, bg);
    canvas.drawRRect(pill, border);

    titlePainter.paint(canvas, Offset(topLeft.dx + 8, topLeft.dy + 5));
    subPainter?.paint(
      canvas,
      Offset(topLeft.dx + 8, topLeft.dy + 6 + titlePainter.height),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Paint paint = Paint()..isAntiAlias = true;

    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFFF8FAFC), Color(0xFFEFF4FA)],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = null;

    // Grid latar halus
    paint
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 38) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final Offset center = Offset(size.width / 2, size.height / 2);
    final double mapRadius = math.min(size.width, size.height) * radiusFactor;
    final double fenceRadius =
        mapRadius * (radiusMeters / extentMeters).clamp(0.14, 0.92);

    // Zona jangkauan luar
    paint
      ..color = const Color(0x0D1E3A8A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, mapRadius, paint);
    paint
      ..color = const Color(0x3D1E3A8A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, mapRadius, paint);

    // Cincin bantu jarak menengah
    final double midRadius = (fenceRadius + mapRadius) / 2;
    if ((mapRadius - fenceRadius) > 28) {
      paint
        ..color = const Color(0x2864748B)
        ..strokeWidth = 1;
      canvas.drawCircle(center, midRadius, paint);
    }

    // Garis sumbu mata angin halus di dalam radar
    paint
      ..color = const Color(0x2B64748B)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(center.dx - mapRadius, center.dy),
      Offset(center.dx + mapRadius, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - mapRadius),
      Offset(center.dx, center.dy + mapRadius),
      paint,
    );

    // Zona Geofence aktif
    paint
      ..color = const Color(0x2616A34A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, fenceRadius, paint);
    paint
      ..color = const Color(0xFF16A34A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, fenceRadius, paint);

    // Pin titik kantor
    paint
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 11, paint);
    paint
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 11, paint);
    paint
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 6.5, paint);
    paint.color = Colors.white;
    canvas.drawCircle(center, 2.2, paint);

    // Label nama kantor & radius
    _drawPill(
      canvas,
      Offset(center.dx + 16, center.dy - 14),
      officeName,
      subtitle: 'Radius ${radiusMeters.toStringAsFixed(0)} m',
      maxWidth: 195,
    );

    // Badge jumlah GPS di pojok kiri atas
    _drawPill(
      canvas,
      const Offset(16, 16),
      'Titik GPS: $snapshotsCount',
      titleColor: const Color(0xFF1E3A8A),
      maxWidth: 140,
    );

    // Indikator utara (N)
    final Offset compassCenter = Offset(size.width - 34, 34);
    paint
      ..color = const Color(0xF2FFFFFF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(compassCenter, 18, paint);
    paint
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(compassCenter, 18, paint);
    _drawText(
      canvas,
      'N',
      Offset(compassCenter.dx - 4.2, compassCenter.dy - 14.5),
      color: const Color(0xFF1E3A8A),
      fontSize: 10.5,
      fontWeight: FontWeight.w900,
    );
    final Path arrow = Path()
      ..moveTo(compassCenter.dx, compassCenter.dy - 1)
      ..lineTo(compassCenter.dx - 4.5, compassCenter.dy + 9)
      ..lineTo(compassCenter.dx, compassCenter.dy + 6.5)
      ..lineTo(compassCenter.dx + 4.5, compassCenter.dy + 9)
      ..close();
    paint
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill;
    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(covariant _GpsMapPainter oldDelegate) =>
      oldDelegate.officeName != officeName ||
      oldDelegate.radiusMeters != radiusMeters ||
      oldDelegate.extentMeters != extentMeters ||
      oldDelegate.snapshotsCount != snapshotsCount ||
      oldDelegate.radiusFactor != radiusFactor;
}