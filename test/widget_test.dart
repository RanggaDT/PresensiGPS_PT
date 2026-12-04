// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:presensigps/main.dart'
    show KaryawanAbsensiHarianTab, PresensiController;
import 'package:presensigps/office_monitor_view.dart';
import 'package:presensigps/office_scene.dart';

void main() {
  testWidgets('daily attendance page shows an empty day state', (
    WidgetTester tester,
  ) async {
    final PresensiController controller = PresensiController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KaryawanAbsensiHarianTab(
            controller: controller,
            onSelectJadwal: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Jejak hari ini'), findsOneWidget);
    expect(
      find.textContaining('Belum ada catatan. Waktu masuk dan pulang'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('office illustration renders and animates', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 320, height: 210, child: OfficeScene()),
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('office-scene-painter')),
        findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS monitor renders real attendance snapshots', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int refreshCount = 0;
    await tester.pumpWidget(_gpsMonitor(
      snapshots: <OfficeGpsSnapshot>[
        OfficeGpsSnapshot(
          id: '1',
          name: 'Rina Wijaya',
          department: 'Product Design',
          latitude: -6.22972,
          longitude: 106.82954,
          recordedAt: DateTime(2026, 12, 2, 8),
        ),
      ],
      onRefresh: () async {
        refreshCount++;
      },
    ));

    expect(find.text('Pantau GPS Presensi'), findsOneWidget);
    expect(find.text('GPS CHECK-IN'), findsOneWidget);
    expect(find.text('🐱'), findsWidgets);
    expect(find.text('Acak Aktivitas'), findsNothing);
    await tester.tap(find.text('Perbarui'));
    await tester.pump();
    expect(refreshCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS monitor updates when daily attendance loads', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_gpsMonitor(
      snapshots: const <OfficeGpsSnapshot>[],
      onRefresh: () async {},
    ));
    await tester.pump();

    expect(
        find.text('Belum ada catatan GPS presensi hari ini.'), findsOneWidget);

    await tester.pumpWidget(_gpsMonitor(
      snapshots: <OfficeGpsSnapshot>[
        OfficeGpsSnapshot(
          id: '1',
          name: 'Rina Wijaya',
          department: 'Product Design',
          latitude: -6.22972,
          longitude: 106.82954,
          recordedAt: DateTime(2026, 12, 2, 8),
        ),
      ],
      onRefresh: () async {},
    ));

    expect(find.text('Belum ada catatan GPS presensi hari ini.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS monitor marks explicitly shared locations as live', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_gpsMonitor(
      snapshots: <OfficeGpsSnapshot>[
        OfficeGpsSnapshot(
          id: '1',
          name: 'Rina Wijaya',
          department: 'Product Design',
          latitude: -6.22972,
          longitude: 106.82954,
          recordedAt: DateTime(2026, 12, 2, 8),
          isLive: true,
          accuracyMeters: 8,
        ),
      ],
      onRefresh: () async {},
    ));

    expect(find.text('LIVE'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('LIVE sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _gpsMonitor({
  required List<OfficeGpsSnapshot> snapshots,
  required Future<void> Function() onRefresh,
}) {
  return MaterialApp(
    home: Scaffold(
      body: OfficeMonitorTab(
        snapshots: snapshots,
        registeredStaffCount: 2,
        officeName: 'Kantor Pusat',
        officeLatitude: -6.229728,
        officeLongitude: 106.829540,
        radiusMeters: 50,
        onRefresh: onRefresh,
      ),
    ),
  );
}
