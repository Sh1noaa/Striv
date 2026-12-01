import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Custom Strive Blue Dragon Mascot ported 100% faithfully from Mascot.jsx:
/// Cobalt-blue baby dragon with golden branched antlers, round dark-rimmed glasses
/// with subtle gold lower arc, soft cream cheeks with pink blush spots, and 6 moods.
class StriveMascot extends StatefulWidget {
  final String mood; // happy | cheer | star | proud | coach | love | tired | flame
  final double size;
  final bool animated;

  const StriveMascot({
    super.key,
    this.mood = 'happy',
    this.size = 76,
    this.animated = true,
  });

  @override
  State<StriveMascot> createState() => _StriveMascotState();
}

class _StriveMascotState extends State<StriveMascot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (widget.animated) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant StriveMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animated && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.animated && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedMood = widget.mood == 'proud' ? 'star' : widget.mood;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value * 2 * math.pi;
        final floatY = widget.animated ? math.sin(t) * 2.5 : 0.0;
        final waveAngle = widget.animated ? math.sin(t * 2) * 0.14 : 0.0;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _DragonMascotPainter(
                mood: normalizedMood,
                waveAngle: waveAngle,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DragonMascotPainter extends CustomPainter {
  final String mood;
  final double waveAngle;

  const _DragonMascotPainter({required this.mood, required this.waveAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120.0;
    canvas.save();
    canvas.scale(s, s);

    // 1. Circular portrait backdrop
    final bgRect = Rect.fromCircle(center: const Offset(60, 64), radius: 48);
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFFECE9FA)],
      ).createShader(bgRect);
    canvas.drawCircle(const Offset(60, 64), 48, bgPaint);
    canvas.drawCircle(
      const Offset(60, 64),
      48,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFE4E2F0),
    );

    // 2. Golden branched antlers poking cleanly above the circle
    final hornFill = Paint()..color = const Color(0xFFFCD34D);
    final hornStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.55);

    final leftHorn = Path()
      ..moveTo(35, 30)
      ..cubicTo(30, 22, 28, 15, 31, 12)
      ..cubicTo(34, 10, 38, 15, 40, 20)
      ..cubicTo(43, 16, 47, 17, 46, 23)
      ..lineTo(42, 32)
      ..close();
    canvas.drawPath(leftHorn, hornFill);
    canvas.drawPath(
      Path()
        ..moveTo(32, 14)
        ..cubicTo(34, 18, 37, 22, 39, 27),
      hornStroke,
    );

    final rightHorn = Path()
      ..moveTo(85, 30)
      ..cubicTo(90, 22, 92, 15, 89, 12)
      ..cubicTo(86, 10, 82, 15, 80, 20)
      ..cubicTo(77, 16, 73, 17, 74, 23)
      ..lineTo(78, 32)
      ..close();
    canvas.drawPath(rightHorn, hornFill);
    canvas.drawPath(
      Path()
        ..moveTo(88, 14)
        ..cubicTo(86, 18, 83, 22, 81, 27),
      hornStroke,
    );

    // 3. Clipped character inside medallion
    canvas.save();
    canvas.clipPath(Path()..addOval(bgRect));

    final blueGrad = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3B86FF), Color(0xFF1D63F0)],
      ).createShader(const Rect.fromLTRB(20, 22, 100, 114));

    // Shoulders / Torso
    final torso = Path()
      ..moveTo(38, 114)
      ..cubicTo(39, 95, 46, 86, 60, 86)
      ..cubicTo(74, 86, 81, 95, 82, 114)
      ..close();
    canvas.drawPath(torso, blueGrad);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(60, 106), width: 26, height: 24),
      Paint()..color = const Color(0xFF8CC2FF).withValues(alpha: 0.55),
    );

    // Waving arms for cheer / flame
    if (mood == 'cheer' || mood == 'flame') {
      final armPaint = Paint()..color = const Color(0xFF256DF5);
      canvas.save();
      canvas.translate(44, 92);
      canvas.rotate(waveAngle);
      canvas.translate(-44, -92);
      final leftArm = Path()
        ..moveTo(44, 96)
        ..cubicTo(34, 90, 27, 81, 24, 72)
        ..cubicTo(22.5, 68, 27, 65, 30, 69)
        ..cubicTo(34, 76, 40, 83, 47, 88)
        ..close();
      canvas.drawPath(leftArm, armPaint);
      canvas.restore();

      final rightArm = Path()
        ..moveTo(76, 94)
        ..cubicTo(86, 93, 93, 91, 98, 92)
        ..cubicTo(102, 93, 101, 98, 96, 99)
        ..cubicTo(88, 100, 81, 100, 75, 99)
        ..close();
      canvas.drawPath(rightArm, armPaint);
    }

    // Small blue dragon ears & side cheek fins
    final earPaint = Paint()..color = const Color(0xFF256DF5);
    canvas.drawPath(
      Path()
        ..moveTo(27, 36)
        ..lineTo(20, 27)
        ..lineTo(34, 29)
        ..close(),
      earPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(93, 36)
        ..lineTo(100, 27)
        ..lineTo(86, 29)
        ..close(),
      earPaint,
    );
    final finPaint = Paint()..color = const Color(0xFF93C5FD);
    canvas.drawPath(
      Path()
        ..moveTo(18, 55)
        ..lineTo(13, 51)
        ..lineTo(21, 48)
        ..close(),
      finPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(102, 55)
        ..lineTo(107, 51)
        ..lineTo(99, 48)
        ..close(),
      finPaint,
    );

    // Rounded blue dragon head + hair tuft
    final head = Path()
      ..moveTo(23, 56)
      ..cubicTo(23, 36, 37, 24, 55, 24)
      ..cubicTo(57, 19, 64, 19, 66, 24)
      ..cubicTo(84, 25, 97, 37, 97, 56)
      ..cubicTo(97, 75, 82, 88, 60, 88)
      ..cubicTo(38, 88, 23, 75, 23, 56)
      ..close();
    canvas.drawPath(head, blueGrad);

    // Forehead highlight
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(60, 34), width: 32, height: 14),
      Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.45),
    );
    final speckPaint = Paint()..color = const Color(0xFFBFDBFE).withValues(alpha: 0.8);
    canvas.drawCircle(const Offset(53, 34), 2.2, speckPaint);
    canvas.drawCircle(const Offset(67, 34), 2.2, speckPaint);

    // Cream-white scalloped lower face / cheeks
    final cheeks = Path()
      ..moveTo(20, 62)
      ..cubicTo(22, 54, 31, 53, 38, 58)
      ..cubicTo(45, 54, 52, 52, 60, 52)
      ..cubicTo(68, 52, 75, 54, 82, 58)
      ..cubicTo(89, 53, 98, 54, 100, 62)
      ..cubicTo(102, 74, 88, 90, 60, 90)
      ..cubicTo(32, 90, 18, 74, 20, 62)
      ..close();
    canvas.drawPath(cheeks, Paint()..color = Colors.white);

    // Subtle chin shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(60, 87), width: 44, height: 8),
      Paint()..color = const Color(0xFFE6ECFA).withValues(alpha: 0.7),
    );

    // Pink blush spots
    final blushPaint = Paint()..color = const Color(0xFFFDA4AF).withValues(alpha: 0.85);
    canvas.drawOval(Rect.fromCenter(center: const Offset(33, 69), width: 11, height: 6), blushPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(87, 69), width: 11, height: 6), blushPaint);

    // Tiny nostrils
    final nostrilPaint = Paint()..color = const Color(0xFF94A3B8);
    canvas.drawCircle(const Offset(55.5, 62), 1.4, nostrilPaint);
    canvas.drawCircle(const Offset(64.5, 62), 1.4, nostrilPaint);

    // Signature Thick Round Dark-Navy Glasses
    final navyStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF1E293B)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(
      Path()
        ..moveTo(55, 50)
        ..cubicTo(57, 48.5, 63, 48.5, 65, 50),
      navyStroke..strokeWidth = 3.2,
    );
    canvas.drawLine(const Offset(23, 48), const Offset(28, 48), navyStroke..strokeWidth = 4.0);
    canvas.drawLine(const Offset(92, 48), const Offset(97, 48), navyStroke..strokeWidth = 4.0);

    final lensFill = Paint()..color = const Color(0xFF1D63F0);
    final lensRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..color = const Color(0xFF1E293B);
    canvas.drawCircle(const Offset(42, 51), 14.5, lensFill);
    canvas.drawCircle(const Offset(42, 51), 14.5, lensRim);
    canvas.drawCircle(const Offset(78, 51), 14.5, lensFill);
    canvas.drawCircle(const Offset(78, 51), 14.5, lensRim);

    // Inner white eyeballs
    canvas.drawCircle(const Offset(42.5, 52), 10.2, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(77.5, 52), 10.2, Paint()..color = Colors.white);

    // Golden lower rim gleam
    final goldGleam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFCD34D).withValues(alpha: 0.9);
    canvas.drawPath(
      Path()
        ..moveTo(31, 59)
        ..cubicTo(35, 64, 47, 65, 53, 60),
      goldGleam,
    );
    canvas.drawPath(
      Path()
        ..moveTo(67, 60)
        ..cubicTo(73, 65, 85, 64, 89, 59),
      goldGleam,
    );

    // 4. Mood Expressions
    final darkFill = Paint()..color = const Color(0xFF1E293B);
    final mouthDark = Paint()..color = const Color(0xFF7F1D1D);
    final tonguePink = Paint()..color = const Color(0xFFFB7185);

    if (mood == 'cheer' || mood == 'flame') {
      final wink = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF1E293B);
      canvas.drawPath(
        Path()
          ..moveTo(37, 48)
          ..lineTo(44, 52)
          ..lineTo(37, 56),
        wink,
      );
      canvas.drawPath(
        Path()
          ..moveTo(83, 48)
          ..lineTo(76, 52)
          ..lineTo(83, 56),
        wink,
      );
      final openMouth = Path()
        ..moveTo(51, 70)
        ..lineTo(69, 70)
        ..cubicTo(69, 77, 65, 81, 60, 81)
        ..cubicTo(55, 81, 51, 77, 51, 70)
        ..close();
      canvas.drawPath(openMouth, mouthDark);
      final tongue = Path()
        ..moveTo(54, 77)
        ..cubicTo(56, 75, 64, 75, 66, 77)
        ..cubicTo(64.5, 79.8, 62.5, 80.8, 60, 80.8)
        ..cubicTo(57.5, 80.8, 55.5, 79.8, 54, 77)
        ..close();
      canvas.drawPath(tongue, tonguePink);
    } else if (mood == 'star') {
      canvas.drawCircle(const Offset(42.5, 52), 7.5, darkFill);
      canvas.drawCircle(const Offset(77.5, 52), 7.5, darkFill);
      _drawFourPointStar(canvas, const Offset(42.5, 52), 6.0, const Color(0xFFFCD34D));
      _drawFourPointStar(canvas, const Offset(77.5, 52), 6.0, const Color(0xFFFCD34D));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(54.5, 69, 11, 12), const Radius.circular(5.5)),
        mouthDark,
      );
      canvas.drawOval(Rect.fromCenter(center: const Offset(60, 78), width: 8, height: 5), tonguePink);
    } else if (mood == 'coach') {
      canvas.drawCircle(const Offset(44, 53), 6.2, darkFill);
      canvas.drawCircle(const Offset(76, 53), 6.2, darkFill);
      canvas.drawCircle(const Offset(46, 50.5), 2.0, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(78, 50.5), 2.0, Paint()..color = Colors.white);
      final brow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1E293B);
      canvas.drawLine(const Offset(35, 44), const Offset(49, 48), brow);
      canvas.drawLine(const Offset(85, 44), const Offset(71, 48), brow);
      final detMouth = Path()
        ..moveTo(53, 75)
        ..cubicTo(55, 71.5, 65, 71.5, 67, 75)
        ..close();
      canvas.drawPath(detMouth, mouthDark);
    } else if (mood == 'love') {
      _drawHeart(canvas, const Offset(42.5, 52), const Color(0xFFF43F5E));
      _drawHeart(canvas, const Offset(77.5, 52), const Color(0xFFF43F5E));
      final bigSmile = Path()
        ..moveTo(46, 71)
        ..cubicTo(46, 69, 74, 69, 74, 71)
        ..cubicTo(74, 78, 68, 82, 60, 82)
        ..cubicTo(52, 82, 46, 78, 46, 71)
        ..close();
      canvas.drawPath(bigSmile, mouthDark);
      canvas.drawOval(Rect.fromCenter(center: const Offset(60, 79), width: 16, height: 5), tonguePink);
    } else if (mood == 'tired') {
      canvas.drawCircle(const Offset(42.5, 52), 7.2, Paint()..color = const Color(0xFFE0F2FE));
      canvas.drawCircle(const Offset(77.5, 52), 7.2, Paint()..color = const Color(0xFFE0F2FE));
      canvas.drawCircle(const Offset(42.5, 52), 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(77.5, 52), 4.5, Paint()..color = Colors.white);
      // Sweat drop
      final sweat = Path()
        ..moveTo(90, 36)
        ..cubicTo(90, 36, 94, 41, 94, 43.5)
        ..cubicTo(94, 45.7, 92.2, 47.5, 90, 47.5)
        ..cubicTo(87.8, 47.5, 86, 45.7, 86, 43.5)
        ..cubicTo(86, 41, 90, 36, 90, 36)
        ..close();
      canvas.drawPath(sweat, Paint()..color = const Color(0xFF38BDF8));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(52, 69, 16, 12), const Radius.circular(4)),
        mouthDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(54, 76, 12, 5), const Radius.circular(2.5)),
        Paint()..color = const Color(0xFFFDA4AF),
      );
    } else {
      // Happy default
      canvas.drawCircle(const Offset(43.5, 52.5), 6.5, darkFill);
      canvas.drawCircle(const Offset(76.5, 52.5), 6.5, darkFill);
      canvas.drawCircle(const Offset(45.8, 50), 2.3, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(78.8, 50), 2.3, Paint()..color = Colors.white);
      final teethRect = RRect.fromRectAndRadius(const Rect.fromLTWH(46, 70, 28, 10), const Radius.circular(5));
      canvas.drawRRect(teethRect, Paint()..color = Colors.white);
      canvas.drawRRect(
        teethRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = const Color(0xFFCBD5E1),
      );
      final toothLine = Paint()
        ..strokeWidth = 1.2
        ..color = const Color(0xFFE2E8F0);
      canvas.drawLine(const Offset(53, 70), const Offset(53, 80), toothLine);
      canvas.drawLine(const Offset(60, 70), const Offset(60, 80), toothLine);
      canvas.drawLine(const Offset(67, 70), const Offset(67, 80), toothLine);
    }

    canvas.restore(); // pop medallion clip
    canvas.restore(); // pop scale
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double r, Color color) {
    final inner = r * 0.28;
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + inner, c.dy - inner)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + inner, c.dy + inner)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - inner, c.dy + inner)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - inner, c.dy - inner)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawHeart(Canvas canvas, Offset c, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy + 5.5)
      ..cubicTo(c.dx, c.dy + 5.5, c.dx - 6, c.dy + 1.8, c.dx - 6, c.dy - 2.0)
      ..cubicTo(c.dx - 6, c.dy - 4.0, c.dx - 4.5, c.dy - 5.2, c.dx - 2.7, c.dy - 5.2)
      ..cubicTo(c.dx - 1.5, c.dy - 5.2, c.dx - 0.5, c.dy - 4.6, c.dx, c.dy - 3.6)
      ..cubicTo(c.dx + 0.5, c.dy - 4.6, c.dx + 1.5, c.dy - 5.2, c.dx + 2.7, c.dy - 5.2)
      ..cubicTo(c.dx + 4.5, c.dy - 5.2, c.dx + 6, c.dy - 4.0, c.dx + 6, c.dy - 2.0)
      ..cubicTo(c.dx + 6, c.dy + 1.8, c.dx, c.dy + 5.5, c.dx, c.dy + 5.5)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DragonMascotPainter old) =>
      old.mood != mood || (old.waveAngle - waveAngle).abs() > 0.002;
}
