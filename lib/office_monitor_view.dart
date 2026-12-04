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
  static const double _mapHeight = 450;
  static const List<String> _avatars = <String>[
    '🐼',
    '🐱',
    '🐰',
    '🦊',
    '🐻',
    '🐸',
    '🐧',
    '🐨',
  ];

  final TextEditingController _searchController = TextEditingController();
  final TransformationController _transformationController =
      TransformationController();
  String _search = '';
  String _filter = 'Semua';
  String? _selectedId;
  bool _loading = false;
  bool _userChangedZoom = false;
  double _zoom = 0.5;
  double _fitZoom = 0.5;
  String? _errorMessage;

  String _avatarFor(String id) {
    final int seed =
        id.codeUnits.fold(0, (int total, int unit) => total + unit);
    return _avatars[seed % _avatars.length];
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
    double extent = math.max(widget.radiusMeters * 1.4, 30).toDouble();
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
        math.min(_mapWidth, _mapHeight) * 0.42 / _mapExtentMeters;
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
    final double next = scale.clamp(0.45, 1.75).toDouble();
    setState(() {
      _userChangedZoom = true;
      _zoom = next;
    });
    _transformationController.value = Matrix4.diagonal3Values(next, next, 1);
  }

  void _resetZoom() {
    setState(() {
      _userChangedZoom = false;
      _zoom = _fitZoom;
    });
    _transformationController.value =
        Matrix4.diagonal3Values(_fitZoom, _fitZoom, 1);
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

    return Container(
      color: const Color(0xFF0B1220),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 14),
          _buildDailySummary(inRadius, outsideRadius, notCheckedIn),
          const SizedBox(height: 14),
          _buildFilters(),
          const SizedBox(height: 10),
          _buildMap(visible),
          if (widget.liveLocationError != null) ...<Widget>[
            const SizedBox(height: 8),
            _errorBanner(widget.liveLocationError!),
          ],
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            _errorBanner(_errorMessage!),
          ],
          const SizedBox(height: 14),
          _buildGpsLog(visible),
          const SizedBox(height: 14),
          _buildDirectory(visible),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF101A32), Color(0xFF1E2B48)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF5546E8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.location_searching_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Pantau GPS Presensi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Lokasi terakhir saat check-in hari ini',
                  style: TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF172235),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF475569)),
            ),
            child: const Text(
              'GPS CHECK-IN',
              style: TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySummary(int inRadius, int outsideRadius, int notCheckedIn) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth < 430 ? 2 : 4;
        final double width =
            (constraints.maxWidth - (columns - 1) * 8) / columns;
        final List<(String, String, Color, IconData)> values =
            <(String, String, Color, IconData)>[
          (
            'GPS masuk',
            '${widget.snapshots.length}',
            const Color(0xFF60A5FA),
            Icons.my_location_rounded,
          ),
          (
            'Dalam radius',
            '$inRadius',
            const Color(0xFF34D399),
            Icons.check_circle_outline_rounded,
          ),
          (
            'Di luar radius',
            '$outsideRadius',
            const Color(0xFFFBBF24),
            Icons.warning_amber_rounded,
          ),
          (
            'Belum absen',
            '$notCheckedIn',
            const Color(0xFFC4B5FD),
            Icons.person_off_outlined,
          ),
        ];

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values.map(((String, String, Color, IconData) item) {
            return SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: item.$3.withAlpha(20),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: item.$3.withAlpha(75)),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(item.$4, color: item.$3, size: 18),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.$2,
                            style: TextStyle(
                              color: item.$3,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            item.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildFilters() {
    return Row(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <String>[
                'Semua',
                'Dalam radius',
                'Di luar radius',
              ].map((String filter) {
                final bool selected = filter == _filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = filter),
                    selectedColor: const Color(0xFF5144D9),
                    backgroundColor: const Color(0xFF172235),
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF786BFF)
                          : const Color(0xFF334155),
                    ),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFCBD5E1),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(width: 6),
        FilledButton.tonalIcon(
          onPressed: _loading ? null : _refresh,
          icon: _loading
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Perbarui'),
        ),
      ],
    );
  }

  Widget _buildMap(List<OfficeGpsSnapshot> visible) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double baseZoom =
            (constraints.maxWidth / _mapWidth).clamp(0.45, 1.0).toDouble();
        _fitZoom = baseZoom;
        if (!_userChangedZoom && (_zoom - baseZoom).abs() > 0.01) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _userChangedZoom) return;
            setState(() => _zoom = baseZoom);
            _transformationController.value =
                Matrix4.diagonal3Values(baseZoom, baseZoom, 1);
          });
        }

        final double viewportHeight =
            math.max(265, _mapHeight * baseZoom).toDouble();
        return Column(
          children: <Widget>[
            SizedBox(
              height: viewportHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  constrained: false,
                  alignment: Alignment.topLeft,
                  minScale: 0.45,
                  maxScale: 1.75,
                  boundaryMargin: const EdgeInsets.all(36),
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
                              snapshots: widget.snapshots,
                            ),
                          ),
                        ),
                        for (final OfficeGpsSnapshot snapshot in visible)
                          Positioned(
                            left: _mapPosition(snapshot).dx - 20,
                            top: _mapPosition(snapshot).dy - 20,
                            child: GestureDetector(
                              onTap: () => setState(
                                () => _selectedId = snapshot.id,
                              ),
                              child: _GpsMarker(
                                avatar: _avatarFor(snapshot.id),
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
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'GPS check-in sebagai arsip • LIVE hanya bila karyawan setuju',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Perkecil',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _setZoom(_zoom - 0.15),
                  icon: const Icon(Icons.remove_rounded),
                ),
                Text(
                  '${(_zoom * 100).round()}%',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: 'Perbesar',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _setZoom(_zoom + 0.15),
                  icon: const Icon(Icons.add_rounded),
                ),
                TextButton(
                  onPressed: _resetZoom,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (widget.snapshots.isEmpty)
              _messageCard('Belum ada catatan GPS presensi hari ini.')
            else if (_selectedSnapshot != null)
              _selectedLocationCard(_selectedSnapshot!)
            else
              _messageCard(
                'Geser peta untuk melihat area lain, lalu pilih ikon profil untuk detail.',
              ),
          ],
        );
      },
    );
  }

  Widget _messageCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF172235),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF93C5FD),
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 11,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF172235),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: inRadius ? const Color(0xFF059669) : const Color(0xFFD97706),
        ),
      ),
      child: Row(
        children: <Widget>[
          Text(_avatarFor(snapshot.id), style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  snapshot.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${snapshot.department} • ${snapshot.isLive ? "LIVE" : "Check-in"} ${_formatTime(snapshot.recordedAt)} • ${distance.toStringAsFixed(1)} m',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                  ),
                ),
                Text(
                  '${snapshot.latitude.toStringAsFixed(6)}, ${snapshot.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 10,
                  ),
                ),
                if (snapshot.isLive && snapshot.accuracyMeters != null)
                  Text(
                    'Akurasi ±${snapshot.accuracyMeters!.toStringAsFixed(1)} m',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          Icon(
            inRadius ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            color: inRadius ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
          ),
        ],
      ),
    );
  }

  Widget _buildGpsLog(List<OfficeGpsSnapshot> visible) {
    return _panel(
      title: 'GPS CHECK-IN & LIVE HARI INI',
      child: visible.isEmpty
          ? const Text(
              'Belum ada lokasi presensi yang cocok dengan filter.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            )
          : Column(
              children: visible.take(6).map((OfficeGpsSnapshot snapshot) {
                final bool inRadius =
                    _distanceMeters(snapshot) <= widget.radiusMeters;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: <Widget>[
                      Text(
                        '[${_formatTime(snapshot.recordedAt)}]',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _avatarFor(snapshot.id),
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${snapshot.name} • ${snapshot.isLive ? "LIVE sekarang" : "GPS check-in"}',
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        inRadius ? 'Dalam radius' : 'Di luar radius',
                        style: TextStyle(
                          color: inRadius
                              ? const Color(0xFF34D399)
                              : const Color(0xFFFBBF24),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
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
      title: 'DAFTAR PRESENSI HARI INI',
      child: Column(
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (String value) => setState(() => _search = value),
            decoration: InputDecoration(
              hintText: 'Cari nama atau divisi...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Tidak ada catatan GPS pada filter ini.',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
            )
          else
            ...visible.map((OfficeGpsSnapshot snapshot) {
              final double distance = _distanceMeters(snapshot);
              final bool inRadius = distance <= widget.radiusMeters;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: const Color(0xFF172235),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _selectedId = snapshot.id),
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: Row(
                        children: <Widget>[
                          Text(
                            _avatarFor(snapshot.id),
                            style: const TextStyle(fontSize: 27),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  snapshot.name,
                                  style: const TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${snapshot.department} • ${snapshot.isLive ? "LIVE" : "Check-in"} ${_formatTime(snapshot.recordedAt)} • ${distance.toStringAsFixed(1)} m dari kantor',
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            inRadius
                                ? Icons.check_circle_rounded
                                : Icons.warning_amber_rounded,
                            color: inRadius
                                ? const Color(0xFF34D399)
                                : const Color(0xFFFBBF24),
                            size: 19,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101A2D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF26344B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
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
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF7F1D1D),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Gagal memperbarui data GPS: $message',
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }

  String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _GpsMarker extends StatelessWidget {
  final String avatar;
  final bool selected;
  final bool inRadius;
  final bool isLive;

  const _GpsMarker({
    required this.avatar,
    required this.selected,
    required this.inRadius,
    required this.isLive,
  });

  @override
  Widget build(BuildContext context) {
    final Color color =
        inRadius ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: <Widget>[
        Container(
          width: selected ? 42 : 36,
          height: selected ? 42 : 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: selected ? 3 : 2),
            boxShadow: <BoxShadow>[
              BoxShadow(color: color.withAlpha(130), blurRadius: 12),
            ],
          ),
          child: Text(avatar, style: const TextStyle(fontSize: 20)),
        ),
        if (isLive)
          Positioned(
            top: -8,
            right: -17,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF059669),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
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
  final List<OfficeGpsSnapshot> snapshots;

  const _GpsMapPainter({
    required this.officeName,
    required this.radiusMeters,
    required this.extentMeters,
    required this.snapshots,
  });

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    Color color = const Color(0xFFCBD5E1),
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w600,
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
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Paint paint = Paint()..isAntiAlias = true;
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFF172235), Color(0xFF0D1524)],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = null;

    paint
      ..color = const Color(0x183B82F6)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final Offset center = Offset(size.width / 2, size.height / 2);
    final double mapRadius = math.min(size.width, size.height) * 0.42;
    final double fenceRadius =
        mapRadius * (radiusMeters / extentMeters).clamp(0.08, 1.0);
    paint
      ..color = const Color(0x173B82F6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, mapRadius, paint);
    paint
      ..color = const Color(0x553B82F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, mapRadius, paint);
    paint
      ..color = const Color(0x4434D399)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, fenceRadius, paint);
    paint
      ..color = const Color(0xFF34D399)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, fenceRadius, paint);

    paint
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 5;
    canvas.drawLine(
      Offset(center.dx - mapRadius, center.dy + 30),
      Offset(center.dx + mapRadius, center.dy - 58),
      paint,
    );
    paint
      ..color = const Color(0xFF93C5FD)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(center.dx - mapRadius, center.dy + 30),
      Offset(center.dx + mapRadius, center.dy - 58),
      paint,
    );

    paint
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 11, paint);
    paint.color = const Color(0xFF1D4ED8);
    canvas.drawCircle(center, 7, paint);

    _drawText(
      canvas,
      officeName,
      Offset(center.dx + 15, center.dy + 7),
      color: Colors.white,
      fontSize: 11,
      fontWeight: FontWeight.w800,
    );
    _drawText(
      canvas,
      'Radius ${radiusMeters.toStringAsFixed(0)} m',
      Offset(center.dx + 15, center.dy + 23),
      color: const Color(0xFF6EE7B7),
      fontSize: 9,
    );
    _drawText(
      canvas,
      'GPS presensi: ${snapshots.length}',
      const Offset(16, 16),
      color: const Color(0xFFCBD5E1),
      fontSize: 10,
    );
    _drawText(
      canvas,
      'N',
      Offset(size.width - 24, 16),
      color: const Color(0xFFE2E8F0),
      fontSize: 12,
      fontWeight: FontWeight.w800,
    );
    paint
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(size.width - 19, 34),
      Offset(size.width - 19, 54),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 19, 34),
      Offset(size.width - 24, 41),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 19, 34),
      Offset(size.width - 14, 41),
      paint,
    );

    paint
      ..color = const Color(0xFF34D399)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 3; i++) {
      final double angle = -math.pi / 2 + i * (math.pi * 2 / 3);
      final Offset dot = center +
          Offset(math.cos(angle), math.sin(angle)) * (fenceRadius + 10);
      canvas.drawCircle(dot, 2.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GpsMapPainter oldDelegate) =>
      oldDelegate.officeName != officeName ||
      oldDelegate.radiusMeters != radiusMeters ||
      oldDelegate.extentMeters != extentMeters ||
      oldDelegate.snapshots != snapshots;
}
