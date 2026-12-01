class StriveAccount {
  final String id;
  final String name;
  final String email;
  final String password;
  final String provider; // 'gmail' | 'google' | 'demo'

  const StriveAccount({
    required this.id,
    required this.name,
    required this.email,
    this.password = '',
    this.provider = 'gmail',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'password': password,
        'provider': provider,
      };

  factory StriveAccount.fromJson(Map<String, dynamic> j) => StriveAccount(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'Pejuang 2027').toString(),
        email: (j['email'] ?? '').toString(),
        password: (j['password'] ?? '').toString(),
        provider: (j['provider'] ?? 'gmail').toString(),
      );
}

class PtnTarget {
  final String univId;
  final String univName;
  final String majorId;
  final String majorName;
  final int targetScore;

  const PtnTarget({
    required this.univId,
    required this.univName,
    required this.majorId,
    required this.majorName,
    required this.targetScore,
  });

  String get univShort {
    final m = RegExp(r'\(([^)]+)\)').firstMatch(univName);
    return m != null ? m.group(1)! : univName;
  }

  PtnTarget copyWith({
    String? univId,
    String? univName,
    String? majorId,
    String? majorName,
    int? targetScore,
  }) =>
      PtnTarget(
        univId: univId ?? this.univId,
        univName: univName ?? this.univName,
        majorId: majorId ?? this.majorId,
        majorName: majorName ?? this.majorName,
        targetScore: targetScore ?? this.targetScore,
      );

  Map<String, dynamic> toJson() => {
        'univId': univId,
        'univName': univName,
        'majorId': majorId,
        'majorName': majorName,
        'targetScore': targetScore,
      };

  factory PtnTarget.fromJson(Map<String, dynamic> j) => PtnTarget(
        univId: (j['univId'] ?? 'custom').toString(),
        univName: (j['univName'] ?? 'Institut Teknologi Bandung (ITB)').toString(),
        majorId: (j['majorId'] ?? 'custom').toString(),
        majorName: (j['majorName'] ?? 'STEI - Komputasi').toString(),
        targetScore: (j['targetScore'] as num?)?.toInt() ?? 700,
      );
}

class KedinasanTarget {
  final String id;
  final String name;
  final int skdTarget;
  final int samaptaMin;

  const KedinasanTarget({
    required this.id,
    required this.name,
    required this.skdTarget,
    this.samaptaMin = 65,
  });

  KedinasanTarget copyWith({
    String? id,
    String? name,
    int? skdTarget,
    int? samaptaMin,
  }) =>
      KedinasanTarget(
        id: id ?? this.id,
        name: name ?? this.name,
        skdTarget: skdTarget ?? this.skdTarget,
        samaptaMin: samaptaMin ?? this.samaptaMin,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'skdTarget': skdTarget,
        'samaptaMin': samaptaMin,
      };

  factory KedinasanTarget.fromJson(Map<String, dynamic> j) => KedinasanTarget(
        id: (j['id'] ?? 'stis').toString(),
        name: (j['name'] ?? 'Polstat STIS').toString(),
        skdTarget: (j['skdTarget'] as num?)?.toInt() ?? 430,
        samaptaMin: (j['samaptaMin'] as num?)?.toInt() ?? 65,
      );
}

class TimeCapsule {
  final String message;
  final String writtenAt;
  final String unlockDate;

  const TimeCapsule({
    required this.message,
    required this.writtenAt,
    required this.unlockDate,
  });

  Map<String, dynamic> toJson() => {
        'message': message,
        'writtenAt': writtenAt,
        'unlockDate': unlockDate,
      };

  factory TimeCapsule.fromJson(Map<String, dynamic> j) => TimeCapsule(
        message: (j['message'] ?? '').toString(),
        writtenAt: (j['writtenAt'] ?? '2026-11-26').toString(),
        unlockDate: (j['unlockDate'] ?? '2027-04-21').toString(),
      );
}

class UserProfile {
  final String name;
  final String school;
  final String gender; // 'pria' | 'wanita'
  final List<String> tracks; // ['utbk', 'tka', 'kedinasan']
  final bool showAnalytics;
  final String tkaType; // 'saintek' | 'soshum' | 'campuran'
  final List<String> tkaCustom;
  final PtnTarget? ptn1;
  final PtnTarget? ptn2;
  final int tkaTarget;
  final KedinasanTarget? kedinasan;
  final Map<String, String> examDates;
  final TimeCapsule timeCapsule;
  final String createdAt;

  const UserProfile({
    required this.name,
    required this.school,
    required this.gender,
    required this.tracks,
    this.showAnalytics = true,
    this.tkaType = 'saintek',
    this.tkaCustom = const [],
    this.ptn1,
    this.ptn2,
    this.tkaTarget = 620,
    this.kedinasan,
    this.examDates = const {'utbk': '2027-04-21', 'kedinasan': '2027-07-12'},
    required this.timeCapsule,
    required this.createdAt,
  });

  bool get hasPtn => tracks.contains('utbk') || tracks.contains('tka');
  bool get hasKedinasan => tracks.contains('kedinasan');

  UserProfile copyWith({
    String? name,
    String? school,
    String? gender,
    List<String>? tracks,
    bool? showAnalytics,
    String? tkaType,
    List<String>? tkaCustom,
    PtnTarget? ptn1,
    bool clearPtn1 = false,
    PtnTarget? ptn2,
    bool clearPtn2 = false,
    int? tkaTarget,
    KedinasanTarget? kedinasan,
    bool clearKedinasan = false,
    Map<String, String>? examDates,
    TimeCapsule? timeCapsule,
  }) =>
      UserProfile(
        name: name ?? this.name,
        school: school ?? this.school,
        gender: gender ?? this.gender,
        tracks: tracks ?? this.tracks,
        showAnalytics: showAnalytics ?? this.showAnalytics,
        tkaType: tkaType ?? this.tkaType,
        tkaCustom: tkaCustom ?? this.tkaCustom,
        ptn1: clearPtn1 ? null : (ptn1 ?? this.ptn1),
        ptn2: clearPtn2 ? null : (ptn2 ?? this.ptn2),
        tkaTarget: tkaTarget ?? this.tkaTarget,
        kedinasan: clearKedinasan ? null : (kedinasan ?? this.kedinasan),
        examDates: examDates ?? this.examDates,
        timeCapsule: timeCapsule ?? this.timeCapsule,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'school': school,
        'gender': gender,
        'tracks': tracks,
        'showAnalytics': showAnalytics,
        'tkaType': tkaType,
        'tkaCustom': tkaCustom,
        'ptn1': ptn1?.toJson(),
        'ptn2': ptn2?.toJson(),
        'tkaTarget': tkaTarget,
        'kedinasan': kedinasan?.toJson(),
        'examDates': examDates,
        'timeCapsule': timeCapsule.toJson(),
        'createdAt': createdAt,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: (j['name'] ?? 'Pejuang').toString(),
        school: (j['school'] ?? 'Pejuang 2027').toString(),
        gender: (j['gender'] ?? 'pria').toString(),
        tracks: ((j['tracks'] as List?) ?? ['utbk']).map((e) => e.toString()).toList(),
        showAnalytics: j['showAnalytics'] != false,
        tkaType: (j['tkaType'] ?? 'saintek').toString(),
        tkaCustom: ((j['tkaCustom'] as List?) ?? []).map((e) => e.toString()).toList(),
        ptn1: j['ptn1'] is Map<String, dynamic> ? PtnTarget.fromJson(j['ptn1']) : null,
        ptn2: j['ptn2'] is Map<String, dynamic> ? PtnTarget.fromJson(j['ptn2']) : null,
        tkaTarget: ((j['tkaTarget'] as num?)?.toInt() ?? 620).clamp(200, 800),
        kedinasan: j['kedinasan'] is Map<String, dynamic> ? KedinasanTarget.fromJson(j['kedinasan']) : null,
        examDates: (j['examDates'] is Map)
            ? Map<String, String>.from(j['examDates'])
            : const {'utbk': '2027-04-21', 'kedinasan': '2027-07-12'},
        timeCapsule: j['timeCapsule'] is Map<String, dynamic>
            ? TimeCapsule.fromJson(j['timeCapsule'])
            : const TimeCapsule(message: 'Terus berjuang sampai 2027.', writtenAt: '2026-11-26', unlockDate: '2027-04-21'),
        createdAt: (j['createdAt'] ?? '2026-11-26').toString(),
      );
}

class StudyLog {
  final String id;
  final String date; // YYYY-MM-DD
  final String track;
  final String subtest;
  final String type; // 'academic' | 'physical'
  final int minutes;
  final String mood; // 'semangat' | 'biasa' | 'ngebul'

  const StudyLog({
    required this.id,
    required this.date,
    required this.track,
    required this.subtest,
    required this.type,
    required this.minutes,
    required this.mood,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'track': track,
        'subtest': subtest,
        'type': type,
        'minutes': minutes,
        'mood': mood,
      };

  factory StudyLog.fromJson(Map<String, dynamic> j) => StudyLog(
        id: (j['id'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        track: (j['track'] ?? 'utbk').toString(),
        subtest: (j['subtest'] ?? 'PU').toString(),
        type: (j['type'] ?? 'academic').toString(),
        minutes: (j['minutes'] as num?)?.toInt() ?? 25,
        mood: (j['mood'] ?? 'semangat').toString(),
      );
}

class TryoutRecord {
  final String id;
  final String track; // 'utbk' | 'tka' | 'skd'
  final String platform;
  final String date;
  final Map<String, double> scores;

  const TryoutRecord({
    required this.id,
    required this.track,
    required this.platform,
    required this.date,
    required this.scores,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'track': track,
        'platform': platform,
        'date': date,
        'scores': scores,
      };

  factory TryoutRecord.fromJson(Map<String, dynamic> j) => TryoutRecord(
        id: (j['id'] ?? '').toString(),
        track: (j['track'] ?? 'utbk').toString(),
        platform: (j['platform'] ?? 'TryOut').toString(),
        date: (j['date'] ?? '').toString(),
        scores: (j['scores'] is Map)
            ? (j['scores'] as Map).map((k, v) => MapEntry(k.toString(), (v as num?)?.toDouble() ?? 0.0))
            : {},
      );
}

class PsikotesRecord {
  final String id;
  final String date;
  final String platform;
  final double logika;
  final double verbal;
  final double numerik;
  final double kepribadian;
  final double accuracy;
  final double speed;
  final List<int> columns;

  const PsikotesRecord({
    required this.id,
    required this.date,
    required this.platform,
    required this.logika,
    required this.verbal,
    required this.numerik,
    required this.kepribadian,
    required this.accuracy,
    required this.speed,
    required this.columns,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'platform': platform,
        'logika': logika,
        'verbal': verbal,
        'numerik': numerik,
        'kepribadian': kepribadian,
        'kecermatan': {
          'accuracy': accuracy,
          'speed': speed,
          'columns': columns,
        },
      };

  factory PsikotesRecord.fromJson(Map<String, dynamic> j) {
    final kec = j['kecermatan'] is Map ? j['kecermatan'] as Map : const {};
    return PsikotesRecord(
      id: (j['id'] ?? '').toString(),
      date: (j['date'] ?? '').toString(),
      platform: (j['platform'] ?? 'Simulasi Mandiri').toString(),
      logika: (j['logika'] as num?)?.toDouble() ?? 75,
      verbal: (j['verbal'] as num?)?.toDouble() ?? 75,
      numerik: (j['numerik'] as num?)?.toDouble() ?? 75,
      kepribadian: (j['kepribadian'] as num?)?.toDouble() ?? 80,
      accuracy: (kec['accuracy'] as num?)?.toDouble() ?? (j['accuracy'] as num?)?.toDouble() ?? 90,
      speed: (kec['speed'] as num?)?.toDouble() ?? (j['speed'] as num?)?.toDouble() ?? 20,
      columns: ((kec['columns'] as List?) ?? (j['columns'] as List?) ?? [20, 21, 20, 19, 20, 19])
          .map((e) => (e as num?)?.toInt() ?? 18)
          .toList(),
    );
  }
}

class SamaptaRecord {
  final String id;
  final String date;
  final String gender;
  final double lari;
  final double pullup;
  final double situp;
  final double pushup;
  final double shuttle;
  final double? renang;
  final String renangStatus; // 'lulus' | 'belum'
  final String note;

  const SamaptaRecord({
    required this.id,
    required this.date,
    required this.gender,
    required this.lari,
    required this.pullup,
    required this.situp,
    required this.pushup,
    required this.shuttle,
    this.renang,
    this.renangStatus = 'lulus',
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'gender': gender,
        'lari': lari,
        'pullup': pullup,
        'situp': situp,
        'pushup': pushup,
        'shuttle': shuttle,
        'renang': renang,
        'renangStatus': renangStatus,
        'note': note,
      };

  factory SamaptaRecord.fromJson(Map<String, dynamic> j) => SamaptaRecord(
        id: (j['id'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        gender: (j['gender'] ?? 'pria').toString(),
        lari: (j['lari'] as num?)?.toDouble() ?? 0,
        pullup: (j['pullup'] as num?)?.toDouble() ?? 0,
        situp: (j['situp'] as num?)?.toDouble() ?? 0,
        pushup: (j['pushup'] as num?)?.toDouble() ?? 0,
        shuttle: (j['shuttle'] as num?)?.toDouble() ?? 20,
        renang: (j['renang'] as num?)?.toDouble(),
        renangStatus: (j['renangStatus'] ?? 'lulus').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

class VaultLink {
  final String id;
  final String track;
  final String title;
  final String url;
  final String note;
  final String createdAt;

  const VaultLink({
    required this.id,
    required this.track,
    required this.title,
    required this.url,
    this.note = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'track': track,
        'title': title,
        'url': url,
        'note': note,
        'createdAt': createdAt,
      };

  factory VaultLink.fromJson(Map<String, dynamic> j) => VaultLink(
        id: (j['id'] ?? '').toString(),
        track: (j['track'] ?? 'utbk').toString(),
        title: (j['title'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
        createdAt: (j['createdAt'] ?? '').toString(),
      );
}

class MistakeNote {
  final String id;
  final String track;
  final String subtest;
  final String topic;
  final String reason;
  final String note;
  final bool resolved;
  final String createdAt;

  const MistakeNote({
    required this.id,
    required this.track,
    required this.subtest,
    required this.topic,
    required this.reason,
    required this.note,
    this.resolved = false,
    required this.createdAt,
  });

  MistakeNote copyWith({bool? resolved}) => MistakeNote(
        id: id,
        track: track,
        subtest: subtest,
        topic: topic,
        reason: reason,
        note: note,
        resolved: resolved ?? this.resolved,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'track': track,
        'subtest': subtest,
        'topic': topic,
        'reason': reason,
        'note': note,
        'resolved': resolved,
        'createdAt': createdAt,
      };

  factory MistakeNote.fromJson(Map<String, dynamic> j) => MistakeNote(
        id: (j['id'] ?? '').toString(),
        track: (j['track'] ?? 'utbk').toString(),
        subtest: (j['subtest'] ?? 'PU').toString(),
        topic: (j['topic'] ?? '').toString(),
        reason: (j['reason'] ?? 'Kurang Teliti').toString(),
        note: (j['note'] ?? '').toString(),
        resolved: j['resolved'] == true,
        createdAt: (j['createdAt'] ?? '').toString(),
      );
}

class PlannerItem {
  final String id;
  final int day; // 0=Min .. 6=Sab
  final String time;
  final String title;
  final String track;
  final List<String> doneDates;

  const PlannerItem({
    required this.id,
    required this.day,
    required this.time,
    required this.title,
    required this.track,
    this.doneDates = const [],
  });

  PlannerItem copyWith({List<String>? doneDates}) => PlannerItem(
        id: id,
        day: day,
        time: time,
        title: title,
        track: track,
        doneDates: doneDates ?? this.doneDates,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'time': time,
        'title': title,
        'track': track,
        'doneDates': doneDates,
      };

  factory PlannerItem.fromJson(Map<String, dynamic> j) => PlannerItem(
        id: (j['id'] ?? '').toString(),
        day: (j['day'] as num?)?.toInt() ?? 1,
        time: (j['time'] ?? '19:30').toString(),
        title: (j['title'] ?? '').toString(),
        track: (j['track'] ?? 'utbk').toString(),
        doneDates: ((j['doneDates'] as List?) ?? []).map((e) => e.toString()).toList(),
      );
}

class HealthProfile {
  final String heightCm;
  final String weightKg;
  final Map<String, bool> checks;

  const HealthProfile({
    this.heightCm = '',
    this.weightKg = '',
    this.checks = const {},
  });

  HealthProfile copyWith({
    String? heightCm,
    String? weightKg,
    Map<String, bool>? checks,
  }) =>
      HealthProfile(
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        checks: checks ?? this.checks,
      );

  Map<String, dynamic> toJson() => {
        'heightCm': heightCm,
        'weightKg': weightKg,
        'checks': checks,
      };

  factory HealthProfile.fromJson(Map<String, dynamic> j) => HealthProfile(
        heightCm: (j['heightCm'] ?? '').toString(),
        weightKg: (j['weightKg'] ?? '').toString(),
        checks: (j['checks'] is Map)
            ? (j['checks'] as Map).map((k, v) => MapEntry(k.toString(), v == true))
            : const {},
      );
}

class GameState {
  final int streak;
  final int longestStreak;
  final String? lastActiveDate;
  final int freezes;
  final List<String> freezeLog;
  final int exp;
  final int coins;
  final int totalCoins;
  final List<String> themesOwned;
  final String theme;
  final String viewMode; // 'combined' | 'ptn' | 'kedinasan'
  final List<String> claimedChests;
  final Map<String, List<String>> claimedQuests;
  final bool soundEnabled;
  final int dailyGoal;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  const GameState({
    this.streak = 0,
    this.longestStreak = 0,
    this.lastActiveDate,
    this.freezes = 1,
    this.freezeLog = const [],
    this.exp = 0,
    this.coins = 50,
    this.totalCoins = 50,
    this.themesOwned = const ['strive'],
    this.theme = 'strive',
    this.viewMode = 'combined',
    this.claimedChests = const [],
    this.claimedQuests = const {},
    this.soundEnabled = true,
    this.dailyGoal = 90,
    this.reminderEnabled = true,
    this.reminderHour = 20,
    this.reminderMinute = 0,
  });

  GameState copyWith({
    int? streak,
    int? longestStreak,
    String? lastActiveDate,
    int? freezes,
    List<String>? freezeLog,
    int? exp,
    int? coins,
    int? totalCoins,
    List<String>? themesOwned,
    String? theme,
    String? viewMode,
    List<String>? claimedChests,
    Map<String, List<String>>? claimedQuests,
    bool? soundEnabled,
    int? dailyGoal,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) =>
      GameState(
        streak: streak ?? this.streak,
        longestStreak: longestStreak ?? this.longestStreak,
        lastActiveDate: lastActiveDate ?? this.lastActiveDate,
        freezes: freezes ?? this.freezes,
        freezeLog: freezeLog ?? this.freezeLog,
        exp: exp ?? this.exp,
        coins: coins ?? this.coins,
        totalCoins: totalCoins ?? this.totalCoins,
        themesOwned: themesOwned ?? this.themesOwned,
        theme: theme ?? this.theme,
        viewMode: viewMode ?? this.viewMode,
        claimedChests: claimedChests ?? this.claimedChests,
        claimedQuests: claimedQuests ?? this.claimedQuests,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        dailyGoal: dailyGoal ?? this.dailyGoal,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
      );

  Map<String, dynamic> toJson() => {
        'streak': streak,
        'longestStreak': longestStreak,
        'lastActiveDate': lastActiveDate,
        'freezes': freezes,
        'freezeLog': freezeLog,
        'exp': exp,
        'coins': coins,
        'totalCoins': totalCoins,
        'themesOwned': themesOwned,
        'theme': theme,
        'viewMode': viewMode,
        'claimedChests': claimedChests,
        'claimedQuests': claimedQuests,
        'soundEnabled': soundEnabled,
        'dailyGoal': dailyGoal,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
      };

  factory GameState.fromJson(Map<String, dynamic> j) => GameState(
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
        lastActiveDate: j['lastActiveDate']?.toString(),
        freezes: (j['freezes'] as num?)?.toInt() ?? 1,
        freezeLog: ((j['freezeLog'] as List?) ?? []).map((e) => e.toString()).toList(),
        exp: (j['exp'] as num?)?.toInt() ?? 0,
        coins: (j['coins'] as num?)?.toInt() ?? 50,
        totalCoins: (j['totalCoins'] as num?)?.toInt() ?? 50,
        themesOwned: ((j['themesOwned'] as List?) ?? ['strive']).map((e) => e.toString()).toList(),
        theme: (j['theme'] ?? 'strive').toString(),
        viewMode: (j['viewMode'] ?? 'combined').toString(),
        claimedChests: ((j['claimedChests'] as List?) ?? []).map((e) => e.toString()).toList(),
        claimedQuests: (j['claimedQuests'] is Map)
            ? (j['claimedQuests'] as Map).map(
                (k, v) => MapEntry(k.toString(), ((v as List?) ?? []).map((x) => x.toString()).toList()),
              )
            : const {},
        soundEnabled: j['soundEnabled'] != false,
        dailyGoal: (j['dailyGoal'] as num?)?.toInt() ?? 90,
        reminderEnabled: j['reminderEnabled'] != false,
        reminderHour: ((j['reminderHour'] as num?)?.toInt() ?? 20).clamp(5, 23),
        reminderMinute: ((j['reminderMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      );
}
