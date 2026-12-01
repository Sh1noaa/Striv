import '../models/strive_models.dart';

class SamaptaZone {
  final String key; // 'none' | 'merah' | 'kuning' | 'hijau'
  final String label;
  const SamaptaZone(this.key, this.label);
}

class SamaptaItemResult {
  final String id;
  final double? raw;
  final int? score;
  final SamaptaZone zone;
  final String? status;

  const SamaptaItemResult({
    required this.id,
    this.raw,
    this.score,
    required this.zone,
    this.status,
  });
}

class SamaptaScoreResult {
  final Map<String, SamaptaItemResult> items;
  final int? scoreA;
  final double? scoreB;
  final double? finalScore;
  final bool pass;
  final String gender;

  const SamaptaScoreResult({
    required this.items,
    required this.scoreA,
    required this.scoreB,
    required this.finalScore,
    required this.pass,
    required this.gender,
  });
}

class SamaptaCoachCard {
  final String id;
  final String label;
  final int score;
  final SamaptaZone zone;
  final double? raw;
  final double safe;
  final double perfect;
  final double deficit;
  final int weeks;
  final String text;
  final List<String> drills;
  final String priority;

  const SamaptaCoachCard({
    required this.id,
    required this.label,
    required this.score,
    required this.zone,
    required this.raw,
    required this.safe,
    required this.perfect,
    required this.deficit,
    required this.weeks,
    required this.text,
    required this.drills,
    required this.priority,
  });
}

class SamaptaPlanDay {
  final String day;
  final String focus;
  final String detail;
  const SamaptaPlanDay(this.day, this.focus, this.detail);
}

class SamaptaDiagnosis {
  final SamaptaScoreResult result;
  final List<SamaptaCoachCard> cards;
  final List<SamaptaPlanDay> plan;
  const SamaptaDiagnosis({required this.result, required this.cards, required this.plan});
}

class SamaptaEngine {
  static const int passScore = 65;
  static const int safeScore = 70;

  static const Map<String, Map<String, List<List<double>>>> _tables = {
    'pria': {
      'lari': [[1000, 0], [1200, 5], [1400, 15], [1600, 25], [1800, 35], [2000, 45], [2200, 55], [2400, 65], [2600, 72], [2800, 80], [3000, 90], [3200, 100]],
      'pullup': [[0, 0], [1, 15], [2, 25], [3, 35], [4, 40], [5, 44], [6, 50], [8, 62], [10, 75], [12, 82], [14, 89], [16, 96], [17, 100]],
      'situp': [[0, 0], [10, 16], [15, 30], [20, 44], [22, 50], [25, 60], [27, 65], [30, 72], [32, 78], [35, 86], [37, 92], [40, 100]],
      'pushup': [[0, 0], [10, 22], [15, 35], [20, 48], [25, 61], [27, 66], [30, 72], [32, 77], [35, 84], [38, 91], [42, 100]],
      'shuttle': [[16.0, 100], [16.5, 94], [17.0, 87], [17.5, 80], [18.0, 73], [18.5, 67], [19.0, 61], [20.0, 50], [21.0, 40], [22.0, 30], [24.0, 12], [25.0, 0]],
      'renang': [[20, 100], [25, 90], [30, 80], [35, 70], [40, 62], [50, 48], [60, 35], [75, 20], [90, 5], [100, 0]],
    },
    'wanita': {
      'lari': [[800, 0], [1000, 5], [1200, 18], [1400, 30], [1600, 43], [1800, 55], [2000, 65], [2200, 72], [2400, 80], [2600, 90], [2800, 100]],
      'pullup': [[0, 0], [10, 25], [20, 42], [30, 58], [35, 65], [40, 70], [50, 80], [60, 90], [72, 100]],
      'situp': [[0, 0], [10, 22], [15, 38], [20, 54], [22, 60], [25, 68], [27, 75], [30, 84], [32, 90], [35, 100]],
      'pushup': [[0, 0], [5, 15], [10, 30], [15, 45], [20, 60], [22, 66], [25, 74], [27, 80], [30, 88], [35, 100]],
      'shuttle': [[17.0, 100], [17.5, 94], [18.0, 87], [18.5, 80], [19.0, 74], [19.5, 68], [20.0, 62], [21.0, 51], [22.0, 41], [23.0, 31], [25.0, 12], [26.0, 0]],
      'renang': [[25, 100], [30, 90], [35, 80], [40, 70], [50, 58], [60, 45], [75, 30], [90, 12], [100, 0]],
    },
  };

  static const Set<String> _lowerBetter = {'shuttle', 'renang'};
  static const Map<String, double> _step = {'lari': 10, 'pullup': 1, 'situp': 1, 'pushup': 1, 'shuttle': 0.1, 'renang': 0.5};
  static const Map<String, double> _rate = {'lari': 75, 'pullup': 1, 'situp': 2, 'pushup': 2, 'shuttle': 0.25, 'renang': 2.5};

  static const Map<String, Map<String, List<String>>> _drills = {
    'lari': {
      'merah': [
        'Jogging Zona 2 (tempo santai) 25 sampai 30 menit, 3x seminggu untuk bangun daya tahan dasar.',
        'Run-Walk Interval: lari 3 menit lalu jalan 1 menit sebanyak 6 putaran.',
        'Interval 200 m x 8 dengan istirahat jalan 90 detik.',
      ],
      'kuning': [
        'Interval Run 400 m x 6 dengan pace 1:45 sampai 1:55, istirahat 90 detik.',
        'Jogging Zona 2 selama 30 sampai 40 menit, 3x seminggu.',
        'Tempo Run 15 menit di pace target ujian, 1x seminggu.',
      ],
      'hijau': [
        'Pertahankan: 1x Interval 800 m x 4 ditambah 1x Long Run 45 menit per minggu.',
        'Fartlek 25 menit (sprint 30 detik tiap 3 menit) untuk naikkan VO2max.',
      ],
    },
    'pullup': {
      'merah': [
        'Negative Pull-up 4 set x 8 rep (turun pelan selama 4 sampai 5 detik).',
        'Dead Hang 3 set x 45 detik untuk memperkuat grip tangan.',
        'Australian Pull-up 3 set x 10 rep setiap selesai sesi belajar sore.',
      ],
      'kuning': [
        'Grease the Groove: 5 sampai 6 set x 50% max rep tersebar sepanjang hari.',
        'Pyramid Pull-up 1-2-3-4-3-2-1 rep, 3x seminggu.',
        'Negative Pull-up 3 set x 5 rep dengan fokus turun 5 detik.',
      ],
      'hijau': [
        'Pertahankan: 3 set x max pull-up ditambah 2 set beban ringan (tas 3 sampai 5 kg).',
        'Latihan strict pull-up tanpa ayunan, dagu melewati palang.',
      ],
    },
    'chinning': {
      'merah': [
        'Flexed-Arm Hang (tahan dagu di atas palang) 4 set x 15 sampai 20 detik.',
        'Inverted Row di palang rendah 3 set x 10 rep.',
        'Dead Hang 3 set x 30 detik untuk melatih kekuatan grip.',
      ],
      'kuning': [
        'Chinning interval: 20 detik kerja dan 10 detik istirahat x 6 ronde.',
        'Inverted Row tempo 3-1-3 sebanyak 4 set x 12 rep.',
        'Simulasi chinning 1 menit sebanyak 2x seminggu.',
      ],
      'hijau': [
        'Pertahankan: 3 set x 45 detik chinning dengan ritme stabil.',
        'Tambahkan Negative Pull-up 3 x 4 rep untuk cadangan kekuatan.',
      ],
    },
    'situp': {
      'merah': [
        'Crunch 4 set x 15 rep ditambah Dead Bug 3 set x 12 rep.',
        'Plank 3 set x 35 sampai 45 detik.',
        'Sit-up kaki ditahan 3 set x 10 rep dengan teknik rapi.',
      ],
      'kuning': [
        'Sit-up Interval: 30 detik max dan 30 detik istirahat x 5 ronde.',
        'Leg Raise 3 set x 15 rep ditambah Russian Twist 3 x 20.',
        'Simulasi 1 menit sit-up setiap Rabu dan Sabtu.',
      ],
      'hijau': [
        'Pertahankan: 3 set x 1 menit sit-up ditambah Hollow Hold 3 x 30 detik.',
      ],
    },
    'pushup': {
      'merah': [
        'Incline Push-up (tangan di kursi/meja) 4 set x 12 rep.',
        'Knee Push-up 3 set x 15 rep dengan punggung lurus.',
        'Negative Push-up 3 set x 6 rep (turun pelan 3 detik).',
      ],
      'kuning': [
        'Push-up Ladder 1-2-3 sampai 10 (berhenti saat form rusak), 3x seminggu.',
        'Push-up Interval: 20 detik max dan 10 detik istirahat x 6 ronde.',
        'Diamond Push-up 3 x 8 rep untuk memperkuat trisep.',
      ],
      'hijau': [
        'Pertahankan: 3 set x max push-up tempo stabil ditambah Decline Push-up 3 x 12.',
      ],
    },
    'shuttle': {
      'merah': [
        'Latihan teknik pivot dan sentuh garis: 10 x 10 m lari sedang lalu putar cepat.',
        'Agility drill langkah cepat (pakai penanda lantai) 10 menit.',
        'Squat Jump 3 set x 10 rep untuk daya ledak kaki.',
      ],
      'kuning': [
        'Shuttle Run 6x10 m x 5 repetisi dengan istirahat 90 detik dan catat waktu.',
        'Sprint 20 m x 8 dari posisi start berdiri.',
        'Lateral Bound 3 set x 10 untuk kelincahan ganti arah.',
      ],
      'hijau': [
        'Pertahankan: 3 x Shuttle Run full-speed dan 4 x Sprint 30 m tiap minggu.',
      ],
    },
    'renang': {
      'merah': [
        'Latihan napas dan meluncur (gliding) 15 menit di kolam dangkal.',
        'Latihan kaki gaya bebas pakai papan 6 x 12,5 m.',
        'Latihan rutin 1 sampai 2x seminggu hingga mampu 25 m tanpa berhenti.',
      ],
      'kuning': [
        'Renang 25 m x 6 dengan istirahat 45 detik, fokus napas samping.',
        'Drill catch-up gaya bebas 4 x 25 m.',
      ],
      'hijau': [
        'Pertahankan: 8 x 25 m sprint dengan istirahat 30 detik, 1x seminggu.',
      ],
    },
  };

  static String _normG(String? gender) => gender == 'wanita' ? 'wanita' : 'pria';

  static int? scoreItem(String id, double? raw, String gender) {
    if (raw == null) return null;
    final t = _tables[_normG(gender)]?[id];
    if (t == null || t.isEmpty) return null;
    if (raw <= t.first[0]) return t.first[1].round();
    if (raw >= t.last[0]) return t.last[1].round();
    for (var i = 1; i < t.length; i++) {
      final x1 = t[i - 1][0];
      final y1 = t[i - 1][1];
      final x2 = t[i][0];
      final y2 = t[i][1];
      if (raw <= x2) {
        return (y1 + ((raw - x1) / (x2 - x1)) * (y2 - y1)).round();
      }
    }
    return 0;
  }

  static double rawForScore(String id, String gender, int target) {
    final t = _tables[_normG(gender)]![id]!;
    final step = _step[id] ?? 1;
    for (var i = 1; i < t.length; i++) {
      final x1 = t[i - 1][0];
      final y1 = t[i - 1][1];
      final x2 = t[i][0];
      final y2 = t[i][1];
      final lo = y1 < y2 ? y1 : y2;
      final hi = y1 > y2 ? y1 : y2;
      if (target >= lo && target <= hi && y1 != y2) {
        final x = x1 + ((target - y1) / (y2 - y1)) * (x2 - x1);
        if (_lowerBetter.contains(id)) {
          return double.parse(((x / step).floor() * step).toStringAsFixed(1));
        }
        return double.parse((((x / step) - 1e-9).ceil() * step).toStringAsFixed(1));
      }
    }
    return _lowerBetter.contains(id) ? t.first[0] : t.last[0];
  }

  static double safeRaw(String id, String gender) => rawForScore(id, gender, safeScore);
  static double perfectRaw(String id, String gender) => rawForScore(id, gender, 100);

  static String formatRaw(String id, double? v) {
    if (v == null) return '-';
    if (id == 'lari') return '${v.round()} m';
    if (id == 'shuttle' || id == 'renang') return '${v.toStringAsFixed(1)} dtk';
    return '${v.round()}x';
  }

  static SamaptaZone zoneOf(int? score) {
    if (score == null) return const SamaptaZone('none', 'Belum ada');
    if (score < 50) return const SamaptaZone('merah', 'Zona Merah');
    if (score < safeScore) return const SamaptaZone('kuning', 'Zona Kuning');
    return const SamaptaZone('hijau', 'Zona Hijau');
  }

  static SamaptaScoreResult compute(SamaptaRecord log, [String? genderOverride]) {
    final gender = _normG(genderOverride ?? log.gender);
    final rawMap = <String, double?>{
      'lari': log.lari,
      'pullup': log.pullup,
      'situp': log.situp,
      'pushup': log.pushup,
      'shuttle': log.shuttle,
    };
    final items = <String, SamaptaItemResult>{};
    rawMap.forEach((id, val) {
      final sc = scoreItem(id, val, gender);
      items[id] = SamaptaItemResult(id: id, raw: val, score: sc, zone: zoneOf(sc));
    });

    int? rs;
    if (log.renang != null) {
      rs = scoreItem('renang', log.renang, gender);
    } else if (log.renangStatus == 'lulus') {
      rs = 70;
    } else if (log.renangStatus == 'belum') {
      rs = 0;
    }
    items['renang'] = SamaptaItemResult(
      id: 'renang',
      raw: log.renang,
      score: rs,
      zone: zoneOf(rs),
      status: log.renangStatus,
    );

    final bScores = ['pullup', 'situp', 'pushup', 'shuttle']
        .map((id) => items[id]?.score)
        .whereType<int>()
        .toList();
    final a = items['lari']?.score;
    final b = bScores.isEmpty ? null : double.parse((bScores.reduce((x, y) => x + y) / bScores.length).toStringAsFixed(1));
    final finalSc = (a != null && b != null) ? double.parse(((a + b) / 2).toStringAsFixed(1)) : null;

    return SamaptaScoreResult(
      items: items,
      scoreA: a,
      scoreB: b,
      finalScore: finalSc,
      pass: finalSc != null && finalSc >= passScore,
      gender: gender,
    );
  }

  static SamaptaDiagnosis prescribe(SamaptaRecord log, [String? genderOverride]) {
    final res = compute(log, genderOverride);
    final gn = res.gender;
    final cards = <SamaptaCoachCard>[];

    const labels = {
      'lari': 'Lari 12 Menit',
      'pullup': 'Pull-up',
      'situp': 'Sit-up',
      'pushup': 'Push-up',
      'shuttle': 'Shuttle Run',
      'renang': 'Renang 25 m',
    };

    for (final id in ['lari', 'pullup', 'situp', 'pushup', 'shuttle', 'renang']) {
      final it = res.items[id]!;
      if (it.score == null) continue;
      final label = (id == 'pullup' && gn == 'wanita') ? 'Chinning' : labels[id]!;
      final drillKey = (id == 'pullup' && gn == 'wanita') ? 'chinning' : id;
      final safe = safeRaw(id, gn);
      final perfect = perfectRaw(id, gn);
      final lower = _lowerBetter.contains(id);
      final raw = it.raw;
      final zone = it.zone;

      double deficit = 0;
      if (raw != null) {
        deficit = lower
            ? (raw - safe > 0 ? double.parse((raw - safe).toStringAsFixed(1)) : 0)
            : (safe - raw > 0 ? (safe - raw).ceilToDouble() : 0);
      }
      final weeks = deficit > 0 ? (deficit / (_rate[id] ?? 1)).ceil().clamp(1, 52) : 0;
      final unit = id == 'lari' ? 'meter' : (lower ? 'detik' : 'repetisi');
      final rawTxt = raw == null
          ? (it.status == 'lulus' ? 'status Lulus' : 'belum lulus')
          : id == 'lari'
              ? '${raw.round()} m'
              : (lower ? '${raw.toStringAsFixed(1)} detik' : '${raw.round()} repetisi');

      String text;
      if (raw == null && id == 'renang') {
        text = it.status == 'lulus'
            ? 'Renang 25 m berstatus Lulus. Catat waktu tempuh agar skor lebih presisi.'
            : 'Renang belum lulus (Skor: 0, Zona Merah). Targetkan 25 m tanpa berhenti dalam maks. ${safe.toStringAsFixed(1)} detik.';
      } else if (deficit > 0) {
        text = lower
            ? '$label saat ini $rawTxt (Skor ${it.score}, ${zone.label}). Perlu ${deficit.toStringAsFixed(1)} detik lebih cepat untuk mencapai batas aman (${safe.toStringAsFixed(1)} detik).'
            : '$label saat ini $rawTxt (Skor ${it.score}, ${zone.label}). Butuh +${deficit.round()} $unit lagi untuk mencapai batas aman (${formatRaw(id, safe).replaceAll('x', ' repetisi')}).';
      } else {
        text = '$label saat ini $rawTxt (Skor ${it.score}, ${zone.label}). Sudah melewati batas aman ${formatRaw(id, safe)}. Target skor 100 di ${formatRaw(id, perfect)}.';
      }

      final zKey = zone.key == 'none' ? 'merah' : zone.key;
      cards.add(SamaptaCoachCard(
        id: id,
        label: label,
        score: it.score!,
        zone: zone,
        raw: raw,
        safe: safe,
        perfect: perfect,
        deficit: deficit,
        weeks: weeks,
        text: text,
        drills: _drills[drillKey]![zKey]!,
        priority: zone.key == 'merah' ? 'Prioritas Tinggi' : zone.key == 'kuning' ? 'Prioritas Sedang' : 'Pertahankan',
      ));
    }

    cards.sort((a, b) => a.score.compareTo(b.score));

    SamaptaCoachCard? weak(String id) {
      for (final c in cards) {
        if (c.id == id && c.zone.key != 'hijau') return c;
      }
      return null;
    }

    final up = gn == 'wanita' ? 'Chinning' : 'Pull-up';
    String pick(String id, String fallback) => weak(id)?.drills.first ?? fallback;
    final weakLari = weak('lari');

    final plan = [
      SamaptaPlanDay('Sen', 'Daya Tahan', pick('lari', 'Jogging Zona 2 selama 30 menit')),
      SamaptaPlanDay('Sel', 'Upper Body ($up)', '${pick('pullup', '$up 3 set x max')} + ${pick('pushup', 'Push-up 3 set x max')}'),
      SamaptaPlanDay('Rab', 'Core & Mobilitas', '${pick('situp', 'Sit-up 3 x 1 menit')} + stretching 10 menit'),
      SamaptaPlanDay('Kam', 'Interval Lari', weakLari != null ? (weakLari.drills.length > 1 ? weakLari.drills[1] : weakLari.drills[0]) : 'Interval 400 m x 6'),
      SamaptaPlanDay('Jum', 'Kelincahan & Renang', '${pick('shuttle', 'Shuttle Run 3x full-speed')} + ${pick('renang', 'Renang teknik 15 menit')}'),
      const SamaptaPlanDay('Sab', 'Simulasi Samapta', 'Simulasi Samapta A dan B lalu catat di Strive'),
      const SamaptaPlanDay('Min', 'Recovery', 'Istirahat aktif: jalan santai 20 menit dan tidur 8 jam'),
    ];

    return SamaptaDiagnosis(result: res, cards: cards, plan: plan);
  }
}
