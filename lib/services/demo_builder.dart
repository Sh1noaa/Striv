import '../models/strive_models.dart';
import 'analytics_engine.dart';

class DemoDataset {
  final UserProfile profile;
  final List<StudyLog> logs;
  final List<TryoutRecord> tryouts;
  final List<SamaptaRecord> samapta;
  final List<PsikotesRecord> psikotes;
  final Map<String, String> syllabus;
  final List<VaultLink> vault;
  final List<MistakeNote> mistakes;
  final List<PlannerItem> planner;
  final HealthProfile health;
  final GameState game;

  const DemoDataset({
    required this.profile,
    required this.logs,
    required this.tryouts,
    required this.samapta,
    required this.psikotes,
    required this.syllabus,
    required this.vault,
    required this.mistakes,
    required this.planner,
    required this.health,
    required this.game,
  });
}

class DemoBuilder {
  static DemoDataset build() {
    final today = DateHelper.todayStr();
    final curMonth = DateHelper.monthKey(today);
    final m3 = DateHelper.shiftMonth(curMonth, -3);
    final m2 = DateHelper.shiftMonth(curMonth, -2);
    final m1 = DateHelper.shiftMonth(curMonth, -1);
    final m0 = curMonth;

    String day(String mk, int d) {
      final cand = '$mk-${d.toString().padLeft(2, '0')}';
      return cand.compareTo(today) > 0 ? today : cand;
    }

    final profile = UserProfile(
      name: 'Raka',
      school: 'SMAN 3 Bandung (Kelas 12)',
      gender: 'pria',
      tracks: const ['utbk', 'tka', 'kedinasan'],
      showAnalytics: true,
      tkaType: 'saintek',
      ptn1: const PtnTarget(
        univId: 'itb',
        univName: 'Institut Teknologi Bandung (ITB)',
        majorId: 'itb-stei-k',
        majorName: 'STEI - Komputasi',
        targetScore: 745,
      ),
      ptn2: const PtnTarget(
        univId: 'ui',
        univName: 'Universitas Indonesia (UI)',
        majorId: 'ui-si',
        majorName: 'Sistem Informasi',
        targetScore: 725,
      ),
      tkaTarget: 640,
      kedinasan: const KedinasanTarget(id: 'stis', name: 'Polstat STIS', skdTarget: 445, samaptaMin: 65),
      timeCapsule: TimeCapsule(
        message: 'Raka di tahun 2027, ingat setiap pagi lari 12 menit dan malam ngerjain soal PK sampai tuntas. Apapun hasilnya, kamu sudah berjuang habis-habisan. Gas sampai seragam dan almamater itu jadi milikmu.',
        writtenAt: DateHelper.addDays(today, -110),
        unlockDate: '2027-04-21',
      ),
      createdAt: DateHelper.addDays(today, -115),
    );

    final tryouts = [
      TryoutRecord(id: 'd-u1', track: 'utbk', platform: 'Pahamify', date: day(m3, 12), scores: const {'PU': 590, 'PPU': 575, 'PBM': 560, 'PK': 520, 'LBI': 605, 'LBE': 615, 'PM': 540}),
      TryoutRecord(id: 'd-u2', track: 'utbk', platform: 'Ruangguru', date: day(m3, 25), scores: const {'PU': 615, 'PPU': 595, 'PBM': 580, 'PK': 545, 'LBI': 620, 'LBE': 635, 'PM': 565}),
      TryoutRecord(id: 'd-u3', track: 'utbk', platform: 'Zenius', date: day(m2, 10), scores: const {'PU': 640, 'PPU': 610, 'PBM': 605, 'PK': 575, 'LBI': 645, 'LBE': 660, 'PM': 595}),
      TryoutRecord(id: 'd-u4', track: 'utbk', platform: 'Pahamify', date: day(m2, 24), scores: const {'PU': 665, 'PPU': 630, 'PBM': 620, 'PK': 605, 'LBI': 665, 'LBE': 685, 'PM': 625}),
      TryoutRecord(id: 'd-u5', track: 'utbk', platform: 'Brain Academy', date: day(m1, 9), scores: const {'PU': 695, 'PPU': 655, 'PBM': 640, 'PK': 635, 'LBI': 690, 'LBE': 710, 'PM': 655}),
      TryoutRecord(id: 'd-u6', track: 'utbk', platform: 'Pahamify', date: day(m1, 23), scores: const {'PU': 715, 'PPU': 680, 'PBM': 650, 'PK': 655, 'LBI': 705, 'LBE': 730, 'PM': 675}),
      TryoutRecord(id: 'd-u7', track: 'utbk', platform: 'Ruangguru', date: day(m0, 8), scores: const {'PU': 735, 'PPU': 690, 'PBM': 665, 'PK': 670, 'LBI': 725, 'LBE': 755, 'PM': 690}),
      TryoutRecord(id: 'd-u8', track: 'utbk', platform: 'Pahamify', date: day(m0, 18), scores: const {'PU': 760, 'PPU': 705, 'PBM': 675, 'PK': 690, 'LBI': 745, 'LBE': 770, 'PM': 715}),
      TryoutRecord(id: 'd-t1', track: 'tka', platform: 'Bimbel Sekolah', date: day(m3, 18), scores: const {'MTL': 560, 'FIS': 530, 'KIM': 550, 'BIO': 610}),
      TryoutRecord(id: 'd-t2', track: 'tka', platform: 'Edulab', date: day(m2, 18), scores: const {'MTL': 610, 'FIS': 580, 'KIM': 595, 'BIO': 645}),
      TryoutRecord(id: 'd-t3', track: 'tka', platform: 'Zenius', date: day(m1, 17), scores: const {'MTL': 660, 'FIS': 625, 'KIM': 640, 'BIO': 680}),
      TryoutRecord(id: 'd-t4', track: 'tka', platform: 'Pahamify', date: day(m0, 14), scores: const {'MTL': 705, 'FIS': 655, 'KIM': 675, 'BIO': 715}),
      TryoutRecord(id: 'd-s1', track: 'skd', platform: 'Simulasi CAT BKN', date: day(m3, 20), scores: const {'TWK': 60, 'TIU': 105, 'TKP': 175}),
      TryoutRecord(id: 'd-s2', track: 'skd', platform: 'Taruna Indonesia', date: day(m2, 15), scores: const {'TWK': 75, 'TIU': 120, 'TKP': 184}),
      TryoutRecord(id: 'd-s3', track: 'skd', platform: 'Simulasi CAT BKN', date: day(m1, 12), scores: const {'TWK': 85, 'TIU': 130, 'TKP': 192}),
      TryoutRecord(id: 'd-s4', track: 'skd', platform: 'Ruangguru Kedinasan', date: day(m1, 26), scores: const {'TWK': 95, 'TIU': 135, 'TKP': 196}),
      TryoutRecord(id: 'd-s5', track: 'skd', platform: 'Simulasi CAT BKN', date: day(m0, 15), scores: const {'TWK': 100, 'TIU': 145, 'TKP': 198}),
    ];

    final psikotes = [
      PsikotesRecord(id: 'd-p1', date: day(m3, 22), platform: 'Bimbel Kedinasan', logika: 64, verbal: 68, numerik: 62, kepribadian: 72, accuracy: 82, speed: 17, columns: const [19, 18, 17, 15, 16, 14, 15, 13]),
      PsikotesRecord(id: 'd-p2', date: day(m2, 20), platform: 'Taruna Indonesia', logika: 71, verbal: 74, numerik: 70, kepribadian: 76, accuracy: 86, speed: 19, columns: const [20, 20, 19, 18, 19, 18, 17, 18]),
      PsikotesRecord(id: 'd-p3', date: day(m1, 20), platform: 'Bimbel Kedinasan', logika: 78, verbal: 79, numerik: 76, kepribadian: 81, accuracy: 91, speed: 21, columns: const [22, 21, 22, 21, 20, 21, 21, 20]),
      PsikotesRecord(id: 'd-p4', date: day(m0, 16), platform: 'Simulasi Mandiri', logika: 84, verbal: 82, numerik: 81, kepribadian: 85, accuracy: 94, speed: 23, columns: const [23, 24, 23, 23, 22, 23, 24, 23]),
    ];

    final samapta = [
      SamaptaRecord(id: 'd-f1', date: day(m3, 19), gender: 'pria', lari: 1950, pullup: 2, situp: 22, pushup: 20, shuttle: 19.6, renang: 52, renangStatus: 'lulus', note: 'Tes awal sebelum program latihan.'),
      SamaptaRecord(id: 'd-f2', date: day(m2, 18), gender: 'pria', lari: 2180, pullup: 4, situp: 27, pushup: 26, shuttle: 18.7, renang: 44, renangStatus: 'lulus', note: 'Napas lari mulai stabil di menit ke-8.'),
      SamaptaRecord(id: 'd-f3', date: day(m1, 18), gender: 'pria', lari: 2380, pullup: 6, situp: 32, pushup: 31, shuttle: 17.9, renang: 38, renangStatus: 'lulus', note: 'Pull-up naik 2 rep pakai negative set.'),
      SamaptaRecord(id: 'd-f4', date: day(m0, 17), gender: 'pria', lari: 2560, pullup: 7, situp: 36, pushup: 35, shuttle: 17.3, renang: 34, renangStatus: 'lulus', note: 'Lari tembus 2560 m. Tinggal genjot pull-up ke 10 rep.'),
    ];

    const patterns = [
      ('utbk', 'PU', 'academic', 50),
      ('utbk', 'LBE', 'academic', 20),
      ('utbk', 'PK', 'academic', 55),
      ('utbk', 'PBM', 'academic', 18),
      ('utbk', 'LBI', 'academic', 45),
      ('utbk', 'PM', 'academic', 50),
      ('utbk', 'PPU', 'academic', 30),
      ('skd', 'TWK', 'academic', 40),
      ('skd', 'TIU', 'academic', 45),
      ('skd', 'TKP', 'academic', 25),
      ('tka', 'MTL', 'academic', 45),
      ('tka', 'FIS', 'academic', 40),
      ('psikotes', 'kecermatan', 'academic', 25),
      ('samapta', 'lari', 'physical', 35),
      ('samapta', 'pullup', 'physical', 20),
      ('samapta', 'situp', 'physical', 15),
      ('samapta', 'pushup', 'physical', 20),
      ('samapta', 'shuttle', 'physical', 20),
    ];

    final logs = <StudyLog>[];
    for (var ago = 95; ago >= 0; ago--) {
      final active = ago <= 14 ? true : ago % 5 != 0;
      if (!active) continue;
      final d = DateHelper.addDays(today, -ago);
      final p1 = patterns[ago % patterns.length];
      final p2 = patterns[(ago * 3 + 5) % patterns.length];
      final mood = ago % 9 == 0 ? 'ngebul' : (ago % 3 == 0 ? 'biasa' : 'semangat');
      logs.add(StudyLog(id: 'dl-$ago-a', date: d, track: p1.$1, subtest: p1.$2, type: p1.$3, minutes: p1.$4, mood: mood));
      if (ago % 2 == 0) {
        logs.add(StudyLog(id: 'dl-$ago-b', date: d, track: p2.$1, subtest: p2.$2, type: p2.$3, minutes: p2.$4, mood: 'semangat'));
      }
    }

    final syllabus = {
      'utbk-pu-penalaran-induktif': 'green',
      'utbk-pu-penalaran-deduktif-silogisme': 'green',
      'utbk-pu-penalaran-kuantitatif': 'yellow',
      'utbk-ppu-makna-kata-sinonim-antonim': 'green',
      'utbk-ppu-ide-pokok-simpulan': 'green',
      'utbk-pbm-kalimat-efektif': 'yellow',
      'utbk-pk-aljabar-persamaan': 'green',
      'utbk-pk-barisan-deret': 'green',
      'utbk-pk-geometri-bangun-ruang': 'yellow',
      'utbk-pk-peluang-kombinatorika': 'red',
      'utbk-lbi-teks-informasi-argumentasi': 'green',
      'utbk-lbe-main-idea-purpose': 'green',
      'utbk-lbe-vocabulary-in-context': 'green',
      'utbk-pm-bilangan-aritmetika-sosial': 'green',
      'utbk-pm-data-statistik-peluang': 'yellow',
      'skd-twk-nasionalisme': 'green',
      'skd-twk-integritas': 'green',
      'skd-twk-bela-negara': 'yellow',
      'skd-tiu-verbal-analogi': 'green',
      'skd-tiu-numerik-deret-angka': 'green',
      'skd-tkp-pelayanan-publik': 'green',
      'skd-tkp-profesionalisme': 'green',
      'samapta-target-lari': 'yellow',
      'samapta-target-pullup': 'red',
      'samapta-target-situp': 'green',
      'samapta-target-pushup': 'green',
      'samapta-target-shuttle': 'green',
    };

    final vault = [
      VaultLink(id: 'dv-1', track: 'utbk', title: 'Playlist Penalaran Kuantitatif 2027', url: 'https://www.youtube.com/results?search_query=penalaran+kuantitatif+utbk', note: 'Fokus bab peluang dan geometri.', createdAt: DateHelper.addDays(today, -30)),
      VaultLink(id: 'dv-2', track: 'skd', title: 'Bank Soal TWK Pilar Negara & Bela Negara', url: 'https://www.youtube.com/results?search_query=soal+twk+kedinasan', note: 'Review tiap Minggu sore.', createdAt: DateHelper.addDays(today, -20)),
      VaultLink(id: 'dv-3', track: 'samapta', title: 'Teknik Negative Pull-up untuk Pemula', url: 'https://www.youtube.com/results?search_query=latihan+pull+up+samapta', note: '4 set x 8 rep setiap Selasa & Jumat.', createdAt: DateHelper.addDays(today, -12)),
      VaultLink(id: 'dv-4', track: 'psikotes', title: 'Tips Konsistensi Grafis Tes Pauli / Kraepelin', url: 'https://www.youtube.com/results?search_query=tips+tes+pauli+kraepelin', note: 'Jaga ritme stabil dari kolom 1 sampai akhir.', createdAt: DateHelper.addDays(today, -5)),
    ];

    final mistakes = [
      MistakeNote(id: 'dm-1', track: 'utbk', subtest: 'PK', topic: 'Peluang & Kombinatorika', reason: 'Lupa Rumus / Konsep', note: 'Bedakan permutasi (urutan penting) dan kombinasi (urutan bebas) sebelum menghitung.', resolved: false, createdAt: DateHelper.addDays(today, -3)),
      MistakeNote(id: 'dm-2', track: 'skd', subtest: 'TWK', topic: 'Bela Negara vs Nasionalisme', reason: 'Salah Baca Soal', note: 'Fokus pada kata kunci ancaman kedaulatan (Bela Negara) vs kebanggaan budaya (Nasionalisme).', resolved: false, createdAt: DateHelper.addDays(today, -2)),
      MistakeNote(id: 'dm-3', track: 'utbk', subtest: 'PBM', topic: 'Penggunaan Tanda Koma & Konjungsi', reason: 'Kurang Teliti', note: 'Konjungsi intrakalimat seperti "sedangkan" wajib didahului tanda koma.', resolved: true, createdAt: DateHelper.addDays(today, -6)),
    ];

    final planner = const [
      PlannerItem(id: 'dp-1', day: 1, time: '06:00', title: 'Lari Jogging Zona 2 (30 mnt)', track: 'samapta'),
      PlannerItem(id: 'dp-2', day: 1, time: '19:30', title: 'Drill 20 Soal PK & PM', track: 'utbk'),
      PlannerItem(id: 'dp-3', day: 2, time: '16:30', title: 'Negative Pull-up 4x8 + Push-up', track: 'samapta'),
      PlannerItem(id: 'dp-4', day: 2, time: '20:00', title: 'Latihan TWK Pilar Negara', track: 'skd'),
      PlannerItem(id: 'dp-5', day: 3, time: '19:00', title: 'Simulasi Pauli 60 Detik + TIU', track: 'psikotes'),
      PlannerItem(id: 'dp-6', day: 4, time: '06:00', title: 'Interval Lari 400m x 6', track: 'samapta'),
      PlannerItem(id: 'dp-7', day: 5, time: '19:30', title: 'Review Buku Catatan Salah', track: 'utbk'),
      PlannerItem(id: 'dp-8', day: 6, time: '07:00', title: 'Simulasi TryOut UTBK / SKD', track: 'utbk'),
      PlannerItem(id: 'dp-9', day: 0, time: '09:00', title: 'Recovery & Review Mingguan', track: 'utbk'),
    ];

    const health = HealthProfile(
      heightCm: '171',
      weightKg: '64',
      checks: {
        'visus': true,
        'butawarna': true,
        'gigi': true,
        'tht': true,
        'postur': true,
        'medis': false,
        'berkas': false,
      },
    );

    final game = GameState(
      streak: 15,
      longestStreak: 15,
      lastActiveDate: today,
      freezes: 2,
      freezeLog: [DateHelper.addDays(today, -22)],
      exp: 1480,
      coins: 245,
      totalCoins: 395,
      themesOwned: const ['strive'],
      theme: 'strive',
      viewMode: 'combined',
      claimedChests: const ['chest-1'],
      claimedQuests: const {},
      soundEnabled: true,
      dailyGoal: 90,
    );

    return DemoDataset(
      profile: profile,
      logs: logs,
      tryouts: tryouts,
      samapta: samapta,
      psikotes: psikotes,
      syllabus: syllabus,
      vault: vault,
      mistakes: mistakes,
      planner: planner,
      health: health,
      game: game,
    );
  }
}
