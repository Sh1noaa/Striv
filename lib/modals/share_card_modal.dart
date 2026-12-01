import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_primitives.dart';

/// Opens the Share Progress Card bottom sheet with high-DPI PNG capture and share.
Future<void> showShareCardModal(BuildContext context, StriveStore store) {
  return showStriveSheet<void>(
    context: context,
    title: 'Kartu Progres Striv',
    subtitle: 'Simpan atau bagikan ringkasan belajarmu',
    builder: (ctx) => _ShareCardContent(store: store),
  );
}

class _ShareCardContent extends StatefulWidget {
  final StriveStore store;

  const _ShareCardContent({required this.store});

  @override
  State<_ShareCardContent> createState() => _ShareCardContentState();
}

class _ShareCardContentState extends State<_ShareCardContent> {
  final GlobalKey _cardKey = GlobalKey();
  String _style = 'daily'; // 'daily' | 'wrapped'
  bool _busy = false;
  String? _statusMsg;

  Future<void> _captureAndShare() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMsg = null;
    });

    try {
      final boundary = _cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Kartu belum siap dirender.');
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Gagal mengekspor gambar PNG.');
      }

      final bytes = byteData.buffer.asUint8List();
      final today = DateHelper.todayStr();
      final file = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: 'striv-progres-$today.png',
      );

      final name = widget.store.profile?.name ?? 'Pejuang 2027';
      final lvl = AnalyticsEngine.levelInfo(widget.store.game.exp);
      final streak = widget.store.game.streak;

      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          text:
              'Kartu Progres Striv 2027 milik $name (Lv.${lvl.level} · Streak $streak hari). Fokus. Konsisten. Tembus 2027. #Striv2027',
          subject: 'Kartu Progres Striv 2027',
        ),
      );
      if (mounted) {
        setState(() => _statusMsg = 'Kartu PNG siap dibagikan.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _statusMsg =
              'Gagal membuka dialog bagikan. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final palette = store.palette;
    final profile = store.profile;
    final game = store.game;
    final lvl = AnalyticsEngine.levelInfo(game.exp);
    final boss = AnalyticsEngine.bossStats(
      profile: profile,
      tryouts: store.tryouts,
      samapta: store.samapta,
    );
    final totalMin = store.logs.fold<int>(0, (a, b) => a + b.minutes);
    final totalHours = ((totalMin / 60.0) * 10).round() / 10.0;

    final targetLines = <String>[];
    if (profile?.ptn1 != null) {
      targetLines.add(
        '${profile!.ptn1!.univShort} · ${profile.ptn1!.majorName}',
      );
    }
    if (profile?.kedinasan != null) {
      targetLines.add(
        '${profile!.kedinasan!.name} (SKD ${profile.kedinasan!.skdTarget})',
      );
    }
    final targetDisplay = targetLines.isNotEmpty
        ? targetLines.join(' · ')
        : 'Target PTN & Kedinasan 2027';

    final secondScoreLabel = boss.samapta.avg != null
        ? 'Rata-rata Samapta'
        : 'Rata-rata SKD';
    final secondScoreVal = boss.samapta.avg != null
        ? '${boss.samapta.avg}/100'
        : (boss.skd.avg != null ? '${boss.skd.avg}' : '-');

    // Monthly Wrapped metrics
    final thisMonth = DateHelper.monthKey(DateHelper.todayStr());
    final monthLogs = store.logs.where((l) => DateHelper.monthKey(l.date) == thisMonth).toList();
    final monthMin = monthLogs.fold<int>(0, (a, b) => a + b.minutes);
    final monthHours = ((monthMin / 60.0) * 10).round() / 10.0;
    final badges = AnalyticsEngine.evaluateBadges(
      profile: profile,
      game: game,
      logs: store.logs,
      tryouts: store.tryouts,
      samapta: store.samapta,
      syllabus: store.syllabus,
    );
    final unlockedBadges = badges.where((b) => b.unlocked).length;
    final utbkList = store.tryouts.where((t) => t.track == 'utbk').toList();
    String jumpLabel = 'Stabil';
    if (utbkList.length >= 2) {
      final sorted = [...utbkList]..sort((a, b) => a.date.compareTo(b.date));
      final firstAvg = AnalyticsEngine.tryoutTotal(sorted.first);
      final lastAvg = AnalyticsEngine.tryoutTotal(sorted.last);
      if (firstAvg != null && lastAvg != null) {
        final diff = (lastAvg - firstAvg).round();
        jumpLabel = diff >= 0 ? '+$diff poin' : '$diff poin';
      }
    }
    final persona = game.streak >= 14
        ? 'Pejuang Tak Terhentikan'
        : (monthMin >= 300 ? 'Mesin Fokus 2027' : 'Penjelajah Konsisten');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StriveSegmentTabs(
          palette: palette,
          value: _style,
          items: const [
            ('daily', 'Kartu Harian'),
            ('wrapped', 'Rapor Wrapped'),
          ],
          onChange: (v) => setState(() => _style = v),
        ),
        const SizedBox(height: 14),
        RepaintBoundary(
          key: _cardKey,
          child: _style == 'wrapped'
              ? _buildWrappedCard(
                  palette: palette,
                  name: profile?.name ?? 'Pejuang 2027',
                  monthLabel: DateHelper.monthLabel(thisMonth),
                  persona: persona,
                  monthHours: monthHours,
                  monthSessions: monthLogs.length,
                  longestStreak: game.longestStreak,
                  jumpLabel: jumpLabel,
                  unlockedBadges: unlockedBadges,
                  totalBadges: badges.length,
                  targetDisplay: targetDisplay,
                )
              : Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: StriveColors.line, width: 1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Dreamy Sky-Blue + Midnight Navy header gradient
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        palette.ctaDark,
                        palette.brand600,
                        palette.glowStart,
                      ],
                      stops: const [0.0, 0.64, 1.0],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kartu Progres Striv',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.glowStart,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile?.name ?? 'Pejuang 2027',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: palette.glowStart.withValues(alpha: 0.55),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                'Lv.${lvl.level} · ${lvl.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: palette.ctaDark.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: StriveMascot(
                            mood: 'star',
                            size: 60,
                            animated: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main KPI & Target Body
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ShareKpiTile(
                              label: 'Streak aktif',
                              value: '${game.streak} hari',
                              accent: StriveColors.orange,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ShareKpiTile(
                              label: 'Total belajar',
                              value: '$totalHours jam',
                              accent: palette.brand600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ShareKpiTile(
                              label: 'Rata-rata UTBK',
                              value: boss.utbk.avg != null
                                  ? '${boss.utbk.avg}'
                                  : '-',
                              accent: StriveColors.cobalt600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ShareKpiTile(
                              label: secondScoreLabel,
                              value: secondScoreVal,
                              accent: StriveColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: StriveColors.bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: StriveColors.line,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.track_changes_rounded,
                              size: 16,
                              color: palette.brand600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                targetDisplay,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: StriveColors.ink,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: StriveColors.line,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Dicatat ${DateHelper.todayStr()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Striv 2027',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: palette.brand600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_statusMsg != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: palette.brand50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.brand200),
            ),
            child: Text(
              _statusMsg!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: palette.brand700,
              ),
            ),
          ),
        ],
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.primary,
          size: StriveButtonSize.lg,
          fullWidth: true,
          onPressed: _busy ? null : _captureAndShare,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_busy)
                const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              else
                const Icon(Icons.share_rounded, size: 18),
              const SizedBox(width: 8),
              Text(_busy
                  ? 'Menyiapkan PNG...'
                  : (_style == 'wrapped' ? 'Bagikan Rapor Wrapped PNG' : 'Bagikan PNG')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWrappedCard({
    required StrivePalette palette,
    required String name,
    required String monthLabel,
    required String persona,
    required double monthHours,
    required int monthSessions,
    required int longestStreak,
    required String jumpLabel,
    required int unlockedBadges,
    required int totalBadges,
    required String targetDisplay,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.ctaDark,
            const Color(0xFF132652),
            palette.brand700,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STRIVE WRAPPED · ${monthLabel.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: palette.glowStart,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        persona,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: const Center(
                  child: StriveMascot(mood: 'fire', size: 54, animated: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _WrappedStatBox(
                  label: 'Fokus Bulan Ini',
                  value: '$monthHours jam',
                  sub: '$monthSessions sesi',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WrappedStatBox(
                  label: 'Rekor Streak',
                  value: '$longestStreak hari',
                  sub: 'Konsisten',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _WrappedStatBox(
                  label: 'Lonjakan TryOut',
                  value: jumpLabel,
                  sub: 'Tren UTBK',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WrappedStatBox(
                  label: 'Lencana',
                  value: '$unlockedBadges/$totalBadges',
                  sub: 'Terbuka',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Text(
              'Target 2027: $targetDisplay',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Fokus. Konsisten. Tembus 2027.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.glowStart,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.asset(
                  'assets/logo_striv.png',
                  width: 18,
                  height: 18,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Striv App',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WrappedStatBox extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _WrappedStatBox({
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sub,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.68),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _ShareKpiTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: StriveColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StriveColors.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
