import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/strive_datasets.dart';
import '../modals/pauli_drill_modal.dart';
import '../modals/prodi_recommender_modal.dart';
import '../modals/session_modal.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

const List<double> _kPathOffsets = [0, -34, -44, -18, 28, 40, 12];
const List<int> _kDayOrder = [1, 2, 3, 4, 5, 6, 0]; // Sen..Min

class _DailyQuest {
  final String id;
  final String title;
  final int cur;
  final int goal;
  final int exp;
  final int coins;
  final bool done;
  final bool claimed;
  final StriveArtType art;
  final Color tileBg;

  const _DailyQuest({
    required this.id,
    required this.title,
    required this.cur,
    required this.goal,
    required this.exp,
    required this.coins,
    required this.done,
    required this.claimed,
    required this.art,
    required this.tileBg,
  });
}

class _PathNode {
  final String id;
  final bool isChest;
  final String title;
  final String desc;
  final bool done;
  final String progress;
  final bool unlockReady;
  final bool claimed;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _PathNode({
    required this.id,
    required this.isChest,
    required this.title,
    required this.desc,
    this.done = false,
    this.progress = '',
    this.unlockReady = false,
    this.claimed = false,
    this.actionLabel,
    this.onAction,
  });
}

class JourneyTab extends StatefulWidget {
  final StriveStore store;
  final void Function(int tabIndex, {String? logSubTab}) onNavigateTab;

  const JourneyTab({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  @override
  State<JourneyTab> createState() => _JourneyTabState();
}

class _JourneyTabState extends State<JourneyTab> {
  late String _calMonth;
  late int _selectedDay;
  bool _plannerExpanded = false;

  @override
  void initState() {
    super.initState();
    final today = DateHelper.todayStr();
    _calMonth = DateHelper.monthKey(today);
    _selectedDay = DateTime.now().weekday % 7;
  }

  void _openSession({String? track, String? subtest}) {
    showSessionModal(
      context,
      widget.store,
      initialTrack: track,
      initialSubtest: subtest,
    );
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  String _targetLine(UserProfile? profile, bool showPtn, bool showKed) {
    final ptn1 = profile?.ptn1;
    final ked = profile?.kedinasan;
    if (showPtn && showKed && ptn1 != null && ked != null) {
      return '${ptn1.univShort} · ${ked.name}';
    }
    if (showPtn && ptn1 != null) {
      return '${ptn1.majorName} · ${ptn1.univShort}';
    }
    if (showKed && ked != null) {
      return ked.name;
    }
    return 'Persiapan Seleksi 2027';
  }

  int _computeConsistencyPct(String today) {
    final store = widget.store;
    final from7 = DateHelper.addDays(today, -6);
    final activeSet = <String>{};
    for (final l in store.logs) {
      if (l.date.compareTo(from7) >= 0 && l.date.compareTo(today) <= 0) {
        activeSet.add(l.date);
      }
    }
    for (final d in store.game.freezeLog) {
      if (d.compareTo(from7) >= 0 && d.compareTo(today) <= 0) {
        activeSet.add(d);
      }
    }
    final activeCount = math.max(activeSet.length, math.min(7, store.game.streak));
    return ((activeCount / 7.0) * 100).round().clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final profile = store.profile;
    final game = store.game;
    final palette = store.palette;
    final today = DateHelper.todayStr();
    final todayDow = DateTime.now().weekday % 7;
    final lvl = AnalyticsEngine.levelInfo(game.exp);

    final boss = AnalyticsEngine.bossStats(
      profile: profile,
      tryouts: store.tryouts,
      samapta: store.samapta,
    );

    final todayLogs = store.logs.where((l) => l.date == today).toList();
    final todayMinutes = todayLogs.fold<int>(0, (acc, l) => acc + l.minutes);
    final todayPhysMinutes = todayLogs
        .where((l) => l.type == 'physical' || l.track == 'samapta')
        .fold<int>(0, (acc, l) => acc + l.minutes);

    final hasPtn = profile?.hasPtn ?? true;
    final hasKed = profile?.hasKedinasan ?? false;
    final showPtn = hasPtn && game.viewMode != 'kedinasan';
    final showKed = hasKed && game.viewMode != 'ptn';

    final isKedPrimary = game.viewMode == 'kedinasan' || (!hasPtn && hasKed);
    final examDate = isKedPrimary
        ? (profile?.examDates['kedinasan'] ?? '2027-07-12')
        : (profile?.examDates['utbk'] ?? '2027-04-21');
    final daysLeft = math.max(0, DateHelper.countdown(examDate));

    final claimedToday = game.claimedQuests[today] ?? const <String>[];
    final dailyGoal = math.max(30, game.dailyGoal);
    final dailyPct = ((todayMinutes / dailyGoal) * 100).round().clamp(0, 100);
    final consistencyPct = _computeConsistencyPct(today);

    final quests = <_DailyQuest>[
      _DailyQuest(
        id: 'q-study',
        title: 'Sesi fokus 25 menit',
        cur: math.min(25, todayMinutes),
        goal: 25,
        exp: 20,
        coins: 10,
        done: todayMinutes >= 25,
        claimed: claimedToday.contains('q-study'),
        art: StriveArtType.stopwatch,
        tileBg: palette.brand50,
      ),
      _DailyQuest(
        id: 'q-review',
        title: 'Update 1 topik materi',
        cur: math.min(1, store.todaySyllabusHits),
        goal: 1,
        exp: 15,
        coins: 8,
        done: store.todaySyllabusHits >= 1,
        claimed: claimedToday.contains('q-review'),
        art: StriveArtType.books,
        tileBg: StriveColors.emeraldSoft,
      ),
      if (hasKed)
        _DailyQuest(
          id: 'q-phys',
          title: 'Latihan fisik 10 menit',
          cur: math.min(10, todayPhysMinutes),
          goal: 10,
          exp: 25,
          coins: 12,
          done: todayPhysMinutes >= 10,
          claimed: claimedToday.contains('q-phys'),
          art: StriveArtType.chest,
          tileBg: StriveColors.orangeSoft,
        )
      else
        _DailyQuest(
          id: 'q-goal',
          title: 'Target harian $dailyGoal menit',
          cur: math.min(dailyGoal, todayMinutes),
          goal: dailyGoal,
          exp: 25,
          coins: 12,
          done: todayMinutes >= dailyGoal,
          claimed: claimedToday.contains('q-goal'),
          art: StriveArtType.chest,
          tileBg: StriveColors.goldSoft,
        ),
    ];

    final greenTopics = store.syllabus.values.where((v) => v == 'green').length;
    final totalSessions = store.logs.length;
    final totalTryouts = store.tryouts.length + store.samapta.length;
    final anyTargetReached =
        boss.utbk.defeated || boss.skd.defeated || boss.samapta.defeated;

    final nodes = <_PathNode>[
      _PathNode(
        id: 'm1',
        isChest: false,
        title: 'Pondasi Kebiasaan',
        desc: 'Selesaikan minimal 3 sesi belajar atau latihan fisik.',
        done: totalSessions >= 3,
        progress: '${math.min(3, totalSessions)}/3 sesi',
        actionLabel: 'Mulai Sesi',
        onAction: () => _openSession(),
      ),
      _PathNode(
        id: 'm2',
        isChest: false,
        title: 'Materi Dasar',
        desc: 'Tandai minimal 5 topik silabus menjadi status Siap.',
        done: greenTopics >= 5,
        progress: '${math.min(5, greenTopics)}/5 topik',
        actionLabel: 'Buka Materi',
        onAction: () => widget.onNavigateTab(3),
      ),
      _PathNode(
        id: 'chest-1',
        isChest: true,
        title: 'Peti Hadiah 1',
        desc: 'Bonus +25 EXP dan +20 Koin setelah 3 sesi dan 5 topik siap.',
        unlockReady: totalSessions >= 3 && greenTopics >= 5,
        claimed: game.claimedChests.contains('chest-1'),
      ),
      _PathNode(
        id: 'm3',
        isChest: false,
        title: 'Uji Kemampuan',
        desc: 'Catat minimal 2 TryOut atau tes Samapta untuk melihat tren.',
        done: totalTryouts >= 2,
        progress: '${math.min(2, totalTryouts)}/2 tes',
        actionLabel: 'Catat Skor',
        onAction: () => widget.onNavigateTab(2),
      ),
      _PathNode(
        id: 'm4',
        isChest: false,
        title: 'Konsistensi 7 Hari',
        desc: 'Pertahankan streak belajar aktif selama 7 hari beruntun.',
        done: game.longestStreak >= 7,
        progress: '${math.min(7, game.longestStreak)}/7 hari',
        actionLabel: 'Mulai Sesi',
        onAction: () => _openSession(),
      ),
      _PathNode(
        id: 'chest-2',
        isChest: true,
        title: 'Peti Hadiah 2',
        desc: 'Bonus +25 EXP dan +20 Koin setelah 2 tes tercatat dan streak 7 hari.',
        unlockReady: totalTryouts >= 2 && game.longestStreak >= 7,
        claimed: game.claimedChests.contains('chest-2'),
      ),
      _PathNode(
        id: 'm5',
        isChest: false,
        title: 'Siap Seleksi 2027',
        desc: 'Capai target skor rata-rata UTBK, SKD, atau Samapta.',
        done: anyTargetReached,
        progress: anyTargetReached ? 'Tercapai' : 'Berjalan',
        actionLabel: 'Lihat Grafik',
        onAction: () => widget.onNavigateTab(1),
      ),
    ];

    final activeMilestoneId = nodes
        .firstWhere((n) => !n.isChest && !n.done, orElse: () => nodes.last)
        .id;

    final speechText = game.streak >= 3
        ? 'Streak ${game.streak} hari aktif!\nLanjutkan ritmemu!'
        : (todayMinutes >= dailyGoal
              ? 'Target harian tercapai!\nPertahankan fokusmu!'
              : 'Siap fokus hari ini?\nYuk atur timernya!');

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 108),
      children: [
        // Section 1: Top Greeting Header
        StriveEntrance(
          delay: Duration.zero,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeGreeting(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: StriveColors.midnight,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${DateHelper.formatHuman(today)} · ${_targetLine(profile, showPtn, showKed)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: StriveColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.brand100, width: 1.1),
                  boxShadow: [
                    BoxShadow(
                      color: palette.brand600.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: palette.brand600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'H-$daysLeft',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: palette.brand600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Section 2: Dreamy Sunlit Companion Stage
        StriveEntrance(
          delay: const Duration(milliseconds: 60),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: palette.brand600.withValues(alpha: 0.11),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: StriveSunlitStage(
              palette: palette,
              borderRadius: 28,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                child: Column(
                  children: [
                    // Top bar inside sunlit stage: Companion name + edit tap, Rank & EXP% pill (no Lv duplication)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: StriveBouncyTap(
                            onTap: () => widget.onNavigateTab(4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    profile?.name ?? 'Striv',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                      color: StriveColors.midnight,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    size: 12,
                                    color: StriveColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.84),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.96),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    value: (lvl.pct / 100.0).clamp(0.06, 1.0),
                                    strokeWidth: 2.4,
                                    backgroundColor: palette.brand100,
                                    color: palette.brand600,
                                    strokeCap: StrokeCap.round,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${lvl.title} · ${lvl.pct}%',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.brand700,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Floating speech bubble with downward pointer triangle
                    StriveFloat(
                      distance: 3.0,
                      phase: 0.4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.brand600.withValues(alpha: 0.10),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Text(
                              speechText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                                color: StriveColors.midnight,
                              ),
                            ),
                          ),
                          CustomPaint(
                            size: const Size(14, 7),
                            painter: _BubblePointerPainter(
                              color: Colors.white.withValues(alpha: 0.96),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Animated Blue Dragon Mascot floating over snow horizon
                    StriveMascot(
                      mood: game.streak >= 3 ? 'cheer' : 'happy',
                      size: 112,
                      animated: true,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 68,
                      height: 9,
                      decoration: BoxDecoration(
                        color: palette.brand400.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Two crisp white floating stat cards with animated progress rings
                    Row(
                      children: [
                        Expanded(
                          child: _StageStatCard(
                            icon: Icons.track_changes_rounded,
                            iconBg: StriveColors.emeraldSoft,
                            iconColor: StriveColors.emerald,
                            label: 'Target Harian',
                            numericValue: dailyPct.toDouble(),
                            progress: dailyPct / 100.0,
                            sub: '$todayMinutes/$dailyGoal mnt',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StageStatCard(
                            icon: Icons.favorite_rounded,
                            iconBg: StriveColors.redSoft,
                            iconColor: const Color(0xFFF43F5E),
                            label: 'Konsistensi',
                            numericValue: consistencyPct.toDouble(),
                            progress: consistencyPct / 100.0,
                            sub: '${game.streak} hari',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _WeeklyStreakStrip(
                      store: store,
                      palette: palette,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Section 3: Deep Midnight Navy CTA + Caption
        StriveEntrance(
          delay: const Duration(milliseconds: 120),
          child: Column(
            children: [
              StriveButton(
                onPressed: () => _openSession(),
                palette: palette,
                variant: StriveButtonVariant.primary,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Mulai sesi fokus'),
              ),
              const SizedBox(height: 8),
              const Text(
                '25 menit · bisa disesuaikan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: StriveColors.inkLight,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StriveBouncyTap(
                      onTap: () => showPauliDrillModal(context, store),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: StriveColors.line),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: palette.brand50,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                Icons.bolt_rounded,
                                size: 20,
                                color: palette.brand600,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Micro-Drill 60d',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: StriveColors.ink,
                                    ),
                                  ),
                                  Text(
                                    'Pauli · Hitung',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StriveBouncyTap(
                      onTap: () => showProdiRecommenderModal(
                        context,
                        store,
                        initialMode:
                            (!showPtn && showKed) ? 'kedinasan' : 'ptn',
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: StriveColors.line),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: StriveColors.emeraldSoft,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 19,
                                color: StriveColors.emeraldInk,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cek Prodi Aman',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: StriveColors.ink,
                                    ),
                                  ),
                                  Text(
                                    '9.179 prodi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section 4: Fokus hari ini Card
        StriveEntrance(
          delay: const Duration(milliseconds: 180),
          child: _buildMissionsSection(quests, palette),
        ),
        const SizedBox(height: 18),

        // Section 5: Compact Target Skor Card
        StriveEntrance(
          delay: const Duration(milliseconds: 240),
          child: _buildScoreTargetsCard(
            palette: palette,
            boss: boss,
            showPtn: showPtn,
            showKed: showKed,
          ),
        ),
        const SizedBox(height: 22),

        // Section 6: Animated Jalur Belajar Winding Path + Expandable Schedule Card
        StriveEntrance(
          delay: const Duration(milliseconds: 280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLearningPath(
                palette: palette,
                nodes: nodes,
                activeMilestoneId: activeMilestoneId,
              ),
              const SizedBox(height: 18),
              _buildExpandableScheduleCard(
                palette: palette,
                today: today,
                todayDow: todayDow,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMissionsSection(List<_DailyQuest> quests, StrivePalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Fokus hari ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                    color: StriveColors.midnight,
                  ),
                ),
              ),
              StriveBouncyTap(
                onTap: () => widget.onNavigateTab(1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.brand600,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: palette.brand600,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        StriveCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: quests.asMap().entries.map((entry) {
              final idx = entry.key;
              final q = entry.value;
              final pct = (q.cur / math.max(1, q.goal)) * 100.0;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: idx < quests.length - 1 ? 14 : 0,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: q.tileBg,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: StriveIllustration(type: q.art, size: 28),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  q.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: StriveColors.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (q.claimed)
                                StriveStatusPill(
                                  label: 'Selesai',
                                  tone: 'brand',
                                  palette: palette,
                                )
                              else if (q.done)
                                StriveBouncyTap(
                                  onTap: () {
                                    HapticFeedback.mediumImpact();
                                    widget.store.claimQuest(q.id, q.exp, q.coins);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          palette.brand500,
                                          palette.brand600,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: palette.brand500
                                              .withValues(alpha: 0.25),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      'Klaim',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  '${q.cur}/${q.goal}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: StriveColors.inkMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          StriveProgressBar(
                            value: pct,
                            color: 'brand',
                            height: 6,
                            palette: palette,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildScoreTargetsCard({
    required StrivePalette palette,
    required ({BossMetric utbk, BossMetric skd, BossMetric samapta}) boss,
    required bool showPtn,
    required bool showKed,
  }) {
    final rows =
        <
          ({
            String label,
            BossMetric metric,
            String subTab,
            String color,
            StriveArtType art,
          })
        >[
          if (showPtn)
            (
              label: 'UTBK',
              metric: boss.utbk,
              subTab: 'utbk',
              color: 'brand',
              art: StriveArtType.target,
            ),
          if (showKed) ...[
            (
              label: 'SKD',
              metric: boss.skd,
              subTab: 'skd',
              color: 'blue',
              art: StriveArtType.shield,
            ),
            (
              label: 'Samapta',
              metric: boss.samapta,
              subTab: 'samapta',
              color: 'orange',
              art: StriveArtType.stopwatch,
            ),
          ],
        ];

    return StriveCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              StriveIllustration(type: StriveArtType.trophy, size: 26),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Target Skor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: StriveColors.midnight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...rows.asMap().entries.map((entry) {
            final idx = entry.key;
            final r = entry.value;
            final avg = r.metric.avg;
            final target = r.metric.target;
            final pct = avg == null
                ? 0.0
                : ((avg / math.max(1.0, target)) * 100).clamp(0.0, 100.0);
            final scoreText = avg == null
                ? '- / ${target.round()}'
                : '${avg.round()} / ${target.round()}';

            return Padding(
              padding: EdgeInsets.only(bottom: idx < rows.length - 1 ? 13 : 0),
              child: StriveBouncyTap(
                scaleDown: 0.985,
                onTap: () => widget.onNavigateTab(2, logSubTab: r.subTab),
                child: Column(
                  children: [
                    Row(
                      children: [
                        StriveIllustration(type: r.art, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: StriveColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          scoreText,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: r.metric.defeated
                                ? palette.brand600
                                : StriveColors.inkMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 17,
                          color: StriveColors.inkLight,
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    StriveProgressBar(
                      value: pct,
                      color: r.metric.defeated ? 'brand' : r.color,
                      height: 6,
                      palette: palette,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLearningPath({
    required StrivePalette palette,
    required List<_PathNode> nodes,
    required String activeMilestoneId,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2),
          child: Text(
            'Jalur Belajar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
              color: StriveColors.midnight,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(nodes.length, (i) {
          final node = nodes[i];
          final offset = _kPathOffsets[i % _kPathOffsets.length];
          final isActive = !node.isChest && node.id == activeMilestoneId;

          Color bg;
          Color border;
          Color iconColor;
          IconData icon;

          if (node.isChest) {
            if (node.claimed) {
              bg = StriveColors.well;
              border = StriveColors.line;
              iconColor = StriveColors.inkLight;
              icon = Icons.check_rounded;
            } else if (node.unlockReady) {
              bg = StriveColors.goldSoft;
              border = StriveColors.gold;
              iconColor = StriveColors.goldDark;
              icon = Icons.card_giftcard_rounded;
            } else {
              bg = Colors.white;
              border = StriveColors.line;
              iconColor = StriveColors.inkLight;
              icon = Icons.card_giftcard_rounded;
            }
          } else if (node.done) {
            bg = palette.brand500;
            border = palette.brand500;
            iconColor = Colors.white;
            icon = Icons.check_rounded;
          } else if (isActive) {
            bg = palette.brand500;
            border = palette.brand600;
            iconColor = Colors.white;
            icon = Icons.play_arrow_rounded;
          } else {
            bg = Colors.white;
            border = StriveColors.line;
            iconColor = StriveColors.inkLight;
            icon = Icons.lock_outline_rounded;
          }

          final nodeCircle = Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(color: border, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: (isActive ? palette.brand500 : const Color(0xFF1E3A8A))
                      .withValues(alpha: isActive ? 0.24 : 0.06),
                  blurRadius: isActive ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 24, color: iconColor),
          );

          return Padding(
            padding: EdgeInsets.only(bottom: i < nodes.length - 1 ? 18 : 0),
            child: Transform.translate(
              offset: Offset(offset, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isActive) ...[
                    const StriveMascot(
                      mood: 'cheer',
                      size: 50,
                      animated: true,
                    ),
                    const SizedBox(width: 10),
                  ],
                  StriveBouncyTap(
                    onTap: () => _openNodeSheet(node, palette),
                    child: Column(
                      children: [
                        if (isActive)
                          _PulsingHalo(
                            color: palette.brand300,
                            child: nodeCircle,
                          )
                        else
                          SizedBox(
                            width: 58,
                            height: 58,
                            child: Center(child: nodeCircle),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          node.title,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isActive || node.done
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isActive || node.done
                                ? StriveColors.ink
                                : StriveColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _openNodeSheet(_PathNode node, StrivePalette palette) {
    showStriveSheet(
      context: context,
      title: node.title,
      subtitle: node.isChest ? 'Bonus Jalur Belajar' : node.progress,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: node.isChest
                ? const StriveIllustration(type: StriveArtType.chest, size: 64)
                : StriveMascot(
                    mood: node.done ? 'star' : 'happy',
                    size: 70,
                    animated: true,
                  ),
          ),
          const SizedBox(height: 14),
          Text(
            node.desc,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          if (node.isChest)
            StriveButton(
              onPressed: (!node.claimed && node.unlockReady)
                  ? () {
                      widget.store.claimChest(node.id);
                      Navigator.of(ctx).pop();
                    }
                  : null,
              palette: palette,
              size: StriveButtonSize.lg,
              fullWidth: true,
              child: Text(
                node.claimed
                    ? 'Sudah Diklaim'
                    : (node.unlockReady
                          ? 'Buka Peti (+25 EXP)'
                          : 'Belum Terbuka'),
              ),
            )
          else if (node.actionLabel != null && node.onAction != null)
            StriveButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                node.onAction!.call();
              },
              palette: palette,
              size: StriveButtonSize.lg,
              fullWidth: true,
              child: Text(node.actionLabel!),
            ),
        ],
      ),
    );
  }

  Widget _buildExpandableScheduleCard({
    required StrivePalette palette,
    required String today,
    required int todayDow,
  }) {
    final store = widget.store;
    final dayItems = store.planner.where((p) => p.day == _selectedDay).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    final totalSchedules = store.planner.length;

    return StriveCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => setState(() => _plannerExpanded = !_plannerExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  const StriveIllustration(
                    type: StriveArtType.stopwatch,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Jadwal & Aktivitas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: StriveColors.midnight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StriveStatusPill(
                    label: '$totalSchedules jadwal',
                    tone: 'slate',
                    palette: palette,
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _plannerExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                const Divider(height: 1, color: StriveColors.line),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 7-day strip
                      Row(
                        children: _kDayOrder.map((d) {
                          final selected = d == _selectedDay;
                          final isToday = d == todayDow;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedDay = d),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.brand500
                                      : (isToday
                                            ? palette.brand50
                                            : StriveColors.well),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Center(
                                  child: Text(
                                    DateHelper.daysShort[d],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : (isToday
                                                ? palette.brand700
                                                : StriveColors.inkMuted),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      if (dayItems.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Center(
                            child: Text(
                              'Belum ada jadwal di hari ini.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                          ),
                        )
                      else
                        ...dayItems.map((it) {
                          final doneToday = it.doneDates.contains(today);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => store.togglePlanDone(it.id),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: doneToday
                                          ? palette.brand500
                                          : Colors.white,
                                      border: Border.all(
                                        color: doneToday
                                            ? palette.brand500
                                            : const Color(0xFFD1D5DB),
                                        width: 1.6,
                                      ),
                                    ),
                                    child: doneToday
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${it.time} · ${it.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      decoration: doneToday
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: doneToday
                                          ? StriveColors.inkLight
                                          : StriveColors.ink,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => store.deletePlanItem(it.id),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: StriveColors.inkLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      const SizedBox(height: 6),
                      StriveButton(
                        onPressed: () => _openAddPlanSheet(palette),
                        palette: palette,
                        variant: StriveButtonVariant.soft,
                        size: StriveButtonSize.sm,
                        fullWidth: true,
                        child: const Text('+ Tambah Jadwal'),
                      ),
                      const SizedBox(height: 18),
                      const Divider(height: 1, color: StriveColors.line),
                      const SizedBox(height: 16),
                      _buildCompactHeatmap(palette),
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState: _plannerExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 240),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }

  Widget _buildCompactHeatmap(StrivePalette palette) {
    final store = widget.store;
    final daysCount = DateHelper.daysInMonth(_calMonth);
    final minutesByDay = <int, int>{};
    for (final l in store.logs) {
      if (DateHelper.monthKey(l.date) == _calMonth) {
        final d = DateHelper.parse(l.date).day;
        minutesByDay[d] = (minutesByDay[d] ?? 0) + l.minutes;
      }
    }

    Color cellColor(int mins) {
      if (mins <= 0) return StriveColors.well;
      if (mins < 30) return palette.brand100;
      if (mins < 75) return palette.brand300;
      return palette.brand500;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Aktivitas · ${DateHelper.monthLabel(_calMonth)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: StriveColors.ink,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => setState(
                    () => _calMonth = DateHelper.shiftMonth(_calMonth, -1),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(
                    () => _calMonth = DateHelper.shiftMonth(_calMonth, 1),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: List.generate(daysCount, (idx) {
            final day = idx + 1;
            final mins = minutesByDay[day] ?? 0;
            return Tooltip(
              message: '$day ${DateHelper.monthLabel(_calMonth)}: $mins mnt',
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: cellColor(mins),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: mins >= 75 ? Colors.white : StriveColors.inkMuted,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  void _openAddPlanSheet(StrivePalette palette) {
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '19:30');
    final tracks = StriveDatasets.visibleTracks(
      widget.store.profile,
      widget.store.game.viewMode,
    );
    var track = tracks.isNotEmpty ? tracks.first : 'utbk';

    showStriveSheet(
      context: context,
      title: 'Tambah Jadwal',
      subtitle: 'Hari ${DateHelper.daysShort[_selectedDay]}',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StriveInputField(
              palette: palette,
              label: 'Kegiatan',
              placeholder: 'Contoh: Latihan Penalaran Kuantitatif',
              controller: titleCtrl,
            ),
            const SizedBox(height: 12),
            StriveInputField(
              palette: palette,
              label: 'Jam',
              placeholder: '19:30',
              controller: timeCtrl,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tracks.map((t) {
                final active = t == track;
                return GestureDetector(
                  onTap: () => setModal(() => track = t),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? palette.brand50 : StriveColors.well,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? palette.brand700
                            : StriveColors.inkMuted,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            StriveButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.store.addPlanItem(
                  day: _selectedDay,
                  time: timeCtrl.text.trim().isEmpty
                      ? '19:30'
                      : timeCtrl.text.trim(),
                  title: titleCtrl.text.trim(),
                  track: track,
                );
                Navigator.of(ctx).pop();
              },
              palette: palette,
              size: StriveButtonSize.lg,
              fullWidth: true,
              child: const Text('Simpan Jadwal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final double numericValue;
  final double progress;
  final String sub;

  const _StageStatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.numericValue,
    required this.progress,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    final safePct = progress.clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF221AB2).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            height: 38,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: safePct),
                  duration: const Duration(milliseconds: 620),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, _) => SizedBox(
                    width: 38,
                    height: 38,
                    child: CircularProgressIndicator(
                      value: val,
                      strokeWidth: 3.2,
                      backgroundColor: iconBg.withValues(alpha: 0.8),
                      color: iconColor,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
                Icon(icon, size: 16, color: iconColor),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: StriveColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      StriveRollingNumber(
                        value: numericValue,
                        suffix: '%',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: StriveColors.midnight,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: StriveColors.inkLight,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyStreakStrip extends StatelessWidget {
  final StriveStore store;
  final StrivePalette palette;

  const _WeeklyStreakStrip({required this.store, required this.palette});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayIso = DateHelper.formatIso(now);
    final monday = now.subtract(Duration(days: now.weekday - 1));
    const labels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    final activeDates = <String>{};
    for (final l in store.logs) {
      activeDates.add(l.date);
    }
    for (final d in store.game.freezeLog) {
      activeDates.add(d);
    }
    if (store.game.streak > 0 && store.game.lastActiveDate != null) {
      final last = store.game.lastActiveDate!;
      for (var k = 0; k < math.min(7, store.game.streak); k++) {
        activeDates.add(DateHelper.addDays(last, -k));
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          final dayDate = monday.add(Duration(days: i));
          final iso = DateHelper.formatIso(dayDate);
          final isToday = iso == todayIso;
          final active = activeDates.contains(iso);
          final isFuture = iso.compareTo(todayIso) > 0;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                  color: isToday ? palette.brand600 : StriveColors.inkMuted,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? palette.brand600
                      : (isToday
                          ? palette.brand50
                          : (isFuture ? StriveColors.bg : palette.brand50.withValues(alpha: 0.65))),
                  border: Border.all(
                    color: active
                        ? palette.brand600
                        : (isToday ? palette.brand500 : StriveColors.line),
                    width: isToday && !active ? 1.6 : 1,
                  ),
                ),
                child: Center(
                  child: active
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isToday
                                ? palette.brand500
                                : StriveColors.inkLight.withValues(alpha: 0.35),
                          ),
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _BubblePointerPainter extends CustomPainter {
  final Color color;

  const _BubblePointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _BubblePointerPainter old) => old.color != color;
}

class _PulsingHalo extends StatefulWidget {
  final Color color;
  final Widget child;

  const _PulsingHalo({required this.color, required this.child});

  @override
  State<_PulsingHalo> createState() => _PulsingHaloState();
}

class _PulsingHaloState extends State<_PulsingHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final v = Curves.easeInOut.transform(_ctrl.value);
          final haloSize = 62.0 + v * 10.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: haloSize,
                height: haloSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.34 - v * 0.16),
                ),
              ),
              child!,
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}
