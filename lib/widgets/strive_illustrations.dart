import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Handcrafted crisp flat-vector illustrations for Strive Flutter UI
/// (Duolingo-inspired clean rounded geometry, zero native OS emojis).
enum StriveArtType {
  clipboard,
  trophy,
  stopwatch,
  chart,
  chest,
  shield,
  books,
  capsule,
  target,
  brain,
}

class StriveIllustration extends StatelessWidget {
  final StriveArtType type;
  final double size;

  const StriveIllustration({
    super.key,
    required this.type,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StriveArtPainter(type),
      ),
    );
  }
}

class _StriveArtPainter extends CustomPainter {
  final StriveArtType type;
  const _StriveArtPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    switch (type) {
      case StriveArtType.clipboard:
        _paintClipboard(canvas);
        break;
      case StriveArtType.trophy:
        _paintTrophy(canvas);
        break;
      case StriveArtType.stopwatch:
        _paintStopwatch(canvas);
        break;
      case StriveArtType.chart:
        _paintChart(canvas);
        break;
      case StriveArtType.chest:
        _paintChest(canvas);
        break;
      case StriveArtType.shield:
        _paintShield(canvas);
        break;
      case StriveArtType.books:
        _paintBooks(canvas);
        break;
      case StriveArtType.capsule:
        _paintCapsule(canvas);
        break;
      case StriveArtType.target:
        _paintTarget(canvas);
        break;
      case StriveArtType.brain:
        _paintBrain(canvas);
        break;
    }

    canvas.restore();
  }

  void _paintClipboard(Canvas canvas) {
    // Soft pastel backdrop circle
    canvas.drawCircle(const Offset(32, 34), 26, Paint()..color = const Color(0xFFEAF7E4));

    // Board base (rounded green with darker lower edge)
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(13, 13, 34, 44), const Radius.circular(8)),
      Paint()..color = const Color(0xFF22901B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(13, 11, 34, 42), const Radius.circular(8)),
      Paint()..color = const Color(0xFF39B82F),
    );
    // White paper sheet
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(17, 17, 26, 32), const Radius.circular(5)),
      Paint()..color = Colors.white,
    );
    // Top clip
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(23, 8, 14, 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFF1D7417),
    );
    canvas.drawCircle(const Offset(30, 12), 2, Paint()..color = const Color(0xFF8BE25A));

    // Checklist lines + green dots
    final dotPaint = Paint()..color = const Color(0xFF39B82F);
    final linePaint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final y in [25.0, 33.0, 41.0]) {
      canvas.drawCircle(Offset(22, y), 2.2, dotPaint);
      canvas.drawLine(Offset(27, y), Offset(38, y), linePaint);
    }

    // Tilted yellow/coral pencil at right
    canvas.save();
    canvas.translate(46, 36);
    canvas.rotate(0.58);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -15, 8, 26), const Radius.circular(3)),
      Paint()..color = const Color(0xFFF5B700),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -15, 8, 6), const Radius.circular(3)),
      Paint()..color = const Color(0xFFF27081),
    );
    final tip = Path()
      ..moveTo(-4, 11)
      ..lineTo(4, 11)
      ..lineTo(0, 18)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFFDE68A));
    canvas.drawCircle(const Offset(0, 16.5), 1.4, Paint()..color = const Color(0xFF1B1F24));
    canvas.restore();
  }

  void _paintTrophy(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFFFF8E1));

    // Handles
    final handleStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFFE5A400);
    canvas.drawArc(const Rect.fromLTWH(11, 16, 14, 16), math.pi * 0.5, math.pi, false, handleStroke);
    canvas.drawArc(const Rect.fromLTWH(39, 16, 14, 16), -math.pi * 0.5, math.pi, false, handleStroke);

    // Stem + Pedestal
    canvas.drawRect(const Rect.fromLTWH(28, 37, 8, 10), Paint()..color = const Color(0xFFE5A400));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(19, 46, 26, 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFF34B32A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(22, 44, 20, 5), const Radius.circular(3)),
      Paint()..color = const Color(0xFF56C436),
    );

    // Cup body
    final cup = Path()
      ..moveTo(18, 12)
      ..lineTo(46, 12)
      ..lineTo(44, 27)
      ..cubicTo(43, 35, 38, 39, 32, 39)
      ..cubicTo(26, 39, 21, 35, 20, 27)
      ..close();
    canvas.drawPath(cup, Paint()..color = const Color(0xFFFFC800));
    // Shine stripe
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(22, 16, 4, 14), const Radius.circular(2)),
      Paint()..color = const Color(0xFFFFE57F),
    );
    // Star in center
    _drawStar(canvas, const Offset(32, 24.5), 6.2, Colors.white);
  }

  void _paintStopwatch(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 34), 26, Paint()..color = const Color(0xFFEFF6FF));

    // Top crown button
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26, 7, 12, 6), const Radius.circular(3)),
      Paint()..color = const Color(0xFF1F66D6),
    );
    canvas.drawRect(const Rect.fromLTWH(30, 12, 4, 5), Paint()..color = const Color(0xFF1F66D6));
    // Side pusher
    canvas.save();
    canvas.translate(48, 20);
    canvas.rotate(0.7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -4, 6, 8), const Radius.circular(2)),
      Paint()..color = const Color(0xFF34B32A),
    );
    canvas.restore();

    // Outer body
    canvas.drawCircle(const Offset(32, 37), 21, Paint()..color = const Color(0xFF1F66D6));
    canvas.drawCircle(const Offset(32, 35), 21, Paint()..color = const Color(0xFF2D7FF9));
    // Dial face
    canvas.drawCircle(const Offset(32, 35), 16, Paint()..color = Colors.white);
    // Green sector arc
    final sector = Path()
      ..moveTo(32, 35)
      ..lineTo(32, 21)
      ..arcTo(Rect.fromCircle(center: const Offset(32, 35), radius: 14), -math.pi / 2, math.pi * 0.65, false)
      ..close();
    canvas.drawPath(sector, Paint()..color = const Color(0xFFD6F0CB));
    // Hands
    final hand = Paint()
      ..color = const Color(0xFF1B1F24)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 35), const Offset(32, 24), hand);
    canvas.drawLine(const Offset(32, 35), const Offset(41, 38), hand..color = const Color(0xFF34B32A));
    canvas.drawCircle(const Offset(32, 35), 3, Paint()..color = const Color(0xFF1B1F24));
  }

  void _paintChart(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFEAF7E4));

    // Clean card frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10, 14, 44, 38), const Radius.circular(10)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10, 14, 44, 38), const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFD6F0CB),
    );

    // 3 ascending rounded bars
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(16, 34, 8, 12), const Radius.circular(3)),
      Paint()..color = const Color(0xFF93C5FD),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(28, 27, 8, 19), const Radius.circular(3)),
      Paint()..color = const Color(0xFF2D7FF9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(40, 20, 8, 26), const Radius.circular(3)),
      Paint()..color = const Color(0xFF34B32A),
    );

    // Rising sparkline + dot
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFF5B700);
    canvas.drawPath(
      Path()
        ..moveTo(18, 28)
        ..lineTo(31, 22)
        ..lineTo(44, 14),
      line,
    );
    canvas.drawCircle(const Offset(44, 14), 3.6, Paint()..color = const Color(0xFFF5B700));
  }

  void _paintChest(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 34), 26, Paint()..color = const Color(0xFFFFF4EA));

    // Chest bottom box
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(12, 28, 40, 24), const Radius.circular(7)),
      Paint()..color = const Color(0xFFD96916),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(12, 26, 40, 22), const Radius.circular(7)),
      Paint()..color = const Color(0xFFF9842C),
    );
    // Chest lid
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10, 17, 44, 14), const Radius.circular(7)),
      Paint()..color = const Color(0xFFFFC800),
    );
    // Gold straps
    canvas.drawRect(const Rect.fromLTWH(18, 17, 5, 31), Paint()..color = const Color(0xFFE5A400));
    canvas.drawRect(const Rect.fromLTWH(41, 17, 5, 31), Paint()..color = const Color(0xFFE5A400));
    // Center lock buckle
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(27, 25, 10, 12), const Radius.circular(3.5)),
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(const Offset(32, 31), 2.3, Paint()..color = const Color(0xFF34B32A));
    // Sparkle
    _drawStar(canvas, const Offset(48, 12), 4.8, const Color(0xFF34B32A));
  }

  void _paintShield(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFEFF6FF));

    final shadow = Path()
      ..moveTo(32, 11)
      ..lineTo(50, 18)
      ..lineTo(50, 32)
      ..cubicTo(50, 44, 42, 52, 32, 56)
      ..cubicTo(22, 52, 14, 44, 14, 32)
      ..lineTo(14, 18)
      ..close();
    canvas.drawPath(shadow, Paint()..color = const Color(0xFF1F66D6));

    final body = Path()
      ..moveTo(32, 9)
      ..lineTo(50, 16)
      ..lineTo(50, 30)
      ..cubicTo(50, 42, 42, 50, 32, 54)
      ..cubicTo(22, 50, 14, 42, 14, 30)
      ..lineTo(14, 16)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF2D7FF9));

    // Inner bright half
    final inner = Path()
      ..moveTo(32, 14)
      ..lineTo(45, 19)
      ..lineTo(45, 30)
      ..cubicTo(45, 39, 39, 45, 32, 48.5)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.45));

    // Crisp white checkmark
    canvas.drawPath(
      Path()
        ..moveTo(24, 31)
        ..lineTo(30, 37)
        ..lineTo(41, 25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  void _paintBooks(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 34), 26, Paint()..color = const Color(0xFFEAF7E4));

    // Bottom blue book
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(12, 38, 40, 13), const Radius.circular(5)),
      Paint()..color = const Color(0xFF2D7FF9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(16, 41, 32, 7), const Radius.circular(3)),
      Paint()..color = Colors.white,
    );

    // Middle green book
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(15, 25, 37, 13), const Radius.circular(5)),
      Paint()..color = const Color(0xFF34B32A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(19, 28, 29, 7), const Radius.circular(3)),
      Paint()..color = Colors.white,
    );

    // Top amber book
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(11, 13, 36, 12), const Radius.circular(5)),
      Paint()..color = const Color(0xFFF9842C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(15, 16, 28, 6), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFFFFF8E1),
    );
    // Cute bookmark ribbon
    final bm = Path()
      ..moveTo(39, 13)
      ..lineTo(45, 13)
      ..lineTo(45, 27)
      ..lineTo(42, 24)
      ..lineTo(39, 27)
      ..close();
    canvas.drawPath(bm, Paint()..color = const Color(0xFFE5484D));
  }

  void _paintCapsule(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFF3F1FF));

    // Capsule body
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(20, 10, 24, 44), const Radius.circular(12)),
      Paint()..color = const Color(0xFF6C54E8),
    );
    // Glass middle chamber
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(23, 18, 18, 28), const Radius.circular(8)),
      Paint()..color = const Color(0xFFE6E1FF),
    );
    // Golden star floating inside
    _drawStar(canvas, const Offset(32, 32), 7, const Color(0xFFF5B700));
    // Glass highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(25, 21, 3, 12), const Radius.circular(1.5)),
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
    // Green accent cap ring
    canvas.drawRect(const Rect.fromLTWH(20, 17, 24, 3), Paint()..color = const Color(0xFF56C436));
    canvas.drawRect(const Rect.fromLTWH(20, 44, 24, 3), Paint()..color = const Color(0xFF56C436));
  }

  void _paintTarget(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFFFF0F0));

    // Concentric bullseye rings
    canvas.drawCircle(const Offset(30, 35), 20, Paint()..color = const Color(0xFFE5484D));
    canvas.drawCircle(const Offset(30, 35), 14, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(30, 35), 8.5, Paint()..color = const Color(0xFF34B32A));
    canvas.drawCircle(const Offset(30, 35), 3.8, Paint()..color = const Color(0xFFFFC800));

    // Dart arrow hitting bullseye
    canvas.drawLine(
      const Offset(30, 35),
      const Offset(50, 15),
      Paint()
        ..color = const Color(0xFF1B1F24)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final fletch = Path()
      ..moveTo(45, 13)
      ..lineTo(54, 11)
      ..lineTo(52, 20)
      ..lineTo(47, 18)
      ..close();
    canvas.drawPath(fletch, Paint()..color = const Color(0xFF2D7FF9));
  }

  void _paintBrain(Canvas canvas) {
    canvas.drawCircle(const Offset(32, 33), 26, Paint()..color = const Color(0xFFFFF8E1));

    // Lightbulb / brain spark
    canvas.drawCircle(const Offset(32, 27), 15, Paint()..color = const Color(0xFFFFC800));
    canvas.drawCircle(const Offset(28, 23), 5, Paint()..color = const Color(0xFFFFE57F));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(25, 39, 14, 9), const Radius.circular(4)),
      Paint()..color = const Color(0xFF34B32A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(27, 47, 10, 5), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFF1D7417),
    );
    // Lightning bolt inside bulb
    final bolt = Path()
      ..moveTo(34, 18)
      ..lineTo(27, 28)
      ..lineTo(32, 28)
      ..lineTo(30, 36)
      ..lineTo(37, 26)
      ..lineTo(32, 26)
      ..close();
    canvas.drawPath(bolt, Paint()..color = Colors.white);
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _StriveArtPainter old) => old.type != type;
}
