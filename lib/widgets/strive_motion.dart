import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/strive_theme.dart';

/// Smooth staggered fade + slide entrance animation so screens feel fluid, never stiff.
class StriveEntrance extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  const StriveEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offset = const Offset(0, 14),
  });

  @override
  State<StriveEntrance> createState() => _StriveEntranceState();
}

class _StriveEntranceState extends State<StriveEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _fade = Tween<double>(begin: 0, end: 1).animate(curved);
    _slide = Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(curved);

    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Opacity(
        opacity: _fade.value,
        child: Transform.translate(
          offset: _slide.value,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Gentle continuous floating/bobbing wrapper for companion cards, tokens, and mascot badges.
class StriveFloat extends StatefulWidget {
  final Widget child;
  final double distance;
  final Duration duration;
  final double phase;

  const StriveFloat({
    super.key,
    required this.child,
    this.distance = 6,
    this.duration = const Duration(milliseconds: 2800),
    this.phase = 0,
  });

  @override
  State<StriveFloat> createState() => _StriveFloatState();
}

class _StriveFloatState extends State<StriveFloat> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)..repeat();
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
      builder: (context, child) {
        final angle = (_ctrl.value * 2 * math.pi) + widget.phase;
        final dy = math.sin(angle) * widget.distance;
        return Transform.translate(
          offset: Offset(0, dy),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Tactile bouncy scale wrapper for interactive tiles, chips, and icon buttons.
class StriveBouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool haptic;

  const StriveBouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.96,
    this.haptic = true,
  });

  @override
  State<StriveBouncyTap> createState() => _StriveBouncyTapState();
}

class _StriveBouncyTapState extends State<StriveBouncyTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              if (widget.haptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      child: AnimatedScale(
        scale: (_down && enabled) ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Smoothly rolling numeric readout with tabular figures for KPIs & scores.
class StriveRollingNumber extends StatelessWidget {
  final double value;
  final String prefix;
  final String suffix;
  final int decimals;
  final TextStyle? style;
  final Duration duration;

  const StriveRollingNumber({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.decimals = 0,
    this.style,
    this.duration = const Duration(milliseconds: 580),
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        final formatted = decimals <= 0
            ? val.round().toString()
            : val.toStringAsFixed(decimals);
        return Text(
          '$prefix$formatted$suffix',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: baseStyle.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}

/// Animated twinkling 4-point sparkles used inside the dreamy sky-blue stage & onboarding slides.
class StriveSparklesOverlay extends StatefulWidget {
  final Color color;
  final Color secondaryColor;
  final bool dense;

  const StriveSparklesOverlay({
    super.key,
    this.color = Colors.white,
    this.secondaryColor = const Color(0xFFBFDBFE),
    this.dense = false,
  });

  @override
  State<StriveSparklesOverlay> createState() => _StriveSparklesOverlayState();
}

class _StriveSparklesOverlayState extends State<StriveSparklesOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _SparkleFieldPainter(
            progress: _ctrl.value,
            color: widget.color,
            secondaryColor: widget.secondaryColor,
            dense: widget.dense,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SparkleFieldPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color secondaryColor;
  final bool dense;

  const _SparkleFieldPainter({
    required this.progress,
    required this.color,
    required this.secondaryColor,
    required this.dense,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stars = <(double x, double y, double r, double phase, bool primary)>[
      (0.14, 0.24, 9.5, 0.0, true),
      (0.86, 0.22, 11.0, 1.3, true),
      (0.18, 0.68, 7.5, 2.4, false),
      (0.84, 0.64, 12.5, 0.7, true),
      if (dense) ...[
        (0.28, 0.44, 6.0, 3.1, false),
        (0.74, 0.42, 7.0, 4.2, false),
        (0.50, 0.14, 6.5, 2.0, true),
      ],
    ];

    final t = progress * 2 * math.pi;
    for (final s in stars) {
      final pulse = 0.55 + 0.45 * math.sin(t + s.$4);
      final c = Offset(size.width * s.$1, size.height * s.$2);
      final r = s.$3 * (0.78 + 0.26 * pulse);
      final baseCol = s.$5 ? color : secondaryColor;
      _drawFourStar(canvas, c, r, baseCol.withValues(alpha: 0.35 + 0.60 * pulse));
    }
  }

  void _drawFourStar(Canvas canvas, Offset c, double r, Color col) {
    final inner = r * 0.26;
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner * 0.4, c.dy - inner * 0.4, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner * 0.4, c.dy + inner * 0.4, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner * 0.4, c.dy + inner * 0.4, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner * 0.4, c.dy - inner * 0.4, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = col);
  }

  @override
  bool shouldRepaint(covariant _SparkleFieldPainter old) =>
      (old.progress - progress).abs() > 0.005 || old.color != color;
}

/// Dreamy sky-blue side-aura ambient backdrop matching Image 2 (Splash & Onboarding).
class StriveAmbientBackdrop extends StatelessWidget {
  final StrivePalette palette;
  final Widget child;

  const StriveAmbientBackdrop({
    super.key,
    required this.palette,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white,
                  palette.glowEnd,
                  Colors.white,
                ],
              ),
            ),
          ),
        ),
        // Left dreamy sky aura
        Positioned(
          left: -90,
          top: 90,
          bottom: 120,
          width: 210,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    palette.glowStart.withValues(alpha: 0.58),
                    palette.glowStart.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Right dreamy sky aura
        Positioned(
          right: -90,
          top: 70,
          bottom: 110,
          width: 220,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    palette.glowStart.withValues(alpha: 0.62),
                    palette.glowStart.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Soft vertical sunlit sky-blue companion room stage matching Image 1's Home Hero card!
class StriveSunlitStage extends StatelessWidget {
  final StrivePalette palette;
  final Widget child;
  final double borderRadius;

  const StriveSunlitStage({
    super.key,
    required this.palette,
    required this.child,
    this.borderRadius = 26,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.glowEnd,
              palette.glowStart.withValues(alpha: 0.85),
              palette.brand200.withValues(alpha: 0.72),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Soft vertical window light beams matching Image 1
            Positioned.fill(
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(
                      width: 58,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.65),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 72,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.52),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.60),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Soft pillowy snow-white horizon floor curve at bottom
            Positioned(
              left: -24,
              right: -24,
              bottom: -24,
              height: 118,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.88),
                        palette.brand50.withValues(alpha: 0.92),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.elliptical(280, 56),
                    ),
                  ),
                ),
              ),
            ),
            // Animated twinkling sparkles
            const Positioned.fill(
              child: StriveSparklesOverlay(
                color: Colors.white,
                secondaryColor: Color(0xFFE0ECFF),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
