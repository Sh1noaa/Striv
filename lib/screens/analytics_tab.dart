import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../data/strive_datasets.dart';
import '../modals/prodi_recommender_modal.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/samapta_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

class _SubtestAvgRow {
  final String id;
  final String name;
  final String short;
  final double? score;
  final double target;
  final double max;
  final bool pass;

  const _SubtestAvgRow({
    required this.id,
    required this.name,
    required this.short,
    required this.score,
    required this.target,
    required this.max,
    required this.pass,
  });
}

class _SubtestAvgResult {
  final List<_SubtestAvgRow> rows;
  final double? overall;
  final double target;
  final int count;

  const _SubtestAvgResult({
    required this.rows,
    required this.overall,
    required this.target,
    required this.count,
  });
}

class _TrajPoint {
  final String month;
  final String label;
  final double? score;
  const _TrajPoint(this.month, this.label, this.score);
}

class _TrajResult {
  final List<_TrajPoint> points;
  final double target;
  final double yMin;
  final double yMax;
  const _TrajResult(this.points, this.target, this.yMin, this.yMax);
}

class _QuadResult {
  final List<QuadrantPoint> points;
  final double xMid;
  final double yMid;
  final double xMax;
  final double yMin;
  final double yMax;
  const _QuadResult({
    required this.points,
    required this.xMid,
    required this.yMid,
    required this.xMax,
    this.yMin = 0,
    required this.yMax,
  });
}

class _RadarAxis {
  final String axis;
  final double score;
  final double target;
  final double max;
  const _RadarAxis(this.axis, this.score, this.target, this.max);
}

class _QuadMeta {
  final String title;
  final Color dot;
  final Color bg;
  const _QuadMeta(this.title, this.dot, this.bg);
}

const Map<int, _QuadMeta> _kQuadMeta = {
  2: _QuadMeta('Kuat', StriveColors.cobalt500, StriveColors.cobalt50),
  1: _QuadMeta('Terbayar', StriveColors.emerald, StriveColors.emeraldSoft),
  3: _QuadMeta('Butuh Jam', StriveColors.red, StriveColors.redSoft),
  4: _QuadMeta('Evaluasi', StriveColors.orange, StriveColors.orangeSoft),
};

class AnalyticsTab extends StatefulWidget {
  final StriveStore store;
  final void Function(int tabIndex, {String? logSubTab}) onNavigateTab;

  const AnalyticsTab({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  String _track = 'utbk';
  String _month = DateHelper.monthKey(DateHelper.todayStr());
  bool _allMonths = false;
  String _subFilter = 'ALL';
  String _radarLens = 'utbk';

  @override
  void initState() {
    super.initState();
    _syncSelections();
  }

  @override
  void didUpdateWidget(covariant AnalyticsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSelections();
  }

  void _syncSelections() {
    final tracks = StriveDatasets.visibleTracks(widget.store.profile, widget.store.game.viewMode);
    if (tracks.isNotEmpty && !tracks.contains(_track)) {
      _track = tracks.first;
      _subFilter = 'ALL';
    }
    final months = _getMonths();
    if (months.isNotEmpty && !months.contains(_month)) {
      _month = months.last;
    }
    final tracksList = widget.store.profile?.tracks ?? const ['utbk'];
    final hasUtbk = tracksList.contains('utbk');
    final hasTka = tracksList.contains('tka');
    final hasKed = widget.store.profile?.hasKedinasan ?? false;
    final validLenses = <String>[
      if (hasUtbk) 'utbk',
      if (hasTka) 'tka',
      if (hasKed) ...['kedinasan', 'samapta'],
    ];
    if (validLenses.isNotEmpty && !validLenses.contains(_radarLens)) {
      _radarLens = validLenses.first;
    }
  }

  List<String> _getMonths() {
    return AnalyticsEngine.availableMonths(
      logs: widget.store.logs,
      tryouts: widget.store.tryouts,
      samapta: widget.store.samapta,
      psikotes: widget.store.psikotes,
    );
  }

  String _trackShort(String id) {
    if (id == 'psikotes') return 'Psiko';
    return StriveDatasets.tracks[id]?['short'] ?? id.toUpperCase();
  }

  double? _psiField(PsikotesRecord p, String field) {
    final sum = AnalyticsEngine.psikotesSummary(p);
    switch (field) {
      case 'logika':
        return p.logika;
      case 'verbal':
        return p.verbal;
      case 'numerik':
        return p.numerik;
      case 'kepribadian':
        return p.kepribadian;
      case 'kecermatan':
        return sum.kecermatan.toDouble();
      default:
        return sum.overall;
    }
  }

  _SubtestAvgResult _computeAverages(String track, String? monthFilter) {
    final store = widget.store;
    final profile = store.profile;
    final subs = StriveDatasets.subtestsFor(track, profile);
    final targets = AnalyticsEngine.targets(profile);
    final gender = profile?.gender ?? 'pria';

    bool matchMonth(String iso) => monthFilter == null || DateHelper.monthKey(iso) == monthFilter;

    if (track == 'utbk' || track == 'tka') {
      final list = store.tryouts.where((t) => t.track == track && matchMonth(t.date)).toList();
      final target = track == 'tka' ? targets['tka']! : targets['utbk']!;
      final rows = subs.map((s) {
        final val = AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((t) => t.scores[s.id])));
        return _SubtestAvgRow(
          id: s.id,
          name: s.name,
          short: s.short,
          score: val,
          target: target,
          max: s.max.toDouble(),
          pass: val != null && val >= target,
        );
      }).toList();
      final overall = AnalyticsEngine.round1(AnalyticsEngine.avg(list.map(AnalyticsEngine.tryoutTotal)));
      return _SubtestAvgResult(rows: rows, overall: overall, target: target, count: list.length);
    }

    if (track == 'skd') {
      final list = store.tryouts.where((t) => t.track == 'skd' && matchMonth(t.date)).toList();
      final rows = StriveDatasets.skdSubtests.map((s) {
        final val = AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((t) => t.scores[s.id])));
        return _SubtestAvgRow(
          id: s.id,
          name: s.name,
          short: s.short,
          score: val,
          target: s.pg.toDouble(),
          max: s.max.toDouble(),
          pass: val != null && val >= s.pg,
        );
      }).toList();
      final overall = AnalyticsEngine.round1(
        AnalyticsEngine.avg(list.map((t) => AnalyticsEngine.skdCheck(t.scores).total.toDouble())),
      );
      return _SubtestAvgResult(rows: rows, overall: overall, target: targets['skd']!, count: list.length);
    }

    if (track == 'psikotes') {
      final list = store.psikotes.where((p) => matchMonth(p.date)).toList();
      final target = targets['psikotes']!;
      final rows = StriveDatasets.psikotesItems.map((s) {
        final val = AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((p) => _psiField(p, s.id))));
        return _SubtestAvgRow(
          id: s.id,
          name: s.name,
          short: s.short,
          score: val,
          target: target,
          max: 100,
          pass: val != null && val >= target,
        );
      }).toList();
      final overall = AnalyticsEngine.round1(
        AnalyticsEngine.avg(list.map((p) => AnalyticsEngine.psikotesSummary(p).overall)),
      );
      return _SubtestAvgResult(rows: rows, overall: overall, target: target, count: list.length);
    }

    final list = store.samapta.where((s) => matchMonth(s.date)).toList();
    final rows = subs.map((s) {
      final val = AnalyticsEngine.round1(
        AnalyticsEngine.avg(list.map((l) => SamaptaEngine.compute(l, gender).items[s.id]?.score?.toDouble())),
      );
      return _SubtestAvgRow(
        id: s.id,
        name: s.name,
        short: s.short,
        score: val,
        target: 70,
        max: 100,
        pass: val != null && val >= 70,
      );
    }).toList();
    final overall = AnalyticsEngine.round1(
      AnalyticsEngine.avg(list.map((l) => SamaptaEngine.compute(l, gender).finalScore)),
    );
    return _SubtestAvgResult(rows: rows, overall: overall, target: targets['samapta']!, count: list.length);
  }

  _TrajResult _computeTrajectory(List<String> months, String track, String subFilter) {
    final store = widget.store;
    final profile = store.profile;
    final targets = AnalyticsEngine.targets(profile);
    final gender = profile?.gender ?? 'pria';

    var targetVal = targets['utbk']!;
    var yMin = 0.0;
    var yMax = 1000.0;

    if (track == 'tka') {
      targetVal = targets['tka']!.clamp(200, 800);
      yMin = 200;
      yMax = 800;
    } else if (track == 'skd') {
      if (subFilter == 'ALL') {
        targetVal = targets['skd']!;
        yMax = 550;
      } else {
        final sub = StriveDatasets.skdSubtests.firstWhere(
          (s) => s.id == subFilter,
          orElse: () => StriveDatasets.skdSubtests.first,
        );
        targetVal = sub.pg.toDouble();
        yMax = sub.max.toDouble();
      }
    } else if (track == 'psikotes') {
      targetVal = targets['psikotes']!;
      yMax = 100;
    } else if (track == 'samapta') {
      targetVal = subFilter == 'ALL' ? targets['samapta']! : 70;
      yMax = 100;
    }

    final pts = months.map((m) {
      double? val;
      if (track == 'utbk' || track == 'tka') {
        final list = store.tryouts.where((t) => t.track == track && DateHelper.monthKey(t.date) == m).toList();
        if (list.isNotEmpty) {
          val = subFilter == 'ALL'
              ? AnalyticsEngine.round1(AnalyticsEngine.avg(list.map(AnalyticsEngine.tryoutTotal)))
              : AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((t) => t.scores[subFilter])));
        }
      } else if (track == 'skd') {
        final list = store.tryouts.where((t) => t.track == 'skd' && DateHelper.monthKey(t.date) == m).toList();
        if (list.isNotEmpty) {
          val = subFilter == 'ALL'
              ? AnalyticsEngine.round1(
                  AnalyticsEngine.avg(list.map((t) => AnalyticsEngine.skdCheck(t.scores).total.toDouble())),
                )
              : AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((t) => t.scores[subFilter])));
        }
      } else if (track == 'psikotes') {
        final list = store.psikotes.where((p) => DateHelper.monthKey(p.date) == m).toList();
        if (list.isNotEmpty) {
          val = subFilter == 'ALL'
              ? AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((p) => AnalyticsEngine.psikotesSummary(p).overall)))
              : AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((p) => _psiField(p, subFilter))));
        }
      } else if (track == 'samapta') {
        final list = store.samapta.where((s) => DateHelper.monthKey(s.date) == m).toList();
        if (list.isNotEmpty) {
          val = subFilter == 'ALL'
              ? AnalyticsEngine.round1(AnalyticsEngine.avg(list.map((s) => SamaptaEngine.compute(s, gender).finalScore)))
              : AnalyticsEngine.round1(
                  AnalyticsEngine.avg(
                    list.map((s) => SamaptaEngine.compute(s, gender).items[subFilter]?.score?.toDouble()),
                  ),
                );
        }
      }
      return _TrajPoint(m, DateHelper.monthLabel(m), val);
    }).toList();

    return _TrajResult(pts, targetVal, yMin, yMax);
  }

  _QuadResult _computeQuadrant(String track, String? monthFilter) {
    final store = widget.store;
    final avgRes = _computeAverages(track, monthFilter);
    final monthLogs = store.logs
        .where((l) => l.track == track && (monthFilter == null || DateHelper.monthKey(l.date) == monthFilter))
        .toList();
    final isNorm = track == 'skd';

    final raw = <({String id, String name, String short, double hours, double score, double rawScore})>[];
    for (final r in avgRes.rows) {
      final score = r.score;
      if (score == null) continue;
      final mins = monthLogs.where((l) => l.subtest == r.id).fold<int>(0, (acc, l) => acc + l.minutes);
      final hours = AnalyticsEngine.round1(mins / 60.0) ?? 0.0;
      final yScore = isNorm ? (AnalyticsEngine.round1((score / r.max) * 100) ?? 0.0) : score;
      raw.add((id: r.id, name: r.name, short: r.short, hours: hours, score: yScore, rawScore: score));
    }

    if (raw.isEmpty) {
      return const _QuadResult(points: [], xMid: 4, yMid: 70, xMax: 8, yMax: 100);
    }

    final maxH = raw.fold<double>(4.0, (m, p) => math.max(m, p.hours));
    final xMax = ((maxH + 1) / 2).ceil() * 2.0;
    final avgH = AnalyticsEngine.round1(AnalyticsEngine.avg(raw.map((e) => e.hours))) ?? (xMax / 2);
    final xMid = avgH.clamp(1.0, math.max(1.5, xMax - 1.0));
    final targets = AnalyticsEngine.targets(store.profile);
    final yMin = track == 'tka' ? 200.0 : 0.0;
    final yMax = track == 'tka' ? 800.0 : (track == 'utbk' ? 1000.0 : 100.0);
    final yMid = (track == 'utbk' || track == 'tka') ? targets[track]! : (track == 'skd' ? 68.0 : 70.0);

    final pts = raw.map((p) {
      final int q;
      if (p.hours >= xMid && p.score >= yMid) {
        q = 1;
      } else if (p.hours < xMid && p.score >= yMid) {
        q = 2;
      } else if (p.hours < xMid && p.score < yMid) {
        q = 3;
      } else {
        q = 4;
      }
      return QuadrantPoint(
        id: p.id,
        short: p.short,
        name: p.name,
        hours: p.hours,
        score: p.score,
        rawScore: p.rawScore,
        quadrant: q,
      );
    }).toList();

    return _QuadResult(
      points: pts,
      xMid: xMid.toDouble(),
      yMid: yMid.toDouble(),
      xMax: xMax.toDouble(),
      yMin: yMin.toDouble(),
      yMax: yMax.toDouble(),
    );
  }

  List<_RadarAxis> _computeRadar(String lens) {
    final store = widget.store;
    final targets = AnalyticsEngine.targets(store.profile);
    final gender = store.profile?.gender ?? 'pria';

    if (lens == 'utbk') {
      final list = store.tryouts.where((t) => t.track == 'utbk').toList();
      final target = targets['utbk']!;
      return StriveDatasets.utbkSubtests.map((s) {
        final sc = (AnalyticsEngine.avg(list.map((t) => t.scores[s.id])) ?? 0.0).roundToDouble();
        return _RadarAxis(s.short, sc.clamp(0, 1000), target.clamp(0, 1000), 1000);
      }).toList();
    }

    if (lens == 'tka') {
      final list = store.tryouts.where((t) => t.track == 'tka').toList();
      final target = targets['tka']!.clamp(200, 800);
      return StriveDatasets.tkaSubtestsFor(store.profile).map((s) {
        final sc = (AnalyticsEngine.avg(list.map((t) => t.scores[s.id])) ?? 0.0).roundToDouble();
        return _RadarAxis(s.short, sc.clamp(0, 800), target.clamp(200, 800).toDouble(), 800);
      }).toList();
    }

    if (lens == 'kedinasan') {
      final skds = store.tryouts.where((t) => t.track == 'skd').toList();
      final psis = store.psikotes;
      final skdAxes = StriveDatasets.skdSubtests.map((s) {
        final a = AnalyticsEngine.avg(skds.map((t) => t.scores[s.id]));
        final sc = a == null ? 0.0 : ((a / s.max) * 100).roundToDouble().clamp(0.0, 100.0);
        final tg = ((s.pg / s.max) * 100).roundToDouble().clamp(0.0, 100.0);
        return _RadarAxis(s.short, sc, tg, 100);
      }).toList();

      double avgPsi(double Function(PsikotesRecord) fn) =>
          (AnalyticsEngine.avg(psis.map(fn)) ?? 0.0).roundToDouble().clamp(0.0, 100.0);

      return [
        ...skdAxes,
        _RadarAxis('Logika', avgPsi((p) => p.logika), 70, 100),
        _RadarAxis('Verbal', avgPsi((p) => p.verbal), 70, 100),
        _RadarAxis('Numerik', avgPsi((p) => p.numerik), 70, 100),
        _RadarAxis('Cermat', avgPsi((p) => AnalyticsEngine.psikotesSummary(p).kecermatan.toDouble()), 70, 100),
      ];
    }

    final computed = store.samapta.map((l) => SamaptaEngine.compute(l, gender)).toList();
    double avgSam(String id) =>
        (AnalyticsEngine.avg(computed.map((c) => c.items[id]?.score?.toDouble())) ?? 0.0)
            .roundToDouble()
            .clamp(0.0, 100.0);
    return [
      _RadarAxis('Lari', avgSam('lari'), 70, 100),
      _RadarAxis(gender == 'wanita' ? 'Chin' : 'Pull-up', avgSam('pullup'), 70, 100),
      _RadarAxis('Sit-up', avgSam('situp'), 70, 100),
      _RadarAxis('Push-up', avgSam('pushup'), 70, 100),
      _RadarAxis('Shuttle', avgSam('shuttle'), 70, 100),
      _RadarAxis('Renang', avgSam('renang'), 70, 100),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final profile = store.profile;
    final palette = store.palette;

    if (profile?.showAnalytics == false) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 108),
        children: [
          const Text(
            'Grafik',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: StriveColors.ink),
          ),
          const SizedBox(height: 24),
          StriveEmptyState(
            icon: 'trending',
            tone: 'brand',
            title: 'Grafik Sedang Disembunyikan',
            desc: 'Aktifkan analitik untuk melihat tren skor, kuadran jam belajar, dan radar kemampuan.',
            actionLabel: 'Aktifkan Grafik',
            palette: palette,
            onAction: () => store.updateProfile(profile!.copyWith(showAnalytics: true)),
          ),
        ],
      );
    }

    final tracks = StriveDatasets.visibleTracks(profile, store.game.viewMode);
    final months = _getMonths();
    final safeTrack = tracks.contains(_track) ? _track : (tracks.isNotEmpty ? tracks.first : 'utbk');
    final safeMonth = months.contains(_month) ? _month : months.last;
    final monthIdx = math.max(0, months.indexOf(safeMonth));
    final activeMonthFilter = _allMonths ? null : safeMonth;
    final periodLabel = _allMonths ? 'Semua' : DateHelper.monthLabel(safeMonth);

    final subs = StriveDatasets.subtestsFor(safeTrack, profile);
    final avgs = _computeAverages(safeTrack, activeMonthFilter);
    final traj = _computeTrajectory(months, safeTrack, _subFilter);
    final quad = _computeQuadrant(safeTrack, activeMonthFilter);
    final radarAxes = _computeRadar(_radarLens);

    final tracksList = profile?.tracks ?? const ['utbk'];
    final hasUtbk = tracksList.contains('utbk');
    final hasTka = tracksList.contains('tka');
    final hasKed = profile?.hasKedinasan ?? false;
    final radarLensItems = <(String, String)>[
      if (hasUtbk) ('utbk', 'UTBK'),
      if (hasTka) ('tka', 'TKA'),
      if (hasKed) ...[
        ('kedinasan', 'SKD & Psiko'),
        ('samapta', 'Samapta'),
      ],
    ];

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 108),
      children: [
        // Header + Minimal Month Stepper + Semua toggle
        Row(
          children: [
            const StriveIllustration(type: StriveArtType.chart, size: 34),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Grafik',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: StriveColors.ink,
                ),
              ),
            ),
            if (!_allMonths)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: StriveColors.line, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepBtn(
                      icon: Icons.chevron_left_rounded,
                      enabled: monthIdx > 0,
                      onTap: () => setState(() => _month = months[monthIdx - 1]),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        DateHelper.monthLabel(safeMonth),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StriveColors.ink),
                      ),
                    ),
                    _StepBtn(
                      icon: Icons.chevron_right_rounded,
                      enabled: monthIdx < months.length - 1,
                      onTap: () => setState(() => _month = months[monthIdx + 1]),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() => _allMonths = !_allMonths),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _allMonths ? palette.brand50 : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _allMonths ? palette.brand200 : StriveColors.line,
                    width: 1,
                  ),
                ),
                child: Text(
                  'Semua',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _allMonths ? palette.brand700 : StriveColors.inkMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Clean Visual Overview Strip with Animated Mascot
        StriveEntrance(
          delay: Duration.zero,
          child: StriveCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                StriveMascot(
                  mood: avgs.overall != null && avgs.overall! >= avgs.target ? 'star' : 'happy',
                  size: 50,
                  animated: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rata-rata ${_trackShort(safeTrack)} ($periodLabel)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        avgs.overall != null ? '${avgs.overall} · Target ${avgs.target.round()}' : 'Belum ada data periode ini',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        StriveBouncyTap(
          onTap: () => showProdiRecommenderModal(
            context,
            store,
            initialMode: (safeTrack == 'skd' || safeTrack == 'samapta' || safeTrack == 'psikotes')
                ? 'kedinasan'
                : 'ptn',
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: palette.brand50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.brand200),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 19, color: palette.brand600),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rekomendasi Prodi Aman untuk Skormu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: StriveColors.ink,
                        ),
                      ),
                      Text(
                        'Simulasi peluang di 9.179 prodi PTN & Kedinasan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: palette.brand600),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Scrollable Pastel Track Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tracks.map((tId) {
              final active = tId == safeTrack;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _track = tId;
                    _subFilter = 'ALL';
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? palette.brand50 : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? palette.brand200 : StriveColors.line,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _trackShort(tId),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? palette.brand700 : StriveColors.inkMuted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),

        // 1. Tren Skor
        StriveEntrance(
          delay: const Duration(milliseconds: 60),
          child: _buildTrajectoryCard(palette: palette, track: safeTrack, subs: subs, traj: traj),
        ),
        const SizedBox(height: 18),

        // 2. Jam vs Skor
        StriveEntrance(
          delay: const Duration(milliseconds: 120),
          child: _buildQuadrantCard(palette: palette, periodLabel: periodLabel, quad: quad),
        ),
        const SizedBox(height: 18),

        // 3. Radar Kemampuan
        StriveEntrance(
          delay: const Duration(milliseconds: 180),
          child: _buildRadarCard(palette: palette, lensItems: radarLensItems, axes: radarAxes),
        ),
        const SizedBox(height: 18),

        // 4. Compact Subtest Summary Strip
        StriveEntrance(
          delay: const Duration(milliseconds: 240),
          child: _buildSubtestStrip(palette: palette, track: safeTrack, avgs: avgs),
        ),
      ],
    );
  }

  Widget _buildTrajectoryCard({
    required StrivePalette palette,
    required String track,
    required List<SubtestDef> subs,
    required _TrajResult traj,
  }) {
    final validSpots = <FlSpot>[];
    for (var i = 0; i < traj.points.length; i++) {
      final sc = traj.points[i].score;
      if (sc != null) validSpots.add(FlSpot(i.toDouble(), sc));
    }

    return StriveCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tren Skor',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              Text(
                'Target ${traj.target.round()}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SubChip(
                  label: 'Semua',
                  active: _subFilter == 'ALL',
                  palette: palette,
                  onTap: () => setState(() => _subFilter = 'ALL'),
                ),
                ...subs.map(
                  (s) => _SubChip(
                    label: s.short,
                    active: _subFilter == s.id,
                    palette: palette,
                    onTap: () => setState(() => _subFilter = s.id),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (validSpots.isEmpty)
            _EmptyChartBox(
              text: 'Belum ada skor ${_trackShort(track)}',
              actionLabel: 'Catat Sekarang',
              palette: palette,
              onTap: () => widget.onNavigateTab(
                2,
                logSubTab: track == 'samapta'
                    ? 'samapta'
                    : (track == 'skd' || track == 'psikotes')
                        ? 'skd'
                        : 'utbk',
              ),
            )
          else
            SizedBox(
              height: 195,
              child: LineChart(
                LineChartData(
                  minX: traj.points.length <= 1 ? -0.5 : 0,
                  maxX: traj.points.length <= 1 ? 0.5 : (traj.points.length - 1).toDouble(),
                  minY: traj.yMin,
                  maxY: traj.yMax,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: StriveColors.line,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: traj.target,
                        color: StriveColors.inkLight,
                        strokeWidth: 1.4,
                        dashArray: [5, 5],
                      ),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        getTitlesWidget: (val, meta) => SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text(
                            val.round().toString(),
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: StriveColors.inkLight),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: (val, meta) {
                          final idx = val.round();
                          if ((val - idx).abs() > 0.05 || idx < 0 || idx >= traj.points.length) {
                            return const SizedBox.shrink();
                          }
                          final shortLbl = traj.points[idx].label.split(' ').first;
                          return SideTitleWidget(
                            meta: meta,
                            space: 6,
                            child: Text(
                              shortLbl,
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBorderRadius: BorderRadius.circular(12),
                      getTooltipColor: (_) => palette.ctaDark,
                      getTooltipItems: (spots) => spots.map((s) {
                        final i = s.x.round().clamp(0, traj.points.length - 1);
                        return LineTooltipItem(
                          '${traj.points[i].label}\n${s.y.toStringAsFixed(1)}',
                          const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: validSpots,
                      isCurved: validSpots.length > 2,
                      preventCurveOverShooting: true,
                      color: palette.brand500,
                      barWidth: 2.8,
                      isStrokeCapRound: true,
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            palette.brand500.withValues(alpha: 0.22),
                            palette.brand50.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 4.5,
                          color: palette.brand500,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuadrantCard({
    required StrivePalette palette,
    required String periodLabel,
    required _QuadResult quad,
  }) {
    const leftPad = 38.0;
    const bottomPad = 26.0;

    return StriveCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jam vs Skor',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              Text(
                periodLabel,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (quad.points.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Belum ada data di periode ini',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 215,
              child: Stack(
                children: [
                  Positioned.fill(
                    left: leftPad,
                    bottom: bottomPad,
                    child: CustomPaint(
                      painter: _QuadrantBackdropPainter(
                        xMidRatio: (quad.xMid / quad.xMax).clamp(0.05, 0.95),
                        yMidRatio: ((quad.yMid - quad.yMin) / math.max(1.0, quad.yMax - quad.yMin)).clamp(0.05, 0.95),
                      ),
                    ),
                  ),
                  ScatterChart(
                    ScatterChartData(
                      minX: 0,
                      maxX: quad.xMax,
                      minY: quad.yMin,
                      maxY: quad.yMax,
                      gridData: FlGridData(
                        show: true,
                        getDrawingHorizontalLine: (_) => const FlLine(color: StriveColors.line, strokeWidth: 0.8),
                        getDrawingVerticalLine: (_) => const FlLine(color: StriveColors.line, strokeWidth: 0.8),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: leftPad,
                            getTitlesWidget: (val, meta) => SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: Text(
                                val.round().toString(),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: StriveColors.inkLight),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: bottomPad,
                            getTitlesWidget: (val, meta) => SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: Text(
                                '${val.toStringAsFixed(0)}j',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: StriveColors.inkLight),
                              ),
                            ),
                          ),
                        ),
                      ),
                      scatterLabelSettings: ScatterLabelSettings(
                        showLabel: true,
                        getLabelFunction: (idx, _) =>
                            idx >= 0 && idx < quad.points.length ? quad.points[idx].short : '',
                        getLabelTextStyleFunction: (_, _) => const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: StriveColors.ink,
                        ),
                      ),
                      scatterTouchData: ScatterTouchData(
                        enabled: true,
                        touchSpotThreshold: 14,
                        touchTooltipData: ScatterTouchTooltipData(
                          maxContentWidth: 160,
                          tooltipBorderRadius: BorderRadius.circular(12),
                          getTooltipColor: (_) => palette.ctaDark,
                          getTooltipItems: (spot) {
                            final match = quad.points.firstWhere(
                              (p) => (p.hours - spot.x).abs() < 0.01 && (p.score - spot.y).abs() < 0.01,
                              orElse: () => quad.points.first,
                            );
                            final meta = _kQuadMeta[match.quadrant]!;
                            return ScatterTooltipItem(
                              '${match.short} (${match.hours}j · ${match.rawScore})\n${meta.title}',
                              textStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                            );
                          },
                        ),
                      ),
                      scatterSpots: quad.points.map((pt) {
                        final meta = _kQuadMeta[pt.quadrant]!;
                        return ScatterSpot(
                          pt.hours,
                          pt.score,
                          dotPainter: FlDotCirclePainter(
                            radius: 6.5,
                            color: meta.dot,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _buildQuadChip(quad, 2)),
                const SizedBox(width: 8),
                Expanded(child: _buildQuadChip(quad, 1)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildQuadChip(quad, 3)),
                const SizedBox(width: 8),
                Expanded(child: _buildQuadChip(quad, 4)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuadChip(_QuadResult quad, int qId) {
    final meta = _kQuadMeta[qId]!;
    final items = quad.points.where((p) => p.quadrant == qId).map((p) => p.short).toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: meta.bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: meta.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StriveColors.ink),
                ),
                Text(
                  items.isEmpty ? '-' : items.join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarCard({
    required StrivePalette palette,
    required List<(String, String)> lensItems,
    required List<_RadarAxis> axes,
  }) {
    final safeAxes = axes.length >= 3
        ? axes
        : const [
            _RadarAxis('A', 0, 70, 100),
            _RadarAxis('B', 0, 70, 100),
            _RadarAxis('C', 0, 70, 100),
          ];
    final maxVal = safeAxes.first.max;
    final scaleEntries = List<RadarEntry>.generate(
      safeAxes.length,
      (i) => RadarEntry(value: i == 0 ? maxVal : 0.0),
    );

    return StriveCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Radar Kemampuan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
          ),
          if (lensItems.length > 1) ...[
            const SizedBox(height: 12),
            StriveSegmentTabs(
              items: lensItems,
              value: _radarLens,
              onChange: (v) => setState(() => _radarLens = v),
              palette: palette,
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            height: 225,
            child: RadarChart(
              RadarChartData(
                isMinValueAtCenter: true,
                radarShape: RadarShape.polygon,
                tickCount: 4,
                ticksTextStyle: const TextStyle(fontSize: 9, color: Colors.transparent),
                tickBorderData: const BorderSide(color: StriveColors.line, width: 1),
                gridBorderData: const BorderSide(color: StriveColors.line, width: 1),
                radarBorderData: const BorderSide(color: StriveColors.line, width: 1.2),
                titlePositionPercentageOffset: 0.16,
                titleTextStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: StriveColors.ink,
                ),
                getTitle: (index, _) {
                  if (index < 0 || index >= safeAxes.length) return const RadarChartTitle(text: '');
                  return RadarChartTitle(text: safeAxes[index].axis);
                },
                dataSets: [
                  RadarDataSet(
                    dataEntries: scaleEntries,
                    fillColor: Colors.transparent,
                    borderColor: Colors.transparent,
                    borderWidth: 0,
                    entryRadius: 0,
                  ),
                  RadarDataSet(
                    dataEntries: safeAxes.map((a) => RadarEntry(value: a.target)).toList(),
                    fillColor: StriveColors.inkLight.withValues(alpha: 0.08),
                    borderColor: StriveColors.inkLight,
                    borderWidth: 1.5,
                    entryRadius: 2,
                  ),
                  RadarDataSet(
                    dataEntries: safeAxes.map((a) => RadarEntry(value: a.score)).toList(),
                    fillColor: palette.brand500.withValues(alpha: 0.22),
                    borderColor: palette.brand500,
                    borderWidth: 2.2,
                    entryRadius: 3,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendItem(color: palette.brand500, label: 'Skor Kamu'),
              const SizedBox(width: 18),
              const _LegendItem(color: StriveColors.inkLight, label: 'Target'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubtestStrip({
    required StrivePalette palette,
    required String track,
    required _SubtestAvgResult avgs,
  }) {
    return StriveCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtes ${_trackShort(track)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              Text(
                avgs.overall != null ? 'Rata-rata ${avgs.overall}' : 'Target ${avgs.target.round()}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: avgs.overall != null ? palette.brand700 : StriveColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (avgs.count == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Belum ada data subtes di periode ini.',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: avgs.rows.map((r) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: r.pass ? palette.brand50 : StriveColors.well,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        r.short,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        r.score != null ? '${r.score}' : '-',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: r.pass ? palette.brand700 : StriveColors.ink,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _QuadrantBackdropPainter extends CustomPainter {
  final double xMidRatio;
  final double yMidRatio;

  const _QuadrantBackdropPainter({required this.xMidRatio, required this.yMidRatio});

  @override
  void paint(Canvas canvas, Size size) {
    final mx = size.width * xMidRatio;
    final my = size.height * (1.0 - yMidRatio);

    canvas.drawRect(Rect.fromLTRB(mx, 0, size.width, my), Paint()..color = StriveColors.emerald.withValues(alpha: 0.05));
    canvas.drawRect(Rect.fromLTRB(0, 0, mx, my), Paint()..color = StriveColors.cobalt500.withValues(alpha: 0.05));
    canvas.drawRect(Rect.fromLTRB(0, my, mx, size.height), Paint()..color = StriveColors.red.withValues(alpha: 0.04));
    canvas.drawRect(Rect.fromLTRB(mx, my, size.width, size.height), Paint()..color = StriveColors.orange.withValues(alpha: 0.05));

    final dashPaint = Paint()
      ..color = StriveColors.inkLight.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (double y = 0; y < size.height; y += 8) {
      canvas.drawLine(Offset(mx, y), Offset(mx, math.min(y + 4, size.height)), dashPaint);
    }
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, my), Offset(math.min(x + 4, size.width), my), dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadrantBackdropPainter old) =>
      old.xMidRatio != xMidRatio || old.yMidRatio != yMidRatio;
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepBtn({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.25,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 17, color: StriveColors.ink),
        ),
      ),
    );
  }
}

class _SubChip extends StatelessWidget {
  final String label;
  final bool active;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _SubChip({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active ? palette.brand50 : StriveColors.well,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? palette.brand700 : StriveColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
        ),
      ],
    );
  }
}

class _EmptyChartBox extends StatelessWidget {
  final String text;
  final String actionLabel;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _EmptyChartBox({
    required this.text,
    required this.actionLabel,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Column(
          children: [
            Text(
              text,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
            ),
            const SizedBox(height: 10),
            StriveButton(
              onPressed: onTap,
              palette: palette,
              variant: StriveButtonVariant.soft,
              size: StriveButtonSize.sm,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
