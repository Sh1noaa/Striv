import 'package:flutter/material.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import 'strive_mascot.dart';
import 'strive_motion.dart';
import 'strive_streak_logo.dart';

/// Airy Sky-Companion Top HUD matching Image 1's clean greeting/brand & floating pill badges.
class TopHud extends StatelessWidget {
  final StriveStore store;
  final VoidCallback onOpenShop;
  final VoidCallback onOpenProfile;

  const TopHud({
    super.key,
    required this.store,
    required this.onOpenShop,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final profile = store.profile;
    final game = store.game;
    final palette = store.palette;
    final both = (profile?.hasPtn ?? false) && (profile?.hasKedinasan ?? false);
    final lvl = AnalyticsEngine.levelInfo(game.exp);

    final today = DateHelper.todayStr();
    final yesterday = DateHelper.addDays(today, -1);
    final frozenRecently = game.freezeLog.contains(yesterday) && game.lastActiveDate != today;
    final streakState = game.streak == 0 ? 'idle' : (frozenRecently ? 'frozen' : 'active');

    void cycleView() {
      if (!both) return;
      const order = ['combined', 'ptn', 'kedinasan'];
      final idx = order.indexOf(game.viewMode);
      store.setViewMode(order[(idx + 1) % order.length]);
    }

    final viewLabel = game.viewMode == 'ptn'
        ? 'PTN'
        : (game.viewMode == 'kedinasan' ? 'Kedinasan' : 'Strive');

    return Container(
      color: StriveColors.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Left: Mini Blue Dragon + Track/Brand switcher
                Flexible(
                  child: StriveBouncyTap(
                    onTap: both ? cycleView : null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StriveMascot(mood: 'happy', size: 28, animated: false),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            viewLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: StriveColors.ink,
                            ),
                          ),
                        ),
                        if (both) ...[
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: StriveColors.inkMuted),
                        ],
                      ],
                    ),
                  ),
                ),

                // Right: Floating white companion pill chips matching Image 1 top-right
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StriveBouncyTap(
                      onTap: onOpenShop,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StriveColors.line),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E3A8A).withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StriveStreakLogo(state: streakState, size: 18, animated: true),
                            const SizedBox(width: 4),
                            Text(
                              '${game.streak}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: StriveColors.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.monetization_on_rounded, size: 15, color: StriveColors.gold),
                            const SizedBox(width: 3),
                            Text(
                              '${game.coins}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: StriveColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StriveBouncyTap(
                      onTap: onOpenProfile,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: palette.brand50,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Lv.${lvl.level}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.brand700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
