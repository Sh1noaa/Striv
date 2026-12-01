import 'package:flutter/material.dart';
import '../data/strive_datasets.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_primitives.dart';
import '../widgets/strive_streak_logo.dart';

/// Opens the Strive Streak Status & Theme/Freeze Shop bottom sheet.
Future<void> showShopModal(BuildContext context, StriveStore store) {
  return showStriveSheet<void>(
    context: context,
    title: 'Streak & Tema',
    subtitle: 'Jaga konsistensi harian dan pilih warna tampilan',
    builder: (ctx) => _ShopModalContent(store: store),
  );
}

class _ShopModalContent extends StatefulWidget {
  final StriveStore store;

  const _ShopModalContent({required this.store});

  @override
  State<_ShopModalContent> createState() => _ShopModalContentState();
}

class _ShopModalContentState extends State<_ShopModalContent> {
  String? _previewState; // null = real state, 'active' | 'frozen'

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final game = store.game;
        final palette = store.palette;
        final today = DateHelper.todayStr();

        final activeDates = store.logs.map((l) => l.date).toSet();
        final frozenDates = game.freezeLog.toSet();

        final week = List.generate(7, (i) {
          final d = DateHelper.addDays(today, i - 6);
          final dt = DateHelper.parse(d);
          final label = DateHelper.daysShort[dt.weekday % 7];
          return (
            date: d,
            label: label,
            active: activeDates.contains(d),
            frozen: frozenDates.contains(d),
            isToday: d == today,
          );
        });

        final yesterday = DateHelper.addDays(today, -1);
        final realState = game.streak == 0
            ? 'idle'
            : (frozenDates.contains(yesterday) && !activeDates.contains(today))
                ? 'frozen'
                : 'active';
        final shownState =
            _previewState ?? (realState == 'idle' ? 'active' : realState);
        final isFrozenPreview = shownState == 'frozen';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact Streak Status Card
            StriveCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: isFrozenPreview
                              ? StriveColors.iceBg
                              : StriveColors.orangeSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: StriveStreakLogo(
                            state: shownState,
                            size: 62,
                            animated: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${game.streak}',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
                                    color: isFrozenPreview
                                        ? StriveColors.iceInk
                                        : StriveColors.orange,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'hari',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: StriveColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isFrozenPreview
                                  ? 'Mode Beku · Terlindungi Freeze'
                                  : 'Streak aktif menyala',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: StriveColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rekor ${game.longestStreak} hari · ${game.coins} Koin',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StriveSegmentTabs(
                    palette: palette,
                    value: isFrozenPreview ? 'frozen' : 'active',
                    items: const [
                      ('active', 'Aktif'),
                      ('frozen', 'Beku'),
                    ],
                    onChange: (v) => setState(() => _previewState = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Clean 7-day circle strip
            StriveCard(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              child: Row(
                children: week.map((d) {
                  final bg = d.active
                      ? StriveColors.orange
                      : d.frozen
                          ? StriveColors.iceBg
                          : StriveColors.well;
                  return Expanded(
                    child: Column(
                      children: [
                        Text(
                          d.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: d.isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: d.isToday
                                ? palette.brand600
                                : StriveColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: bg,
                            shape: BoxShape.circle,
                            border: d.frozen
                                ? Border.all(
                                    color: StriveColors.iceBorder,
                                    width: 1.2,
                                  )
                                : (!d.active && d.isToday)
                                    ? Border.all(
                                        color: palette.brand300,
                                        width: 1.4,
                                      )
                                    : null,
                          ),
                          child: Center(
                            child: d.frozen
                                ? const Icon(
                                    Icons.ac_unit_rounded,
                                    size: 14,
                                    color: StriveColors.iceInk,
                                  )
                                : d.active
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : null,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Minimal Streak Freeze Row
            StriveCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: StriveColors.iceBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: StriveStreakLogo(
                        state: 'frozen',
                        size: 28,
                        animated: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Streak Freeze (${game.freezes}/${StriveDatasets.maxFreezes})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: StriveColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Lindungi streak jika terlewat 1 hari',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: StriveColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  StriveButton(
                    palette: palette,
                    variant: StriveButtonVariant.primary,
                    size: StriveButtonSize.sm,
                    onPressed: (game.freezes >= StriveDatasets.maxFreezes ||
                            game.coins < StriveDatasets.freezePrice)
                        ? null
                        : store.buyFreeze,
                    child: Text('${StriveDatasets.freezePrice} Koin'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 5-theme palette list header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tema warna',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: StriveColors.ink,
                  ),
                ),
                StriveStatusPill(
                  label: '${game.coins} Koin',
                  tone: 'gold',
                  icon: 'coins',
                  palette: palette,
                ),
              ],
            ),
            const SizedBox(height: 10),

            ...StriveColors.palettes.map((p) {
              final owned = game.themesOwned.contains(p.id);
              final active = game.theme == p.id;
              final canBuy = !owned && game.coins >= p.price;
              final tappable = !active && (owned || canBuy);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: tappable ? () => store.buyOrSelectTheme(p.id) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: active ? palette.brand50 : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: active ? palette.brand200 : StriveColors.line,
                        width: active ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.brand500,
                            border: Border.all(
                              color: p.brand200,
                              width: 2.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: StriveColors.ink,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                active
                                    ? 'Sedang digunakan'
                                    : owned
                                        ? 'Siap dipakai'
                                        : 'Buka dengan ${p.price} Koin',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: StriveColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (owned)
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: active
                                    ? palette.brand500
                                    : const Color(0xFFD1D5DB),
                                width: active ? 6.5 : 1.6,
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: canBuy
                                  ? palette.brand50
                                  : StriveColors.well,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: canBuy
                                      ? palette.brand700
                                      : StriveColors.inkLight,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${p.price}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: canBuy
                                        ? palette.brand700
                                        : StriveColors.inkLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
