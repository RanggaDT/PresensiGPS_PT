import 'dart:math' as math;

import 'package:flutter/material.dart';

class OfficeScene extends StatefulWidget {
  const OfficeScene({super.key});

  @override
  State<OfficeScene> createState() => _OfficeSceneState();
}

class _OfficeSceneState extends State<OfficeScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ilustrasi animasi suasana kantor',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              key: const ValueKey<String>('office-scene-painter'),
              painter: _OfficePainter(_controller.value),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

class _OfficePainter extends CustomPainter {
  final double progress;

  const _OfficePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();
    canvas.scale(size.width / 320, size.height / 210);
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 320, 210),
        const Radius.circular(20),
      ),
    );

    final Paint paint = Paint()..isAntiAlias = true;
    const Rect bounds = Rect.fromLTWH(0, 0, 320, 210);
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFFD8F1FA), Color(0xFFE7F8F3)],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = null;

    _drawWindow(canvas, paint);
    _drawPlant(canvas, paint);
    _drawChairAndEmployee(canvas, paint);
    _drawDesk(canvas, paint);
    _drawMonitor(canvas, paint);
    _drawStatusBadge(canvas, paint);

    canvas.restore();
  }

  void _drawWindow(Canvas canvas, Paint paint) {
    paint.color = const Color(0xFFFFFFFF).withAlpha(210);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(18, 19, 151, 111),
        const Radius.circular(12),
      ),
      paint,
    );

    paint.color = const Color(0xFFBDE8F3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, 25, 139, 99),
        const Radius.circular(8),
      ),
      paint,
    );

    paint.color = const Color(0xFFFFD166);
    canvas.drawCircle(const Offset(137, 45), 11, paint);

    paint.color = const Color(0xFF8DC9D8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 75, 33, 48),
        const Radius.circular(3),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(73, 58, 31, 65),
        const Radius.circular(3),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(110, 82, 29, 41),
        const Radius.circular(3),
      ),
      paint,
    );

    paint.color = const Color(0xFFE8FAFC);
    for (final Offset point in <Offset>[
      const Offset(43, 84),
      const Offset(55, 84),
      const Offset(81, 67),
      const Offset(94, 67),
      const Offset(81, 81),
      const Offset(121, 91),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(point.dx, point.dy, 5, 6),
          const Radius.circular(1),
        ),
        paint,
      );
    }

    paint.color = const Color(0xFFF5FFFF);
    paint.strokeWidth = 3;
    canvas.drawLine(const Offset(94, 25), const Offset(94, 124), paint);
    canvas.drawLine(const Offset(24, 75), const Offset(163, 75), paint);

    paint.color = const Color(0xFFCEE9E8);
    canvas.drawRect(const Rect.fromLTWH(0, 151, 320, 59), paint);
    paint.color = const Color(0xFFB9DCD9);
    canvas.drawRect(const Rect.fromLTWH(0, 151, 320, 3), paint);
  }

  void _drawPlant(Canvas canvas, Paint paint) {
    paint.color = const Color(0xFFC78958);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 158, 25, 27),
        const Radius.circular(5),
      ),
      paint,
    );
    paint.color = const Color(0xFF4A9A78);

    final double sway = math.sin(progress * math.pi * 2) * 3;
    for (final Offset leaf in <Offset>[
      Offset(37 + sway, 148),
      Offset(47 - sway, 145),
      Offset(30 + sway, 138),
      Offset(53 - sway, 136),
      const Offset(43, 132),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: leaf, width: 10, height: 18),
        paint,
      );
    }
    paint.color = const Color(0xFF357A61);
    paint.strokeWidth = 2;
    canvas.drawLine(const Offset(43, 160), Offset(43 + sway, 137), paint);
  }

  void _drawChairAndEmployee(Canvas canvas, Paint paint) {
    paint.color = const Color(0xFF49617E);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(227, 108, 38, 48),
        const Radius.circular(12),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(222, 147, 48, 9),
        const Radius.circular(4),
      ),
      paint,
    );
    paint.strokeWidth = 4;
    canvas.drawLine(const Offset(246, 155), const Offset(246, 178), paint);
    canvas.drawLine(const Offset(232, 179), const Offset(260, 179), paint);

    paint.color = const Color(0xFFDF9C70);
    canvas.drawCircle(const Offset(226, 87), 15, paint);
    paint.color = const Color(0xFF2C374D);
    canvas.drawArc(
      const Rect.fromLTWH(211, 72, 30, 21),
      math.pi,
      math.pi,
      false,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    paint.style = PaintingStyle.fill;

    paint.color = const Color(0xFF1E7890);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(211, 102, 31, 44),
        const Radius.circular(11),
      ),
      paint,
    );

    paint.color = const Color(0xFFDF9C70);
    paint.strokeCap = StrokeCap.round;
    paint.strokeWidth = 7;
    canvas.drawLine(const Offset(216, 112), const Offset(205, 132), paint);
    final double wave = math.sin(progress * math.pi * 2) * 0.18;
    canvas.save();
    canvas.translate(236, 110);
    canvas.rotate(-0.9 + wave);
    canvas.drawLine(Offset.zero, const Offset(0, -23), paint);
    canvas.drawCircle(const Offset(0, -25), 4, paint);
    canvas.restore();

    paint.color = const Color(0xFF344A65);
    paint.strokeWidth = 8;
    canvas.drawLine(const Offset(220, 143), const Offset(213, 160), paint);
    canvas.drawLine(const Offset(237, 143), const Offset(244, 159), paint);
  }

  void _drawDesk(Canvas canvas, Paint paint) {
    paint.color = const Color(0xFFB8754B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(86, 137, 210, 11),
        const Radius.circular(5),
      ),
      paint,
    );
    paint.color = const Color(0xFF8E583C);
    paint.strokeWidth = 5;
    canvas.drawLine(const Offset(101, 148), const Offset(101, 190), paint);
    canvas.drawLine(const Offset(281, 148), const Offset(281, 190), paint);
    paint.color = const Color(0xFFCF956C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(99, 190, 188, 7),
        const Radius.circular(3),
      ),
      paint,
    );
  }

  void _drawMonitor(Canvas canvas, Paint paint) {
    paint.color = const Color(0xFF314A61);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(116, 94, 67, 42),
        const Radius.circular(6),
      ),
      paint,
    );
    paint.color = const Color(0xFFECFAF8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(121, 99, 57, 32),
        const Radius.circular(3),
      ),
      paint,
    );
    paint.color = const Color(0xFF3BAE91);
    paint.strokeWidth = 3;
    paint.strokeCap = StrokeCap.round;
    final double pulse = 0.75 + (math.sin(progress * math.pi * 2) + 1) * 0.12;
    canvas.drawLine(
      Offset(131, 117),
      Offset(139, 117 - (8 * pulse)),
      paint,
    );
    canvas.drawLine(
      Offset(139, 117 - (8 * pulse)),
      Offset(146, 117),
      paint,
    );
    canvas.drawLine(
      const Offset(146, 117),
      const Offset(166, 117),
      paint,
    );
    paint.color = const Color(0xFF314A61);
    paint.strokeWidth = 4;
    canvas.drawLine(const Offset(149, 136), const Offset(149, 142), paint);
    canvas.drawLine(const Offset(137, 143), const Offset(161, 143), paint);
  }

  void _drawStatusBadge(Canvas canvas, Paint paint) {
    final double bob = math.sin(progress * math.pi * 2) * 2;
    paint.color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(282, 46 + bob), 17, paint);
    paint.color = const Color(0xFF28A87D);
    canvas.drawCircle(Offset(282, 46 + bob), 12, paint);
    paint.color = Colors.white;
    paint.strokeWidth = 2.6;
    paint.strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(276, 46 + bob),
      Offset(280, 50 + bob),
      paint,
    );
    canvas.drawLine(
      Offset(280, 50 + bob),
      Offset(288, 41 + bob),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _OfficePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
