import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/strive_theme.dart';

class StriveNavTab {
  final String id;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const StriveNavTab(this.id, this.label, this.icon, this.activeIcon);
}

const List<StriveNavTab> kStriveNavTabs = [
  StriveNavTab('journey', 'Jalur', Icons.home_outlined, Icons.home_rounded),
  StriveNavTab('analytics', 'Grafik', Icons.bar_chart_outlined, Icons.bar_chart_rounded),
  StriveNavTab('log', 'Catat', Icons.edit_note_outlined, Icons.edit_note_rounded),
  StriveNavTab('syllabus', 'Materi', Icons.menu_book_outlined, Icons.menu_book_rounded),
  StriveNavTab('profile', 'Profil', Icons.person_outline_rounded, Icons.person_rounded),
];

/// Frosted-glass animated minimalist bottom dock with active indigo pill.
class CurvedBottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onChange;
  final StrivePalette palette;

  const CurvedBottomNav({
    super.key,
    required this.activeIndex,
    required this.onChange,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.86),
            border: Border(
              top: BorderSide(
                color: StriveColors.line.withValues(alpha: 0.9),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF221AB2).withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 66,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: List.generate(kStriveNavTabs.length, (i) {
                    final tab = kStriveNavTabs[i];
                    final active = i == activeIndex;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (!active) {
                            HapticFeedback.selectionClick();
                          }
                          onChange(i);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: active ? palette.brand50 : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: AnimatedScale(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutBack,
                                scale: active ? 1.08 : 0.96,
                                child: Icon(
                                  active ? tab.activeIcon : tab.icon,
                                  size: 22,
                                  color: active ? palette.brand600 : StriveColors.inkLight,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 180),
                              style: TextStyle(
                                fontFamily: StriveTheme.fontFamily,
                                fontSize: 11,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? palette.brand600 : StriveColors.inkLight,
                              ),
                              child: Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              width: active ? 16 : 0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: active ? palette.brand600 : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
