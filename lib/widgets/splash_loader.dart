import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/strive_theme.dart';
import 'strive_illustrations.dart';
import 'strive_mascot.dart';
import 'strive_motion.dart';
import 'strive_streak_logo.dart';

/// Full-animated dreamy Sky-Blue Splash / Loading Screen inspired by Image 2:
/// Soft sky-blue side aura, orbiting glossy mini app tiles, floating focus progress card,
/// lively animated Blue Dragon mascot, twinkling 4-point sparkles, and sleek blue bar.
class SplashLoader extends StatefulWidget {
  final StrivePalette palette;
  final String label;
  final Duration duration;
  final VoidCallback onDone;

  const SplashLoader({
    super.key,
    required this.palette,
    required this.onDone,
    this.label = 'Menyiapkan teman fokusmu...',
    this.duration = const Duration(milliseconds: 1350),
  });

  @override
  State<SplashLoader> createState() => _SplashLoaderState();
}

class _SplashLoaderState extends State<SplashLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;
  double _progress = 0.18;
  bool _fading = false;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    final ms = widget.duration.inMilliseconds;
    _timers.add(Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _progress = 0.58);
    }));
    _timers.add(Timer(Duration(milliseconds: (ms * 0.54).round()), () {
      if (mounted) setState(() => _progress = 0.94);
    }));
    _timers.add(Timer(Duration(milliseconds: (ms * 0.82).round()), () {
      if (mounted) {
        setState(() {
          _progress = 1.0;
          _fading = true;
        });
      }
    }));
    _timers.add(Timer(widget.duration, () {
      if (mounted) widget.onDone();
    }));
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return AnimatedOpacity(
      opacity: _fading ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.white,
        child: StriveAmbientBackdrop(
          palette: palette,
          child: Stack(
            children: [
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: Colors.white,
                  secondaryColor: palette.brand300,
                  dense: true,
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top slim animated sky-blue loading bar (exact Image 2 top-bar signature)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: palette.brand100,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              widthFactor: _progress,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [palette.brand500, palette.brand400],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Center Animated Scene: Floating tiles + Glossy mini card + Lively Blue Dragon
                      AnimatedBuilder(
                        animation: _enterCtrl,
                        builder: (context, child) {
                          final curve = Curves.easeOutBack.transform(_enterCtrl.value);
                          return Opacity(
                            opacity: _enterCtrl.value.clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.88 + 0.12 * curve,
                              child: child,
                            ),
                          );
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 4 Floating mini emblem tiles arcing gently above the mini card
                            SizedBox(
                              height: 62,
                              width: 240,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned(
                                    left: 14,
                                    top: 12,
                                    child: StriveFloat(
                                      distance: 5,
                                      phase: 0.0,
                                      child: _FloatingTile(
                                        angle: -0.16,
                                        child: const StriveIllustration(type: StriveArtType.books, size: 28),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 72,
                                    top: 0,
                                    child: StriveFloat(
                                      distance: 6,
                                      phase: 1.2,
                                      child: _FloatingTile(
                                        angle: -0.06,
                                        child: const StriveStreakLogo(state: 'active', size: 26, animated: true),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 72,
                                    top: 2,
                                    child: StriveFloat(
                                      distance: 5.5,
                                      phase: 2.4,
                                      child: _FloatingTile(
                                        angle: 0.08,
                                        child: const StriveIllustration(type: StriveArtType.trophy, size: 28),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 14,
                                    top: 12,
                                    child: StriveFloat(
                                      distance: 5,
                                      phase: 3.6,
                                      child: _FloatingTile(
                                        angle: 0.16,
                                        child: const StriveIllustration(type: StriveArtType.stopwatch, size: 28),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Floating translucent white Focus Pill Card (echoing Image 2 Slide 1)
                            StriveFloat(
                              distance: 3.5,
                              phase: 0.7,
                              child: Container(
                                width: 224,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: Colors.white, width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: palette.brand500.withValues(alpha: 0.12),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.asset(
                                        'assets/logo_striv.png',
                                        width: 34,
                                        height: 34,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Striv 2027',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: StriveColors.inkMuted,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'PTN & Kedinasan',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: StriveColors.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      width: 38,
                                      height: 38,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          TweenAnimationBuilder<double>(
                                            tween: Tween(begin: 0.1, end: _progress),
                                            duration: const Duration(milliseconds: 420),
                                            builder: (context, val, _) => CircularProgressIndicator(
                                              value: val,
                                              strokeWidth: 4,
                                              backgroundColor: palette.brand100,
                                              color: palette.brand500,
                                              strokeCap: StrokeCap.round,
                                            ),
                                          ),
                                          Text(
                                            '${(_progress * 100).round()}%',
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: StriveColors.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Lively animated Blue Dragon Mascot with soft ground shadow
                            const StriveMascot(mood: 'cheer', size: 118, animated: true),
                            const SizedBox(height: 6),
                            Container(
                              width: 72,
                              height: 10,
                              decoration: BoxDecoration(
                                color: palette.brand300.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom Brand Title + Smooth Status Label
                      Column(
                        children: [
                          const Text(
                            'Striv',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: StriveColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            child: Text(
                              widget.label,
                              key: ValueKey(widget.label),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingTile extends StatelessWidget {
  final Widget child;
  final double angle;

  const _FloatingTile({required this.child, required this.angle});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB).withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
