import 'dart:math' as math;
import '../data/strive_datasets.dart';
import '../models/strive_models.dart';
import 'samapta_engine.dart';

class DateHelper {
  static const List<String> monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  static const List<String> daysShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

  static String todayStr() => formatIso(DateTime.now());

  static String formatIso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime parse(String iso) {
    final parts = iso.split('-');
    if (parts.length < 3) return DateTime.now();
    return DateTime(int.tryParse(parts[0]) ?? 2026, int.tryParse(parts[1]) ?? 1, int.tryParse(parts[2]) ?? 1);
  }

  static String addDays(String iso, int days) => formatIso(parse(iso).add(Duration(days: days)));

  static int diffDays(String fromIso, String toIso) {
    final a = parse(fromIso);
    final b = parse(toIso);
    return b.difference(a).inDays;
  }

  static int countdown(String targetIso) => diffDays(todayStr(), targetIso);

  static String monthKey(String iso) => iso.length >= 7 ? iso.substring(0, 7) : todayStr().substring(0, 7);

  static String shiftMonth(String mk, int delta) {
    final parts = mk.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final d = DateTime(y, m + delta, 1);
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
  }

  static List<String> monthRange(String startMk, String endMk) {
    final res = <String>[];
    var cur = startMk;
    var guard = 0;
    while (cur.compareTo(endMk) <= 0 && guard < 36) {
      res.add(cur);
      cur = shiftMonth(cur, 1);
      guard++;
    }
    return res;
  }

  static int daysInMonth(String mk) {
    final parts = mk.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]) + 1, 0).day;
  }

  static String monthLabel(String mk) {
    final parts = mk.split('-');
    if (parts.length < 2) return mk;
    final mIdx = (int.tryParse(parts[1]) ?? 1) - 1;
    return '${monthsShort[mIdx.clamp(0, 11)]} ${parts[0]}';
  }

  static String formatHuman(String? iso, {bool withYear = true}) {
    if (iso == null || iso.isEmpty) return '-';
    final d = parse(iso);
    final m = monthsShort[(d.month - 1).clamp(0, 11)];
    return withYear ? '${d.day} $m ${d.year}' : '${d.day} $m';
  }
}

class LevelInfo {
  final int level;
  final int pct;
  final String title;
  const LevelInfo({required this.level, required this.pct, required this.title});
}

class BurnoutInfo {
  final int score;
  final String level;
  final String tone; // 'green' | 'amber' | 'red'
  final String advice;
  final int sessions;
  final int minutes;
  final int ngebul;
  const BurnoutInfo({
    required this.score,
    required this.level,
    required this.tone,
    required this.advice,
    required this.sessions,
    required this.minutes,
    required this.ngebul,
  });
}

class SkdSubCheck {
  final String id;
  final int pg;
  final int max;
  final int score;
  final bool pass;
  final int deficit;
  const SkdSubCheck({required this.id, required this.pg, required this.max, required this.score, required this.pass, required this.deficit});
}

class SkdCheckResult {
  final List<SkdSubCheck> items;
  final int total;
  final bool allPass;
  final int target;
  const SkdCheckResult({required this.items, required this.total, required this.allPass, required this.target});
}

class PsikotesSummary {
  final double kecerdasan;
  final double kepribadian;
  final int kecermatan;
  final int stability;
  final double accuracy;
  final double overall;
  final bool pass;
  const PsikotesSummary({
    required this.kecerdasan,
    required this.kepribadian,
    required this.kecermatan,
    required this.stability,
    required this.accuracy,
    required this.overall,
    required this.pass,
  });
}

class BossMetric {
  final double? avg;
  final double target;
  final int hp;
  final double deficit;
  final bool defeated;
  const BossMetric({required this.avg, required this.target, required this.hp, required this.deficit, required this.defeated});
}

class BadgeStatus {
  final String id;
  final String title;
  final String desc;
  final String icon;
  final String tone;
  final bool unlocked;
  const BadgeStatus({required this.id, required this.title, required this.desc, required this.icon, required this.tone, required this.unlocked});
}

class QuadrantPoint {
  final String id;
  final String short;
  final String name;
  final double hours;
  final double score;
  final double rawScore;
  final int quadrant;
  const QuadrantPoint({
    required this.id,
    required this.short,
    required this.name,
    required this.hours,
    required this.score,
    required this.rawScore,
    required this.quadrant,
  });
}

class AnalyticsEngine {
  static const int maxLevel = 100;

  static int expForLevel(int l) => (20 * (l - 1) + 2.8 * (l - 1) * (l - 1)).round();

  static LevelInfo levelInfo(int exp) {
    var l = 1;
    while (l < maxLevel && exp >= expForLevel(l + 1)) {
      l++;
    }
    final cur = expForLevel(l);
    final next = l >= maxLevel ? cur : expForLevel(l + 1);
    final pct = l >= maxLevel ? 100 : (((exp - cur) / math.max(1, next - cur)) * 100).round().clamp(0, 100);
    return LevelInfo(level: l, pct: pct, title: titleFor(l));
  }

  static String titleFor(int l) {
    const titles = [
      (100, 'Sepuh PTN & Kedinasan'),
      (90, 'Grandmaster Seleksi'),
      (80, 'Panglima Striv'),
      (70, 'Legenda Samapta & Literasi'),
      (60, 'Jenderal Penalaran'),
      (50, 'Komandan SKD & Kuantitatif'),
      (40, 'Veteran TryOut'),
      (30, 'Ksatria Ambang Batas'),
      (20, 'Pemburu Passing Grade'),
      (10, 'Penakluk Latsol'),
      (5, 'Pejuang Subuh'),
      (1, 'Calon Taruna / Maba'),
    ];
    return titles.firstWhere((e) => l >= e.$1, orElse: () => titles.last).$2;
  }

  static ({int exp, int coins}) sessionReward(int minutes, String mood, String type) {
    final m = math.max(1, minutes);
    final exp = math.max(5, (m * (type == 'physical' ? 2.5 : 2.0)).round() + (mood == 'semangat' ? 10 : 0));
    final coins = math.max(1, m ~/ 5);
    return (exp: exp, coins: coins);
  }

  static GameState reconcileStreak(GameState game) {
    final today = DateHelper.todayStr();
    if (game.lastActiveDate == null || game.streak == 0) return game;
    final gap = DateHelper.diffDays(game.lastActiveDate!, today);
    if (gap <= 1) return game;
    final missed = gap - 1;
    if (game.freezes >= missed) {
      final used = List.generate(missed, (i) => DateHelper.addDays(game.lastActiveDate!, i + 1));
      final log = [...game.freezeLog, ...used];
      return game.copyWith(
        freezes: game.freezes - missed,
        lastActiveDate: DateHelper.addDays(today, -1),
        freezeLog: log.length > 60 ? log.sublist(log.length - 60) : log,
      );
    }
    return game.copyWith(streak: 0);
  }

  static ({GameState game, bool increased}) registerActivity(GameState game) {
    final today = DateHelper.todayStr();
    if (game.lastActiveDate == today) return (game: game, increased: false);
    var streak = 1;
    if (game.lastActiveDate != null && DateHelper.diffDays(game.lastActiveDate!, today) == 1) {
      streak = game.streak + 1;
    }
    return (
      game: game.copyWith(
        streak: streak,
        lastActiveDate: today,
        longestStreak: math.max(game.longestStreak, streak),
      ),
      increased: true,
    );
  }

  static BurnoutInfo computeBurnout(List<StudyLog> logs) {
    final today = DateHelper.todayStr();
    final from = DateHelper.addDays(today, -6);
    final recent = logs.where((l) => l.date.compareTo(from) >= 0 && l.date.compareTo(today) <= 0).toList();
    if (recent.isEmpty) {
      return const BurnoutInfo(
        score: 0,
        level: 'Aman',
        tone: 'green',
        advice: 'Belum ada sesi 7 hari terakhir. Mulai dari 25 menit hari ini, jaga konsistensi.',
        sessions: 0,
        minutes: 0,
        ngebul: 0,
      );
    }
    final n = recent.length;
    final ngebul = recent.where((l) => l.mood == 'ngebul').length;
    final biasa = recent.where((l) => l.mood == 'biasa').length;
    final minutes = recent.fold<int>(0, (a, b) => a + b.minutes);
    final activeDays = recent.map((l) => l.date).toSet().length;
    final moodLoad = ((ngebul + 0.4 * biasa) / n) * 45;
    final avgDaily = minutes / 7.0;
    final load = ((avgDaily - 120) / 240).clamp(0.0, 1.0) * 35;
    final noRest = activeDays >= 7 ? 12.0 : (activeDays == 6 ? 5.0 : 0.0);
    final from3 = DateHelper.addDays(today, -2);
    final last3 = recent.where((l) => l.date.compareTo(from3) >= 0).toList();
    final streakTired = (last3.length >= 3 && last3.where((l) => l.mood == 'ngebul').length / last3.length >= 0.6) ? 10.0 : 0.0;
    final score = (moodLoad + load + noRest + streakTired).round().clamp(0, 100);

    if (score >= 65) {
      return BurnoutInfo(
        score: score,
        level: 'Tinggi',
        tone: 'red',
        advice: 'Risiko burnout tinggi. Ambil 1 hari recovery, kurangi durasi 30%, dan gunakan Streak Freeze jika butuh jeda.',
        sessions: n,
        minutes: minutes,
        ngebul: ngebul,
      );
    }
    if (score >= 35) {
      return BurnoutInfo(
        score: score,
        level: 'Waspada',
        tone: 'amber',
        advice: 'Mulai terasa lelah. Pakai Pomodoro 25/5 dengan istirahat panjang tiap 4 sesi dan hindari begadang.',
        sessions: n,
        minutes: minutes,
        ngebul: ngebul,
      );
    }
    return BurnoutInfo(
      score: score,
      level: 'Aman',
      tone: 'green',
      advice: 'Ritme belajar dan latihanmu sehat. Pertahankan tidur 7 sampai 8 jam dan 1 hari santai per minggu.',
      sessions: n,
      minutes: minutes,
      ngebul: ngebul,
    );
  }

  static double? avg(Iterable<double?> vals) {
    final clean = vals.whereType<double>().toList();
    if (clean.isEmpty) return null;
    return clean.reduce((a, b) => a + b) / clean.length;
  }

  static double? round1(double? v) => v == null ? null : (v * 10).round() / 10.0;

  static double? tryoutTotal(TryoutRecord t) => round1(avg(t.scores.values));

  static SkdCheckResult skdCheck(Map<String, double> scores, [int target = 420]) {
    final items = StriveDatasets.skdSubtests.map((s) {
      final sc = (scores[s.id] ?? 0).round();
      return SkdSubCheck(
        id: s.id,
        pg: s.pg,
        max: s.max,
        score: sc,
        pass: sc >= s.pg,
        deficit: math.max(0, s.pg - sc),
      );
    }).toList();
    final total = items.fold<int>(0, (a, b) => a + b.score);
    final allPass = items.every((i) => i.pass);
    return SkdCheckResult(items: items, total: total, allPass: allPass, target: target);
  }

  static int stabilityIndex(List<int> cols) {
    final v = cols.where((e) => e > 0).toList();
    if (v.length < 3) return 75;
    final mean = v.reduce((a, b) => a + b) / v.length;
    final variance = v.map((x) => math.pow(x - mean, 2)).reduce((a, b) => a + b) / v.length;
    final sd = math.sqrt(variance);
    return (100 - (sd / mean) * 250).round().clamp(0, 100);
  }

  static PsikotesSummary psikotesSummary(PsikotesRecord p) {
    final kecerdasan = (p.logika + p.verbal + p.numerik) / 3.0;
    final speed = p.columns.isNotEmpty ? p.columns.reduce((a, b) => a + b) / p.columns.length : p.speed;
    final speedScore = ((speed / 25.0) * 100).clamp(0.0, 100.0);
    final stab = stabilityIndex(p.columns);
    final kec = (p.accuracy * 0.5 + speedScore * 0.3 + stab * 0.2).round();
    final overall = (kecerdasan + p.kepribadian + kec) / 3.0;
    return PsikotesSummary(
      kecerdasan: (kecerdasan * 10).round() / 10.0,
      kepribadian: p.kepribadian,
      kecermatan: kec,
      stability: stab,
      accuracy: p.accuracy,
      overall: (overall * 10).round() / 10.0,
      pass: overall >= StriveDatasets.psikotesTarget,
    );
  }

  static Map<String, double> targets(UserProfile? p) {
    final utbk = (p?.ptn1?.targetScore ?? 680).clamp(200, 1000).toDouble();
    final tka = (p?.tkaTarget ?? math.min(800, utbk.round())).clamp(200, 800).toDouble();
    final skd = (p?.kedinasan?.skdTarget ?? 420).toDouble();
    final sam = math.max(65, p?.kedinasan?.samaptaMin ?? 65).toDouble();
    return {'utbk': utbk, 'tka': tka, 'skd': skd, 'psikotes': 70, 'samapta': sam};
  }

  static ({BossMetric utbk, BossMetric skd, BossMetric samapta}) bossStats({
    required UserProfile? profile,
    required List<TryoutRecord> tryouts,
    required List<SamaptaRecord> samapta,
  }) {
    final t = targets(profile);
    final g = profile?.gender ?? 'pria';

    final utbks = tryouts.where((e) => e.track == 'utbk').toList()..sort((a, b) => a.date.compareTo(b.date));
    final uRecent = utbks.length > 3 ? utbks.sublist(utbks.length - 3) : utbks;
    final uAvg = round1(avg(uRecent.map(tryoutTotal)));
    final uTarget = t['utbk']!;
    final uHp = uAvg == null ? 100 : ((1 - uAvg / uTarget) * 100).round().clamp(0, 100);

    final skds = tryouts.where((e) => e.track == 'skd').toList()..sort((a, b) => a.date.compareTo(b.date));
    final sRecent = skds.length > 3 ? skds.sublist(skds.length - 3) : skds;
    final sAvg = round1(avg(sRecent.map((e) => skdCheck(e.scores).total.toDouble())));
    final sTarget = t['skd']!;
    final sHp = sAvg == null ? 100 : ((1 - sAvg / sTarget) * 100).round().clamp(0, 100);

    final sams = List<SamaptaRecord>.from(samapta)..sort((a, b) => a.date.compareTo(b.date));
    final samRecent = sams.length > 3 ? sams.sublist(sams.length - 3) : sams;
    final samAvg = round1(avg(samRecent.map((e) => SamaptaEngine.compute(e, g).finalScore)));
    final samTarget = t['samapta']!;
    final samHp = samAvg == null ? 100 : ((1 - samAvg / samTarget) * 100).round().clamp(0, 100);

    return (
      utbk: BossMetric(avg: uAvg, target: uTarget, hp: uHp, deficit: uAvg == null ? uTarget : math.max(0, round1(uTarget - uAvg)!), defeated: uAvg != null && uAvg >= uTarget),
      skd: BossMetric(avg: sAvg, target: sTarget, hp: sHp, deficit: sAvg == null ? sTarget : math.max(0, round1(sTarget - sAvg)!), defeated: sAvg != null && sAvg >= sTarget),
      samapta: BossMetric(avg: samAvg, target: samTarget, hp: samHp, deficit: samAvg == null ? samTarget : math.max(0, round1(samTarget - samAvg)!), defeated: samAvg != null && samAvg >= samTarget),
    );
  }

  static List<String> availableMonths({
    required List<StudyLog> logs,
    required List<TryoutRecord> tryouts,
    required List<SamaptaRecord> samapta,
    required List<PsikotesRecord> psikotes,
  }) {
    final cur = DateHelper.monthKey(DateHelper.todayStr());
    final keys = <String>{cur};
    for (final l in logs) {
      if (l.date.length >= 7) keys.add(DateHelper.monthKey(l.date));
    }
    for (final t in tryouts) {
      if (t.date.length >= 7) keys.add(DateHelper.monthKey(t.date));
    }
    for (final s in samapta) {
      if (s.date.length >= 7) keys.add(DateHelper.monthKey(s.date));
    }
    for (final p in psikotes) {
      if (p.date.length >= 7) keys.add(DateHelper.monthKey(p.date));
    }
    final sorted = keys.toList()..sort();
    return DateHelper.monthRange(sorted.first, sorted.last);
  }

  static List<BadgeStatus> evaluateBadges({
    required UserProfile? profile,
    required GameState game,
    required List<StudyLog> logs,
    required List<TryoutRecord> tryouts,
    required List<SamaptaRecord> samapta,
    required Map<String, String> syllabus,
  }) {
    bool comeback() {
      final byTrack = <String, List<TryoutRecord>>{};
      final sorted = List<TryoutRecord>.from(tryouts)..sort((a, b) => a.date.compareTo(b.date));
      for (final t in sorted) {
        (byTrack[t.track] ??= []).add(t);
      }
      for (final list in byTrack.values) {
        for (var i = 1; i < list.length; i++) {
          final prev = list[i - 1].track == 'skd' ? skdCheck(list[i - 1].scores).total.toDouble() : (tryoutTotal(list[i - 1]) ?? 0);
          final cur = list[i].track == 'skd' ? skdCheck(list[i].scores).total.toDouble() : (tryoutTotal(list[i]) ?? 0);
          if (cur - prev >= 30) return true;
        }
      }
      return false;
    }

    return [
      BadgeStatus(id: 'first-session', title: 'Langkah Pertama', desc: 'Selesaikan sesi belajar atau latihan fisik pertama.', icon: 'footprints', tone: 'green', unlocked: logs.isNotEmpty),
      BadgeStatus(id: 'streak-7', title: 'Api 7 Hari', desc: 'Pertahankan streak aktif selama 7 hari beruntun.', icon: 'flame', tone: 'orange', unlocked: game.longestStreak >= 7),
      BadgeStatus(id: 'streak-30', title: 'Streak 30 Hari', desc: 'Tembus streak konsistensi 30 hari penuh.', icon: 'award', tone: 'gold', unlocked: game.longestStreak >= 30),
      BadgeStatus(id: 'utbk-700', title: '700+ UTBK Club', desc: 'Capai rata-rata skor TryOut UTBK minimal 700.', icon: 'trophy', tone: 'blue', unlocked: tryouts.any((t) => t.track == 'utbk' && (tryoutTotal(t) ?? 0) >= 700)),
      BadgeStatus(id: 'skd-king', title: 'Raja Ambang Batas SKD', desc: 'Lulus seluruh ambang batas TWK, TIU, dan TKP sekaligus.', icon: 'shield', tone: 'gold', unlocked: tryouts.any((t) => t.track == 'skd' && skdCheck(t.scores).allPass)),
      BadgeStatus(id: 'spartan-pullup', title: 'Spartan 10+ Pull-up', desc: 'Catat 10+ Pull-up (Pria) atau 40+ Chinning (Wanita).', icon: 'dumbbell', tone: 'red', unlocked: samapta.any((l) => l.pullup >= ((l.gender == 'wanita' || profile?.gender == 'wanita') ? 40 : 10))),
      BadgeStatus(id: 'cooper-runner', title: 'Pelari Cooper Tangguh', desc: 'Lari 12 menit minimal 2600 m (Pria) atau 2200 m (Wanita).', icon: 'wind', tone: 'blue', unlocked: samapta.any((l) => l.lari >= ((l.gender == 'wanita' || profile?.gender == 'wanita') ? 2200 : 2600))),
      BadgeStatus(id: 'samapta-pass', title: 'Lulus Nilai Mati Fisik', desc: 'Skor akhir Samapta mencapai minimal 65.', icon: 'heart', tone: 'green', unlocked: samapta.any((l) => SamaptaEngine.compute(l, profile?.gender).pass)),
      BadgeStatus(id: 'comeback-king', title: 'Comeback King', desc: 'Naikkan skor TryOut minimal +30 poin dari TryOut sebelumnya.', icon: 'trending', tone: 'purple', unlocked: comeback()),
      BadgeStatus(id: 'syllabus-master', title: 'Penguasa Silabus', desc: 'Tandai minimal 15 topik silabus dengan status Siap.', icon: 'book', tone: 'green', unlocked: syllabus.values.where((v) => v == 'green').length >= 15),
    ];
  }
}
