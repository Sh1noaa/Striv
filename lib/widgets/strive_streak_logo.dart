import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Custom Transparent-Background Animated Streak Logo ported 100% from StreakLogo.jsx:
/// - active: vibrant orange twin-peaked flame + pulsing gold core + rising embers + white sticker border
/// - frozen: faceted ice-crystal shell with 3 bottom icicles + cyan inner flame + twinkling frost sparkles + cold shiver
/// - idle: neutral twin-peaked flame outline ready to be lit
class StriveStreakLogo extends StatefulWidget {
  final String state; // 'active' | 'frozen' | 'idle'
  final double size;
  final bool animated;

  const StriveStreakLogo({
    super.key,
    this.state = 'active',
    this.size = 28,
    this.animated = true,
  });

  @override
  State<StriveStreakLogo> createState() => _StriveStreakLogoState();
}

class _StriveStreakLogoState extends State<StriveStreakLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.animated && widget.state != 'idle') {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant StriveStreakLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldRun = widget.animated && widget.state != 'idle';
    if (shouldRun && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!shouldRun && _ctrl.isAnimating) {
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
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _StreakLogoPainter(
              state: widget.state,
              progress: widget.animated ? _ctrl.value : 0.0,
            ),
          ),
        );
      },
    );
  }
}

class _StreakLogoPainter extends CustomPainter {
  final String state;
  final double progress;

  const _StreakLogoPainter({required this.state, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (state == 'frozen') {
      final sx = size.width / 100.0;
      final sy = size.height / 108.0;
      final s = math.min(sx, sy);
      canvas.scale(s, s);
      _paintFrozen(canvas);
    } else if (state == 'idle') {
      final s = math.min(size.width / 100.0, size.height / 104.0);
      canvas.scale(s, s);
      _paintIdle(canvas);
    } else {
      final s = math.min(size.width / 100.0, size.height / 104.0);
      canvas.scale(s, s);
      _paintActive(canvas);
    }
    canvas.restore();
  }

  void _paintActive(Canvas canvas) {
    final t = progress * 2 * math.pi;

    // Floating glowing embers
    final e1 = (progress * 1.4) % 1.0;
    final e2 = (progress * 1.4 + 0.5) % 1.0;
    canvas.drawCircle(
      Offset(38 + math.sin(e1 * math.pi) * 3, 22 - e1 * 18),
      3.2 * (1.0 - e1 * 0.4),
      Paint()..color = const Color(0xFFFFC800).withValues(alpha: (1.0 - e1) * 0.9),
    );
    canvas.drawCircle(
      Offset(64 - math.sin(e2 * math.pi) * 3, 25 - e2 * 16),
      2.7 * (1.0 - e2 * 0.4),
      Paint()..color = const Color(0xFFFF8A00).withValues(alpha: (1.0 - e2) * 0.85),
    );

    // Subtle organic flame flicker around base
    final scaleY = 1.0 + math.sin(t * 2) * 0.045;
    final skew = math.sin(t * 3) * 0.03;
    canvas.save();
    canvas.translate(50, 90);
    canvas.transform(
      (Matrix4.identity()
            ..setEntry(0, 1, skew)
            ..scaleByDouble(1.0, scaleY, 1.0, 1.0))
          .storage,
    );
    canvas.translate(-50, -90);

    // Crisp white sticker border
    final outerBorder = Path()
      ..moveTo(26.5, 31.5)
      ..cubicTo(27.5, 23, 35.5, 20.5, 41.5, 25.5)
      ..lineTo(44, 28)
      ..lineTo(51, 18)
      ..cubicTo(54.2, 13.5, 60.5, 14, 63.8, 19)
      ..cubicTo(73, 32.5, 79, 46, 79, 60)
      ..cubicTo(79, 78.5, 66, 92, 49.5, 92)
      ..cubicTo(33, 92, 20, 78.5, 20, 60)
      ..cubicTo(20, 50, 23.5, 40.5, 26.5, 31.5)
      ..close();
    canvas.drawPath(outerBorder, Paint()..color = Colors.white);
    canvas.drawPath(
      outerBorder,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    // Vibrant orange twin-peaked body
    final body = Path()
      ..moveTo(28.5, 33.5)
      ..cubicTo(29.5, 26.5, 35.5, 24.5, 40.5, 28.8)
      ..lineTo(44.5, 32.5)
      ..lineTo(52.2, 21.5)
      ..cubicTo(54.6, 18, 59.5, 18.5, 61.8, 22.2)
      ..cubicTo(70.2, 35, 75.5, 47.2, 75.5, 60)
      ..cubicTo(75.5, 76, 64, 88, 49.5, 88)
      ..cubicTo(35, 88, 23.5, 76, 23.5, 60)
      ..cubicTo(23.5, 51, 26.2, 42, 28.5, 33.5)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFFF8C00));

    // Pulsing golden inner core
    final coreScale = 0.96 + math.sin(t * 2 + 1.0) * 0.06;
    canvas.save();
    canvas.translate(49.5, 78);
    canvas.scale(coreScale, coreScale);
    canvas.translate(-49.5, -78);
    final core = Path()
      ..moveTo(49.5, 47)
      ..cubicTo(49.5, 47, 61, 60.5, 61, 69.5)
      ..cubicTo(61, 76.4, 55.9, 81.5, 49.5, 81.5)
      ..cubicTo(43.1, 81.5, 38, 76.4, 38, 69.5)
      ..cubicTo(38, 60.5, 49.5, 47, 49.5, 47)
      ..close();
    canvas.drawPath(core, Paint()..color = const Color(0xFFFFD000));
    canvas.restore();

    canvas.restore();
  }

  void _paintFrozen(Canvas canvas) {
    // Periodic cold shiver animation
    final shiverPhase = progress < 0.25 ? math.sin(progress * 4 * 6 * math.pi) * 2.2 : 0.0;
    canvas.save();
    canvas.translate(shiverPhase, 0);

    // Faceted white sticker border with 3 bottom icicles
    final iceBorder = Path()
      ..moveTo(27, 25)
      ..lineTo(36, 22)
      ..lineTo(44, 12)
      ..cubicTo(48, 7, 55, 8, 58, 14)
      ..lineTo(75, 40)
      ..cubicTo(79, 46, 80, 54, 78, 64)
      ..lineTo(74, 83)
      ..cubicTo(73, 88, 68, 91, 64, 90)
      ..lineTo(61, 88)
      ..lineTo(58, 95)
      ..cubicTo(56, 100, 50, 100, 48, 95)
      ..lineTo(44, 88)
      ..lineTo(37, 91)
      ..cubicTo(32, 92, 28, 89, 27, 84)
      ..lineTo(22, 76)
      ..cubicTo(19, 71, 19, 65, 19, 59)
      ..lineTo(19, 34)
      ..cubicTo(19, 28, 22, 25, 27, 25)
      ..close();
    canvas.drawPath(iceBorder, Paint()..color = Colors.white);
    canvas.drawPath(
      iceBorder,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    // Outer translucent ice crystal body
    final iceBody = Path()
      ..moveTo(28, 29)
      ..lineTo(38, 27)
      ..lineTo(47, 16)
      ..cubicTo(49.5, 13, 53.5, 13.5, 55.5, 17)
      ..lineTo(71, 42)
      ..cubicTo(74, 47, 75, 54, 73.5, 63)
      ..lineTo(70, 81)
      ..cubicTo(69.3, 84.5, 66, 86, 63.5, 84.5)
      ..lineTo(59, 82)
      ..lineTo(55.5, 92)
      ..cubicTo(54.5, 94.8, 51.5, 94.8, 50.5, 92)
      ..lineTo(46.5, 82.5)
      ..lineTo(37.5, 86)
      ..cubicTo(34.5, 87, 31.8, 85, 31, 82)
      ..lineTo(26, 73.5)
      ..cubicTo(24.2, 70.5, 23.5, 66.5, 23.5, 61.5)
      ..lineTo(23.5, 35.5)
      ..cubicTo(23.5, 31.5, 25.2, 29.5, 28, 29)
      ..close();
    canvas.drawPath(iceBody, Paint()..color = const Color(0xFF8EE3FF));

    // Upper diagonal frost glare highlight
    final glare = Path()
      ..moveTo(27, 33)
      ..lineTo(39, 30)
      ..lineTo(49, 18)
      ..lineTo(63, 40)
      ..lineTo(27, 65)
      ..close();
    canvas.drawPath(glare, Paint()..color = const Color(0xFFBCEFFF).withValues(alpha: 0.72));

    // Frozen inner blue flame silhouette
    final frozenFlame = Path()
      ..moveTo(32, 45)
      ..cubicTo(32, 39, 37, 36, 41, 40)
      ..lineTo(44, 43)
      ..lineTo(51, 34)
      ..cubicTo(53, 31.5, 56.5, 32, 58, 35)
      ..cubicTo(64, 44, 68, 53, 68, 62)
      ..cubicTo(68, 74, 59.5, 81, 49, 81)
      ..cubicTo(38.5, 81, 30, 74, 30, 62)
      ..cubicTo(30, 56, 31, 50, 32, 45)
      ..close();
    canvas.drawPath(frozenFlame, Paint()..color = const Color(0xFF1CA3EC));

    // Diagonal glass-ice sheen
    final sheen = Path()
      ..moveTo(30, 61)
      ..lineTo(64, 38)
      ..cubicTo(66, 43, 68, 48, 68, 53)
      ..lineTo(34, 76)
      ..cubicTo(31.5, 72, 30, 67, 30, 61)
      ..close();
    canvas.drawPath(sheen, Paint()..color = const Color(0xFF7CE0FF).withValues(alpha: 0.45));

    // Bright cyan inner teardrop
    final innerCyan = Path()
      ..moveTo(49, 52)
      ..cubicTo(49, 52, 58, 62, 58, 68.5)
      ..cubicTo(58, 73.8, 54, 78, 49, 78)
      ..cubicTo(44, 78, 40, 73.8, 40, 68.5)
      ..cubicTo(40, 62, 49, 52, 49, 52)
      ..close();
    canvas.drawPath(innerCyan, Paint()..color = const Color(0xFF00D9FF));

    // Twinkling diamond frost sparkles
    final tw1 = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(progress * 4 * math.pi));
    final tw2 = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(progress * 4 * math.pi + math.pi));
    _drawDiamond(canvas, const Offset(32, 46), 4.0, Colors.white.withValues(alpha: tw1));
    _drawDiamond(canvas, const Offset(66, 67.5), 3.5, Colors.white.withValues(alpha: tw2));

    canvas.restore();
  }

  void _drawDiamond(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _paintIdle(Canvas canvas) {
    final outer = Path()
      ..moveTo(27, 32)
      ..cubicTo(28, 24, 35, 21, 41, 26)
      ..lineTo(44, 29)
      ..lineTo(51, 19)
      ..cubicTo(54, 14.5, 60, 15, 63, 20)
      ..cubicTo(72, 33, 78, 46, 78, 60)
      ..cubicTo(78, 78, 65.5, 91, 49.5, 91)
      ..cubicTo(33.5, 91, 21, 78, 21, 60)
      ..cubicTo(21, 50, 24, 41, 27, 32)
      ..close();
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
    canvas.drawPath(outer, Paint()..color = const Color(0xFFE5E4F0));

    final inner = Path()
      ..moveTo(49.5, 48)
      ..cubicTo(49.5, 48, 61, 60, 61, 69)
      ..cubicTo(61, 75.6, 55.8, 81, 49.5, 81)
      ..cubicTo(43.2, 81, 38, 75.6, 38, 69)
      ..cubicTo(38, 60, 49.5, 48, 49.5, 48)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFC9C7DA));
  }

  @override
  bool shouldRepaint(covariant _StreakLogoPainter old) =>
      old.state != state || (old.progress - progress).abs() > 0.002;
}
