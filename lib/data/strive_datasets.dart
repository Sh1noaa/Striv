import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/strive_models.dart';
import '../services/samapta_engine.dart';

class SubtestDef {
  final String id;
  final String name;
  final String short;
  final String group;
  final int min;
  final int max;
  final int pg;

  const SubtestDef({
    required this.id,
    required this.name,
    required this.short,
    this.group = '',
    this.min = 0,
    this.max = 1000,
    this.pg = 0,
  });
}

class KedinasanMajorItem {
  final String id;
  final String name;
  final String degree;
  final int skdTarget;
  final int samaptaMin;
  final String note;
  final String searchText;

  KedinasanMajorItem({
    required this.id,
    required this.name,
    this.degree = 'D4',
    required this.skdTarget,
    required this.samaptaMin,
    this.note = '',
  }) : searchText = '${name.toLowerCase()} ${degree.toLowerCase()}';
}

class KedinasanItem {
  final String id;
  final String short;
  final String name;
  final String ministry;
  final String group;
  final String city;
  final int skdTarget;
  final int samaptaMin;
  final List<String> stages;
  final String tier;
  final String note;
  final List<KedinasanMajorItem> majors;
  final String searchText;

  const KedinasanItem({
    required this.id,
    required this.short,
    required this.name,
    required this.ministry,
    this.group = 'Ikatan Dinas',
    this.city = 'Indonesia',
    required this.skdTarget,
    required this.samaptaMin,
    required this.stages,
    required this.tier,
    required this.note,
    this.majors = const [],
    this.searchText = '',
  });

  String get effectiveSearch => searchText.isNotEmpty
      ? searchText
      : '${short.toLowerCase()} ${name.toLowerCase()} ${ministry.toLowerCase()} ${group.toLowerCase()} ${city.toLowerCase()}';
}

class PtnMajorItem {
  final String id;
  final String name;
  final String category;
  final String degree;
  final int targetScore;
  final String tier;
  final String accreditation;
  final String searchText;

  PtnMajorItem({
    required this.id,
    required this.name,
    required this.category,
    this.degree = 'S1',
    required this.targetScore,
    required this.tier,
    this.accreditation = 'Unggul',
  }) : searchText = '${name.toLowerCase()} ${degree.toLowerCase()} ${category.toLowerCase()}';
}

class PtnUniversityItem {
  final String id;
  final String name;
  final String shortName;
  final String type;
  final String province;
  final String region;
  final List<PtnMajorItem> majors;
  final String searchText;

  PtnUniversityItem({
    required this.id,
    required this.name,
    required this.shortName,
    this.type = 'PTN Akademik',
    this.province = '',
    this.region = '',
    required this.majors,
  }) : searchText =
            '${name.toLowerCase()} ${shortName.toLowerCase()} ${province.toLowerCase()} ${region.toLowerCase()} ${type.toLowerCase()}';
}

class SyllabusTopic {
  final String id;
  final String name;
  const SyllabusTopic({required this.id, required this.name});
}

class SyllabusSection {
  final String id;
  final String name;
  final List<SyllabusTopic> topics;
  const SyllabusSection({required this.id, required this.name, required this.topics});
}

class SyllabusGroup {
  final String track;
  final String name;
  final List<SyllabusSection> sections;
  const SyllabusGroup({required this.track, required this.name, required this.sections});
}

class HealthCheckItem {
  final String id;
  final String title;
  final String desc;
  const HealthCheckItem({required this.id, required this.title, required this.desc});
}

class StriveDatasets {
  static const int utbkMax = 1000;
  static const int tkaMin = 200;
  static const int tkaMax = 800;
  static const int skdMax = 550;
  static const int samaptaPass = 65;
  static const int samaptaSafe = 70;
  static const int psikotesTarget = 70;
  static const int freezePrice = 50;
  static const int maxFreezes = 3;

  static const Map<String, String> defaultExamDates = {
    'utbk': '2027-04-21',
    'kedinasan': '2027-07-12',
  };

  static const Map<String, Map<String, String>> tracks = {
    'utbk': {'id': 'utbk', 'name': 'UTBK-SNBT', 'short': 'UTBK', 'group': 'ptn'},
    'tka': {'id': 'tka', 'name': 'TKA', 'short': 'TKA', 'group': 'ptn'},
    'skd': {'id': 'skd', 'name': 'SKD CAT', 'short': 'SKD', 'group': 'kedinasan'},
    'psikotes': {'id': 'psikotes', 'name': 'Psikotes', 'short': 'Psikotes', 'group': 'kedinasan'},
    'samapta': {'id': 'samapta', 'name': 'Samapta', 'short': 'Samapta', 'group': 'kedinasan'},
  };

  static const List<SubtestDef> utbkSubtests = [
    SubtestDef(id: 'PU', name: 'Penalaran Umum', short: 'PU', group: 'TPS', max: utbkMax),
    SubtestDef(id: 'PPU', name: 'Pengetahuan & Pemahaman Umum', short: 'PPU', group: 'TPS', max: utbkMax),
    SubtestDef(id: 'PBM', name: 'Pemahaman Bacaan & Menulis', short: 'PBM', group: 'TPS', max: utbkMax),
    SubtestDef(id: 'PK', name: 'Pengetahuan Kuantitatif', short: 'PK', group: 'TPS', max: utbkMax),
    SubtestDef(id: 'LBI', name: 'Literasi Bahasa Indonesia', short: 'LBI', group: 'Literasi', max: utbkMax),
    SubtestDef(id: 'LBE', name: 'Literasi Bahasa Inggris', short: 'LBE', group: 'Literasi', max: utbkMax),
    SubtestDef(id: 'PM', name: 'Penalaran Matematika', short: 'PM', group: 'Literasi', max: utbkMax),
  ];

  static const List<SubtestDef> tkaSaintek = [
    SubtestDef(id: 'MTL', name: 'Matematika Lanjut', short: 'MTL', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'FIS', name: 'Fisika', short: 'FIS', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'KIM', name: 'Kimia', short: 'KIM', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'BIO', name: 'Biologi', short: 'BIO', min: tkaMin, max: tkaMax),
  ];

  static const List<SubtestDef> tkaSoshum = [
    SubtestDef(id: 'EKO', name: 'Ekonomi', short: 'EKO', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'GEO', name: 'Geografi', short: 'GEO', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'SOS', name: 'Sosiologi', short: 'SOS', min: tkaMin, max: tkaMax),
    SubtestDef(id: 'SEJ', name: 'Sejarah', short: 'SEJ', min: tkaMin, max: tkaMax),
  ];

  static const List<SubtestDef> skdSubtests = [
    SubtestDef(id: 'TWK', name: 'Tes Wawasan Kebangsaan', short: 'TWK', max: 150, pg: 65),
    SubtestDef(id: 'TIU', name: 'Tes Intelegensia Umum', short: 'TIU', max: 175, pg: 80),
    SubtestDef(id: 'TKP', name: 'Tes Karakteristik Pribadi', short: 'TKP', max: 225, pg: 166),
  ];

  static const List<SubtestDef> psikotesItems = [
    SubtestDef(id: 'logika', name: 'Kecerdasan: Logika', short: 'Logika', max: 100, pg: 70),
    SubtestDef(id: 'verbal', name: 'Kecerdasan: Verbal', short: 'Verbal', max: 100, pg: 70),
    SubtestDef(id: 'numerik', name: 'Kecerdasan: Numerik', short: 'Numerik', max: 100, pg: 70),
    SubtestDef(id: 'kepribadian', name: 'Kepribadian', short: 'Kepribadian', max: 100, pg: 70),
    SubtestDef(id: 'kecermatan', name: 'Kecermatan (Pauli/Kraepelin)', short: 'Kecermatan', max: 100, pg: 70),
  ];

  static const List<String> platforms = [
    'Pahamify',
    'Ruangguru',
    'Zenius',
    'Edulab',
    'Brain Academy',
    'Ganesha Operation',
    'Bimbel Sekolah',
    'TO Mandiri',
  ];

  static const List<String> skdPlatforms = [
    'Simulasi CAT BKN',
    'Ruangguru Kedinasan',
    'Taruna Indonesia',
    'Bimbel Kedinasan',
    'Edu Persada',
    'TO Mandiri',
  ];

  static const List<String> mistakeReasons = [
    'Kurang Teliti',
    'Lupa Rumus / Konsep',
    'Kehabisan Waktu',
    'Salah Baca Soal',
  ];

  static const List<HealthCheckItem> healthChecklist = [
    HealthCheckItem(id: 'visus', title: 'Kesehatan Mata (Visus)', desc: 'Cek minus/silinder sesuai batas instansi tujuan.'),
    HealthCheckItem(id: 'butawarna', title: 'Bebas Buta Warna (Ishihara)', desc: 'Pastikan lulus tes angka/pola buta warna.'),
    HealthCheckItem(id: 'gigi', title: 'Kesehatan Gigi & Mulut', desc: 'Tambal gigi berlubang dan bersihkan karang gigi.'),
    HealthCheckItem(id: 'tht', title: 'THT & Tekanan Darah', desc: 'Telinga bersih dan tensi stabil di kisaran normal.'),
    HealthCheckItem(id: 'postur', title: 'Postur Tubuh & Kaki', desc: 'Cek tulang belakang, bahu seimbang, dan kaki tidak X/O berat.'),
    HealthCheckItem(id: 'medis', title: 'Medical Check-Up Dasar', desc: 'Rontgen dada, EKG ringan, dan skrining kesehatan umum.'),
    HealthCheckItem(id: 'berkas', title: 'Kelengkapan Berkas 2027', desc: 'KTP/KK, rapor/ijazah, pas foto, surat keterangan sehat.'),
  ];

  static const List<String> _sFull = ['SKD CAT', 'Psikotes', 'Samapta', 'Kesehatan', 'Wawancara'];

  static const List<KedinasanItem> kedinasanList = [
    KedinasanItem(id: 'stan', short: 'PKN STAN', name: 'Politeknik Keuangan Negara STAN', ministry: 'Kemenkeu', skdTarget: 450, samaptaMin: 65, stages: ['SKD CAT', 'Tes Potensi Akademik', 'Tes Kesehatan & Kebugaran'], tier: 'Sangat Ketat', note: 'Cut-off SKD STAN rutin di atas 440 untuk formasi umum.'),
    KedinasanItem(id: 'stis', short: 'Polstat STIS', name: 'Politeknik Statistika STIS (Polstat)', ministry: 'BPS', skdTarget: 445, samaptaMin: 65, stages: ['SKD CAT', 'Tes Matematika', 'Psikotes', 'Kesehatan & Kebugaran', 'Wawancara'], tier: 'Sangat Ketat', note: 'Ada tes Matematika tertulis setelah SKD. Latih juga PK dan PM.'),
    KedinasanItem(id: 'ipdn', short: 'IPDN', name: 'Institut Pemerintahan Dalam Negeri', ministry: 'Kemendagri', skdTarget: 420, samaptaMin: 65, stages: _sFull, tier: 'Ketat', note: 'Kuota per provinsi membuat passing grade bervariasi antar daerah.'),
    KedinasanItem(id: 'stin', short: 'STIN', name: 'Sekolah Tinggi Intelijen Negara', ministry: 'BIN', skdTarget: 430, samaptaMin: 70, stages: _sFull, tier: 'Sangat Ketat', note: 'Psikotes dan samapta sangat menentukan. Target fisik minimal aman 70.'),
    KedinasanItem(id: 'poltekip', short: 'Poltekip', name: 'Politeknik Ilmu Pemasyarakatan', ministry: 'Kemenimipas', skdTarget: 405, samaptaMin: 65, stages: _sFull, tier: 'Ketat', note: 'Samapta dan postur tubuh menjadi faktor penentu utama.'),
    KedinasanItem(id: 'poltekim', short: 'Poltekim', name: 'Politeknik Imigrasi', ministry: 'Kemenimipas', skdTarget: 410, samaptaMin: 65, stages: _sFull, tier: 'Ketat', note: 'Kemampuan Bahasa Inggris menjadi nilai tambah penting.'),
    KedinasanItem(id: 'ssn', short: 'Poltek SSN', name: 'Politeknik Siber dan Sandi Negara', ministry: 'BSSN', skdTarget: 435, samaptaMin: 65, stages: ['SKD CAT', 'Psikotes', 'Tes Akademik', 'Samapta', 'Kesehatan', 'Wawancara'], tier: 'Sangat Ketat', note: 'Skor TIU tinggi sangat membantu pada tahap seleksi awal.'),
    KedinasanItem(id: 'stmkg', short: 'STMKG', name: 'Sekolah Tinggi Meteorologi Klimatologi & Geofisika', ministry: 'BMKG', skdTarget: 430, samaptaMin: 65, stages: ['SKD CAT', 'Psikotes', 'Kesehatan', 'Wawancara'], tier: 'Ketat', note: 'Fokus pada skor SKD tinggi dan kesiapan tes kesehatan.'),
    KedinasanItem(id: 'stip', short: 'STIP Jakarta', name: 'Sekolah Tinggi Ilmu Pelayaran (Kemenhub)', ministry: 'Kemenhub', skdTarget: 395, samaptaMin: 65, stages: _sFull, tier: 'Sedang', note: 'Samapta dan renang 25 m wajib untuk taruna pelayaran.'),
    KedinasanItem(id: 'sttd', short: 'PTDI-STTD', name: 'Politeknik Transportasi Darat Indonesia (Kemenhub)', ministry: 'Kemenhub', skdTarget: 395, samaptaMin: 65, stages: _sFull, tier: 'Sedang', note: 'Tes kesamaptaan dan kesehatan memiliki standar ketat.'),
    KedinasanItem(id: 'akmil', short: 'Akmil', name: 'Akademi Militer (TNI AD)', ministry: 'TNI', skdTarget: 400, samaptaMin: 70, stages: ['Administrasi', 'Kesehatan', 'Samapta', 'Psikotes', 'Akademik', 'Mental Ideologi'], tier: 'Sangat Ketat', note: 'Tidak memakai SKD BKN; skor TO SKD dipakai sebagai simulasi akademik.'),
    KedinasanItem(id: 'akpol', short: 'Akpol', name: 'Akademi Kepolisian', ministry: 'Polri', skdTarget: 405, samaptaMin: 70, stages: ['Administrasi', 'Kesehatan', 'Psikotes', 'Akademik', 'Samapta', 'PMK'], tier: 'Sangat Ketat', note: 'Tidak memakai SKD BKN; gunakan TO SKD dan Psikotes sebagai latihan rutin.'),
  ];

  static List<PtnUniversityItem>? _cachedUniversities;
  static List<KedinasanItem>? _cachedKedinasan;

  static Future<List<PtnUniversityItem>> loadUniversities() async {
    if (_cachedUniversities != null) return _cachedUniversities!;
    final result = <PtnUniversityItem>[];
    try {
      final raw = await rootBundle.loadString('assets/passinggrade.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['universities'] as List?) ?? [];
      for (final u in list) {
        final um = u as Map<String, dynamic>;
        final majors = ((um['majors'] as List?) ?? []).map((mj) {
          final mm = mj as Map<String, dynamic>;
          return PtnMajorItem(
            id: (mm['id'] ?? '').toString(),
            name: (mm['name'] ?? '').toString(),
            category: (mm['category'] ?? 'Saintek').toString(),
            degree: (mm['degree'] ?? 'S1').toString(),
            targetScore: (mm['targetScore'] as num?)?.toInt() ?? 650,
            tier: (mm['tier'] ?? 'Ketat').toString(),
            accreditation: (mm['accreditation'] ?? 'Unggul').toString(),
          );
        }).toList();
        result.add(PtnUniversityItem(
          id: (um['id'] ?? '').toString(),
          name: (um['name'] ?? '').toString(),
          shortName: (um['shortName'] ?? '').toString(),
          type: (um['type'] ?? 'PTN Akademik').toString(),
          province: (um['province'] ?? '').toString(),
          region: (um['region'] ?? '').toString(),
          majors: majors,
        ));
      }
    } catch (_) {}

    if (result.isNotEmpty) {
      _cachedUniversities = result;
    }
    return result;
  }

  static Future<List<KedinasanItem>> loadKedinasan() async {
    if (_cachedKedinasan != null) return _cachedKedinasan!;
    final result = <KedinasanItem>[];
    try {
      final raw = await rootBundle.loadString('assets/kedinasan.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['institutions'] as List?) ?? [];
      for (final item in list) {
        final km = item as Map<String, dynamic>;
        final baseSkd = (km['skdTarget'] as num?)?.toInt() ?? 400;
        final baseSam = (km['samaptaMin'] as num?)?.toInt() ?? 65;
        final baseNote = (km['note'] ?? '').toString();
        final majors = ((km['majors'] as List?) ?? []).map((mj) {
          final mm = mj as Map<String, dynamic>;
          return KedinasanMajorItem(
            id: (mm['id'] ?? '').toString(),
            name: (mm['name'] ?? '').toString(),
            degree: (mm['degree'] ?? 'D4').toString(),
            skdTarget: (mm['skdTarget'] as num?)?.toInt() ?? baseSkd,
            samaptaMin: (mm['samaptaMin'] as num?)?.toInt() ?? baseSam,
            note: (mm['note'] ?? baseNote).toString(),
          );
        }).toList();
        final short = (km['short'] ?? '').toString();
        final name = (km['name'] ?? '').toString();
        final ministry = (km['ministry'] ?? '').toString();
        final group = (km['group'] ?? 'Ikatan Dinas').toString();
        final city = (km['city'] ?? 'Indonesia').toString();
        result.add(KedinasanItem(
          id: (km['id'] ?? '').toString(),
          short: short,
          name: name,
          ministry: ministry,
          group: group,
          city: city,
          skdTarget: baseSkd,
          samaptaMin: baseSam,
          stages: ((km['stages'] as List?) ?? const []).map((e) => e.toString()).toList(),
          tier: (km['tier'] ?? 'Ketat').toString(),
          note: baseNote,
          majors: majors,
          searchText:
              '${short.toLowerCase()} ${name.toLowerCase()} ${ministry.toLowerCase()} ${group.toLowerCase()} ${city.toLowerCase()}',
        ));
      }
    } catch (_) {}

    if (result.isEmpty) {
      return kedinasanList;
    }
    _cachedKedinasan = result;
    return result;
  }

  static List<SubtestDef> tkaSubtestsFor(UserProfile? profile) {
    final type = profile?.tkaType ?? 'saintek';
    final base = type == 'soshum'
        ? List<SubtestDef>.from(tkaSoshum)
        : type == 'campuran'
            ? [...tkaSaintek, ...tkaSoshum]
            : List<SubtestDef>.from(tkaSaintek);
    final custom = (profile?.tkaCustom ?? []).where((e) => e.trim().isNotEmpty).toList();
    for (var i = 0; i < custom.length; i++) {
      final n = custom[i].trim();
      base.add(SubtestDef(
        id: 'C${i + 1}',
        name: n,
        short: n.length > 6 ? n.substring(0, 6).toUpperCase() : n.toUpperCase(),
        min: tkaMin,
        max: tkaMax,
      ));
    }
    return base;
  }

  static List<SubtestDef> subtestsFor(String track, UserProfile? profile) {
    final isW = profile?.gender == 'wanita';
    switch (track) {
      case 'utbk':
        return utbkSubtests;
      case 'tka':
        return tkaSubtestsFor(profile);
      case 'skd':
        return skdSubtests;
      case 'psikotes':
        return psikotesItems;
      case 'samapta':
        return [
          const SubtestDef(id: 'lari', name: 'Lari 12 Menit', short: 'Lari 12m', max: 100, pg: 70),
          SubtestDef(id: 'pullup', name: isW ? 'Chinning' : 'Pull-up', short: isW ? 'Chinning' : 'Pull-up', max: 100, pg: 70),
          const SubtestDef(id: 'situp', name: 'Sit-up', short: 'Sit-up', max: 100, pg: 70),
          const SubtestDef(id: 'pushup', name: 'Push-up', short: 'Push-up', max: 100, pg: 70),
          const SubtestDef(id: 'shuttle', name: 'Shuttle Run 6x10m', short: 'Shuttle', max: 100, pg: 70),
          const SubtestDef(id: 'renang', name: 'Renang 25 m', short: 'Renang', max: 100, pg: 70),
        ];
      default:
        return [];
    }
  }

  static List<String> visibleTracks(UserProfile? profile, String viewMode) {
    final t = profile?.tracks ?? ['utbk'];
    final ptn = <String>[];
    if (t.contains('utbk')) ptn.add('utbk');
    if (t.contains('tka')) ptn.add('tka');
    final ked = t.contains('kedinasan') ? ['skd', 'psikotes', 'samapta'] : <String>[];
    if (viewMode == 'ptn') return ptn.isNotEmpty ? ptn : ked;
    if (viewMode == 'kedinasan') return ked.isNotEmpty ? ked : ptn;
    return [...ptn, ...ked];
  }

  static String _slug(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

  static SyllabusSection _sec(String prefix, String id, String name, List<String> topics) => SyllabusSection(
        id: '$prefix-$id',
        name: name,
        topics: topics.map((t) => SyllabusTopic(id: '$prefix-$id-${_slug(t)}', name: t)).toList(),
      );

  static List<SyllabusGroup> buildSyllabus(UserProfile? profile, List<String> activeTracks) {
    final groups = <SyllabusGroup>[];
    if (activeTracks.contains('utbk')) {
      groups.add(SyllabusGroup(track: 'utbk', name: 'UTBK-SNBT (7 Subtes)', sections: [
        _sec('utbk', 'pu', 'Penalaran Umum (PU)', ['Penalaran Induktif', 'Penalaran Deduktif (Silogisme)', 'Penalaran Kuantitatif', 'Analisis Argumen & Asumsi', 'Hubungan Sebab-Akibat']),
        _sec('utbk', 'ppu', 'Pengetahuan & Pemahaman Umum (PPU)', ['Makna Kata & Sinonim/Antonim', 'Kata Baku & Ejaan (EYD V)', 'Hubungan Antarparagraf', 'Ide Pokok & Simpulan']),
        _sec('utbk', 'pbm', 'Pemahaman Bacaan & Menulis (PBM)', ['Kalimat Efektif', 'Konjungsi & Kohesi', 'Penulisan Huruf & Tanda Baca', 'Melengkapi Paragraf']),
        _sec('utbk', 'pk', 'Pengetahuan Kuantitatif (PK)', ['Aljabar & Persamaan', 'Barisan & Deret', 'Geometri & Bangun Ruang', 'Statistika Dasar', 'Peluang & Kombinatorika', 'Perbandingan Kuantitatif']),
        _sec('utbk', 'lbi', 'Literasi Bahasa Indonesia (LBI)', ['Teks Sastra (Cerpen/Puisi)', 'Teks Informasi & Argumentasi', 'Penalaran dalam Teks', 'Evaluasi Isi Bacaan']),
        _sec('utbk', 'lbe', 'Literasi Bahasa Inggris (LBE)', ['Main Idea & Purpose', 'Vocabulary in Context', 'Inference & Implication', "Author's Attitude & Tone"]),
        _sec('utbk', 'pm', 'Penalaran Matematika (PM)', ['Bilangan & Aritmetika Sosial', 'Aljabar & Fungsi Kontekstual', 'Geometri & Pengukuran', 'Data, Statistik & Peluang']),
      ]));
    }
    if (activeTracks.contains('tka')) {
      const tkaTopics = {
        'MTL': ['Limit & Turunan', 'Integral', 'Trigonometri Lanjut', 'Vektor & Matriks', 'Logaritma & Eksponen'],
        'FIS': ['Kinematika & Dinamika', 'Usaha, Energi & Momentum', 'Listrik & Magnet', 'Gelombang & Optik', 'Fisika Modern'],
        'KIM': ['Stoikiometri', 'Termokimia & Laju Reaksi', 'Kesetimbangan & Asam-Basa', 'Elektrokimia', 'Kimia Organik'],
        'BIO': ['Sel & Jaringan', 'Genetika & Hereditas', 'Sistem Organ Manusia', 'Ekologi & Evolusi', 'Bioteknologi'],
        'EKO': ['Permintaan & Penawaran', 'Kebijakan Moneter & Fiskal', 'Akuntansi Dasar', 'Pasar & Perdagangan Internasional'],
        'GEO': ['Litosfer & Atmosfer', 'Hidrosfer & Biosfer', 'Peta, SIG & Penginderaan Jauh', 'Kependudukan & Wilayah'],
        'SOS': ['Interaksi & Lembaga Sosial', 'Stratifikasi & Mobilitas', 'Konflik & Integrasi', 'Perubahan Sosial & Penelitian'],
        'SEJ': ['Praaksara sampai Hindu-Buddha', 'Kolonialisme & Pergerakan', 'Kemerdekaan & Orde Lama', 'Orde Baru & Reformasi', 'Sejarah Dunia'],
      };
      final sections = tkaSubtestsFor(profile)
          .map((s) => _sec('tka', s.id.toLowerCase(), 'TKA: ${s.name}', tkaTopics[s.id] ?? ['Konsep Dasar', 'Latihan Soal Tipe Ujian', 'Soal HOTS', 'Review Kesalahan']))
          .toList();
      final lbl = profile?.tkaType == 'soshum' ? 'Soshum' : profile?.tkaType == 'campuran' ? 'Campuran' : 'Saintek';
      groups.add(SyllabusGroup(track: 'tka', name: 'TKA $lbl', sections: sections));
    }
    if (activeTracks.contains('skd')) {
      groups.add(SyllabusGroup(track: 'skd', name: 'SKD CAT (TWK, TIU, TKP)', sections: [
        _sec('skd', 'twk', 'TWK: Wawasan Kebangsaan', ['Nasionalisme', 'Integritas', 'Bela Negara', 'Pilar Negara (Pancasila, UUD 1945, NKRI)', 'Bahasa Negara']),
        _sec('skd', 'tiu-verbal', 'TIU: Verbal', ['Analogi', 'Silogisme', 'Analitis']),
        _sec('skd', 'tiu-numerik', 'TIU: Numerik', ['Berhitung Cepat', 'Deret Angka', 'Perbandingan Kuantitatif', 'Soal Cerita']),
        _sec('skd', 'tiu-figural', 'TIU: Figural', ['Analogi Gambar', 'Ketidaksamaan', 'Serial Gambar']),
        _sec('skd', 'tkp', 'TKP: Karakteristik Pribadi', ['Pelayanan Publik', 'Jejaring Kerja', 'Sosial Budaya', 'Teknologi Informasi & Komunikasi', 'Profesionalisme', 'Anti Radikalisme']),
      ]));
    }
    if (activeTracks.contains('psikotes')) {
      groups.add(SyllabusGroup(track: 'psikotes', name: 'Psikotes Kedinasan', sections: [
        _sec('psi', 'kecerdasan', 'Kecerdasan', ['Logika & Silogisme', 'Verbal (Sinonim, Antonim, Analogi)', 'Numerik & Deret', 'Spasial & Hadap Kubus']),
        _sec('psi', 'kepribadian', 'Kepribadian', ['EPPS', 'Inventori Kepribadian', 'Wartegg Test', 'Menggambar Orang & Pohon (DAP/HTP)', 'Konsistensi Jawaban']),
        _sec('psi', 'kecermatan', 'Kecermatan', ['Tes Pauli', 'Tes Kraepelin', 'Huruf & Angka Hilang', 'Simbol & Kode Cepat']),
      ]));
    }
    if (activeTracks.contains('samapta')) {
      final g = profile?.gender == 'wanita' ? 'wanita' : 'pria';
      String fmt(String id) => SamaptaEngine.formatRaw(id, SamaptaEngine.safeRaw(id, g));
      groups.add(SyllabusGroup(track: 'samapta', name: 'Tes Fisik / Samapta', sections: [
        SyllabusSection(
          id: 'samapta-target',
          name: 'Target Fisik Samapta (${g == 'pria' ? 'Pria' : 'Wanita'})',
          topics: [
            SyllabusTopic(id: 'samapta-target-lari', name: 'Lari 12 Menit min. ${fmt('lari')}'),
            SyllabusTopic(id: 'samapta-target-pullup', name: '${g == 'pria' ? 'Pull-up' : 'Chinning'} min. ${fmt('pullup')}'),
            SyllabusTopic(id: 'samapta-target-situp', name: 'Sit-up 1 menit min. ${fmt('situp')}'),
            SyllabusTopic(id: 'samapta-target-pushup', name: 'Push-up 1 menit min. ${fmt('pushup')}'),
            SyllabusTopic(id: 'samapta-target-shuttle', name: 'Shuttle Run maks. ${fmt('shuttle')}'),
            SyllabusTopic(id: 'samapta-target-renang', name: 'Renang 25 m maks. ${fmt('renang')}'),
            const SyllabusTopic(id: 'samapta-target-postur', name: 'Postur & BMI Ideal'),
          ],
        ),
      ]));
    }
    return groups;
  }
}
