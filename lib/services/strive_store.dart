import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/strive_datasets.dart';
import '../models/strive_models.dart';
import '../theme/strive_theme.dart';
import 'analytics_engine.dart';
import 'demo_builder.dart';
import 'notification_service.dart';

class StriveStore extends ChangeNotifier {
  static const _kAccounts = 'strive_v2_accounts';
  static const _kActiveAcc = 'strive_v2_active_account';
  static const _kGoogleCid = 'strive_v2_google_cid';

  late SharedPreferences _prefs;
  bool initialized = false;

  List<StriveAccount> accounts = [];
  StriveAccount? activeAccount;
  String googleClientId = '';

  UserProfile? profile;
  UserProfile? draftProfile;
  List<StudyLog> logs = [];
  List<TryoutRecord> tryouts = [];
  List<SamaptaRecord> samapta = [];
  List<PsikotesRecord> psikotes = [];
  Map<String, String> syllabus = {};
  List<VaultLink> vault = [];
  List<MistakeNote> mistakes = [];
  List<PlannerItem> planner = [];
  HealthProfile health = const HealthProfile();
  GameState game = const GameState();

  int todaySyllabusHits = 0;
  String? pendingToast;

  StrivePalette get palette => StriveColors.paletteOf(game.theme);

  String get _accPrefix => activeAccount == null ? 'guest' : 'acc_${activeAccount!.id}';
  String _key(String name) => 'strive_${_accPrefix}_$name';

  String _uid() => '${DateTime.now().microsecondsSinceEpoch}';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    googleClientId = _prefs.getString(_kGoogleCid) ?? '';
    final accRaw = _prefs.getString(_kAccounts);
    if (accRaw != null) {
      try {
        final decoded = jsonDecode(accRaw) as List;
        accounts = decoded.map((e) => StriveAccount.fromJson(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }

    final activeId = _prefs.getString(_kActiveAcc);
    if (activeId != null) {
      for (final a in accounts) {
        if (a.id == activeId) {
          activeAccount = a;
          break;
        }
      }
    }

    if (activeAccount != null) {
      _loadUserData();
      _syncNotifications();
    }
    initialized = true;
    notifyListeners();
  }

  Map<String, dynamic>? _safeDecodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  void _saveAccounts() {
    _prefs.setString(_kAccounts, jsonEncode(accounts.map((a) => a.toJson()).toList()));
    if (activeAccount != null) {
      _prefs.setString(_kActiveAcc, activeAccount!.id);
    } else {
      _prefs.remove(_kActiveAcc);
    }
  }

  void _loadUserData() {
    final pMap = _safeDecodeMap(_prefs.getString(_key('profile')));
    profile = pMap != null ? UserProfile.fromJson(pMap) : null;

    final gMap = _safeDecodeMap(_prefs.getString(_key('game')));
    game = gMap != null
        ? AnalyticsEngine.reconcileStreak(GameState.fromJson(gMap))
        : const GameState();

    logs = _decodeList(_key('logs'), (m) => StudyLog.fromJson(m));
    tryouts = _decodeList(_key('tryouts'), (m) => TryoutRecord.fromJson(m));
    samapta = _decodeList(_key('samapta'), (m) => SamaptaRecord.fromJson(m));
    psikotes = _decodeList(_key('psikotes'), (m) => PsikotesRecord.fromJson(m));
    vault = _decodeList(_key('vault'), (m) => VaultLink.fromJson(m));
    mistakes = _decodeList(_key('mistakes'), (m) => MistakeNote.fromJson(m));
    planner = _decodeList(_key('planner'), (m) => PlannerItem.fromJson(m));

    final sMap = _safeDecodeMap(_prefs.getString(_key('syllabus')));
    syllabus = sMap != null
        ? sMap.map((k, v) => MapEntry(k, v.toString()))
        : {};

    final hMap = _safeDecodeMap(_prefs.getString(_key('health')));
    health = hMap != null ? HealthProfile.fromJson(hMap) : const HealthProfile();

    final hitsMap = _safeDecodeMap(_prefs.getString(_key('syllabus_hits')));
    if (hitsMap != null && hitsMap['date']?.toString() == DateHelper.todayStr()) {
      todaySyllabusHits = (hitsMap['count'] as num?)?.toInt() ?? 0;
    } else {
      todaySyllabusHits = 0;
    }
  }

  List<T> _decodeList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).map((e) => fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (_) {
      return [];
    }
  }

  void _persistAll() {
    if (activeAccount == null) return;
    if (profile != null) {
      _prefs.setString(_key('profile'), jsonEncode(profile!.toJson()));
    } else {
      _prefs.remove(_key('profile'));
    }
    _prefs.setString(_key('game'), jsonEncode(game.toJson()));
    _prefs.setString(_key('logs'), jsonEncode(logs.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('tryouts'), jsonEncode(tryouts.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('samapta'), jsonEncode(samapta.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('psikotes'), jsonEncode(psikotes.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('syllabus'), jsonEncode(syllabus));
    _prefs.setString(_key('vault'), jsonEncode(vault.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('mistakes'), jsonEncode(mistakes.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('planner'), jsonEncode(planner.map((e) => e.toJson()).toList()));
    _prefs.setString(_key('health'), jsonEncode(health.toJson()));
    _prefs.setString(
      _key('syllabus_hits'),
      jsonEncode({'date': DateHelper.todayStr(), 'count': todaySyllabusHits}),
    );
  }

  void _syncNotifications() {
    final today = DateHelper.todayStr();
    final studiedToday = logs.any((l) => l.date == today) || game.lastActiveDate == today;
    NotificationService.instance.scheduleStreakGuard(
      enabled: game.reminderEnabled,
      streak: game.streak,
      hour: game.reminderHour,
      minute: game.reminderMinute,
      studiedToday: studiedToday,
    );
    NotificationService.instance.scheduleExamMilestones(
      enabled: game.reminderEnabled,
      utbkIso: profile?.examDates['utbk'],
      kedinasanIso: profile?.examDates['kedinasan'],
    );
  }

  Future<void> setReminderSettings({bool? enabled, int? hour, int? minute}) async {
    if (enabled == true) {
      await NotificationService.instance.requestPermission();
    }
    game = game.copyWith(
      reminderEnabled: enabled ?? game.reminderEnabled,
      reminderHour: hour ?? game.reminderHour,
      reminderMinute: minute ?? game.reminderMinute,
    );
    _persistAll();
    _syncNotifications();
    notifyListeners();
  }

  Future<void> sendTestReminder() async {
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.showInstant(
      title: 'Pengingat Strive Aktif!',
      body: 'Notifikasi anti-putus streak & alarm selesai sesi fokus sudah siap menemanimu.',
    );
    emitToast('Notifikasi uji coba dikirim.');
  }

  // Pure-Dart salted SHA-256 password hashing (zero extra dependencies).
  static String hashLocalPassword(String email, String rawPassword) {
    final input = utf8.encode('strive2027::${email.trim().toLowerCase()}::$rawPassword');
    final digest = _sha256Hex(input);
    return 'sha256:v1:$digest';
  }

  static bool verifyLocalPassword(String email, String inputPassword, String stored) {
    if (stored.startsWith('sha256:v1:')) {
      return stored == hashLocalPassword(email, inputPassword);
    }
    return stored == inputPassword;
  }

  static String _sha256Hex(List<int> data) {
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
      0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
      0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
      0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
      0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
      0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];
    int rotr(int x, int n) => ((x >>> n) | ((x << (32 - n)) & 0xffffffff)) & 0xffffffff;

    final bitLen = data.length * 8;
    final paddedLen = ((data.length + 9 + 63) ~/ 64) * 64;
    final buf = Uint8List(paddedLen);
    buf.setRange(0, data.length, data);
    buf[data.length] = 0x80;
    final bd = ByteData.sublistView(buf);
    bd.setUint32(paddedLen - 8, (bitLen ~/ 0x100000000) & 0xffffffff);
    bd.setUint32(paddedLen - 4, bitLen & 0xffffffff);

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);
    for (var offset = 0; offset < paddedLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + i * 4);
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }
      var a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
      for (var i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;
        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final out = StringBuffer();
    for (final v in [h0, h1, h2, h3, h4, h5, h6, h7]) {
      out.write(v.toRadixString(16).padLeft(8, '0'));
    }
    return out.toString();
  }

  void saveGoogleClientId(String cid) {
    googleClientId = cid.trim();
    _prefs.setString(_kGoogleCid, googleClientId);
    notifyListeners();
  }

  void _haptic() {
    if (game.soundEnabled) HapticFeedback.lightImpact();
  }

  void emitToast(String msg) {
    pendingToast = msg;
    notifyListeners();
  }

  String? consumeToast() {
    final t = pendingToast;
    pendingToast = null;
    return t;
  }

  // ==================== AUTH (GMAIL / GOOGLE / DEMO) ====================
  static bool isValidGmail(String email) {
    final e = email.trim().toLowerCase();
    return RegExp(r'^[a-z0-9._%+-]+@gmail\.com$').hasMatch(e);
  }

  String? registerGmail({required String name, required String email, required String password}) {
    final cleanEmail = email.trim().toLowerCase();
    if (name.trim().length < 2) return 'Masukkan nama panggilan minimal 2 huruf.';
    if (!isValidGmail(cleanEmail)) return 'Gunakan alamat Gmail yang valid (@gmail.com).';
    if (password.length < 6) return 'Kata sandi minimal 6 karakter.';
    if (accounts.any((a) => a.email.toLowerCase() == cleanEmail)) {
      return 'Email Gmail ini sudah terdaftar. Silakan pindah ke tab Masuk.';
    }
    final acc = StriveAccount(
      id: _uid(),
      name: name.trim(),
      email: cleanEmail,
      password: hashLocalPassword(cleanEmail, password),
      provider: 'gmail',
    );
    accounts = [...accounts, acc];
    activeAccount = acc;
    _saveAccounts();
    _loadUserData();
    draftProfile = null;
    notifyListeners();
    return null;
  }

  String? loginGmail({required String email, required String password}) {
    final cleanEmail = email.trim().toLowerCase();
    if (!isValidGmail(cleanEmail)) return 'Masukkan alamat Gmail (@gmail.com) yang valid.';
    final found = accounts.where((a) => a.email.toLowerCase() == cleanEmail).toList();
    if (found.isEmpty) return 'Akun Gmail belum terdaftar. Silakan daftar terlebih dahulu.';
    var acc = found.first;
    if (acc.provider == 'gmail' && !verifyLocalPassword(cleanEmail, password, acc.password)) {
      return 'Kata sandi tidak cocok.';
    }
    // Transparently upgrade legacy plaintext local passwords to salted SHA-256.
    if (acc.provider == 'gmail' && !acc.password.startsWith('sha256:v1:')) {
      acc = StriveAccount(
        id: acc.id,
        name: acc.name,
        email: acc.email,
        password: hashLocalPassword(cleanEmail, password),
        provider: acc.provider,
      );
      accounts = accounts.map((a) => a.id == acc.id ? acc : a).toList();
    }
    activeAccount = acc;
    _saveAccounts();
    _loadUserData();
    _syncNotifications();
    notifyListeners();
    return null;
  }

  void signInGoogle({required String email, required String name}) {
    final cleanEmail = email.trim().toLowerCase();
    final existing = accounts.where((a) => a.email.toLowerCase() == cleanEmail).toList();
    StriveAccount acc;
    if (existing.isNotEmpty) {
      acc = existing.first;
    } else {
      final displayName = name.trim().isNotEmpty ? name.trim() : cleanEmail.split('@').first;
      acc = StriveAccount(id: _uid(), name: displayName, email: cleanEmail, provider: 'google');
      accounts = [...accounts, acc];
    }
    activeAccount = acc;
    _saveAccounts();
    _loadUserData();
    notifyListeners();
  }

  void loadDemo() {
    const demoEmail = 'demo.raka@gmail.com';
    final existing = accounts.where((a) => a.email == demoEmail).toList();
    final acc = existing.isNotEmpty
        ? existing.first
        : const StriveAccount(id: 'demo_raka', name: 'Raka', email: demoEmail, provider: 'demo');
    if (existing.isEmpty) {
      accounts = [...accounts, acc];
    }
    activeAccount = acc;
    _saveAccounts();

    final d = DemoBuilder.build();
    profile = d.profile;
    logs = d.logs;
    tryouts = d.tryouts;
    samapta = d.samapta;
    psikotes = d.psikotes;
    syllabus = d.syllabus;
    vault = d.vault;
    mistakes = d.mistakes;
    planner = d.planner;
    health = d.health;
    game = d.game;
    _persistAll();
    emitToast('Data Demo 4 Bulan berhasil dimuat!');
    notifyListeners();
  }

  void completeOnboarding(UserProfile newProfile) {
    profile = newProfile;
    draftProfile = null;
    final defaultView = (newProfile.hasPtn && newProfile.hasKedinasan)
        ? 'combined'
        : (newProfile.hasKedinasan ? 'kedinasan' : 'ptn');
    game = game.copyWith(viewMode: defaultView);
    _persistAll();
    _syncNotifications();
    emitToast('Target Strive 2027 tersimpan. Ayo mulai langkah pertamamu!');
    notifyListeners();
  }

  void updateProfile(UserProfile updated) {
    profile = updated;
    _persistAll();
    _syncNotifications();
    emitToast('Profil & target berhasil diperbarui.');
    notifyListeners();
  }

  void applyRecommendedPtn(PtnTarget target, {int slot = 1}) {
    if (profile == null) return;
    _haptic();
    final updated = slot == 2
        ? profile!.copyWith(ptn2: target)
        : profile!.copyWith(ptn1: target);
    profile = updated;
    _persistAll();
    emitToast('Pilihan $slot diubah ke ${target.univShort} - ${target.majorName}.');
    notifyListeners();
  }

  void applyRecommendedKedinasan(KedinasanTarget target) {
    if (profile == null) return;
    _haptic();
    profile = profile!.copyWith(kedinasan: target);
    _persistAll();
    emitToast('Target Kedinasan diubah ke ${target.name}.');
    notifyListeners();
  }

  void recordMicroDrill({
    required String label,
    required int exp,
    required int coins,
  }) {
    _haptic();
    _grantReward(exp, coins, markActive: true);
    _persistAll();
    _syncNotifications();
    emitToast('$label selesai! +$exp EXP & +$coins Koin.');
    notifyListeners();
  }

  void logout({String mode = 'account'}) {
    if (mode == 'account-recustomize' && activeAccount != null) {
      draftProfile = profile;
      profile = null;
      _persistAll();
    } else if (mode == 'reset' && activeAccount != null) {
      for (final k in ['profile', 'game', 'logs', 'tryouts', 'samapta', 'psikotes', 'syllabus', 'vault', 'mistakes', 'planner', 'health']) {
        _prefs.remove(_key(k));
      }
      accounts = accounts.where((a) => a.id != activeAccount!.id).toList();
      profile = null;
      draftProfile = null;
      logs = [];
      tryouts = [];
      samapta = [];
      psikotes = [];
      syllabus = {};
      vault = [];
      mistakes = [];
      planner = [];
      health = const HealthProfile();
      game = const GameState();
    }
    activeAccount = null;
    _saveAccounts();
    notifyListeners();
  }

  // ==================== ACTIONS & GAMIFICATION ====================
  void setViewMode(String mode) {
    _haptic();
    game = game.copyWith(viewMode: mode);
    _persistAll();
    notifyListeners();
  }

  void toggleSound() {
    game = game.copyWith(soundEnabled: !game.soundEnabled);
    _persistAll();
    notifyListeners();
  }

  void _grantReward(int exp, int coins, {bool markActive = false}) {
    var nextGame = game.copyWith(
      exp: game.exp + exp,
      coins: game.coins + coins,
      totalCoins: game.totalCoins + coins,
    );
    if (markActive) {
      nextGame = AnalyticsEngine.registerActivity(nextGame).game;
    }
    game = nextGame;
  }

  ({int exp, int coins, bool increased}) logSession({
    required String track,
    required String subtest,
    required String type,
    required int minutes,
    required String mood,
  }) {
    _haptic();
    final today = DateHelper.todayStr();
    logs = [
      StudyLog(id: _uid(), date: today, track: track, subtest: subtest, type: type, minutes: minutes, mood: mood),
      ...logs,
    ];
    final rew = AnalyticsEngine.sessionReward(minutes, mood, type);
    final act = AnalyticsEngine.registerActivity(game);
    game = act.game.copyWith(
      exp: act.game.exp + rew.exp,
      coins: act.game.coins + rew.coins,
      totalCoins: act.game.totalCoins + rew.coins,
    );
    _persistAll();
    _syncNotifications();
    notifyListeners();
    return (exp: rew.exp, coins: rew.coins, increased: act.increased);
  }

  void claimQuest(String questId, int exp, int coins) {
    final today = DateHelper.todayStr();
    final current = List<String>.from(game.claimedQuests[today] ?? []);
    if (current.contains(questId)) return;
    _haptic();
    current.add(questId);
    final map = Map<String, List<String>>.from(game.claimedQuests);
    map[today] = current;
    game = game.copyWith(claimedQuests: map);
    _grantReward(exp, coins);
    _persistAll();
    emitToast('Misi selesai! +$exp EXP & +$coins Koin.');
    notifyListeners();
  }

  void claimChest(String chestId) {
    if (game.claimedChests.contains(chestId)) return;
    _haptic();
    game = game.copyWith(claimedChests: [...game.claimedChests, chestId]);
    _grantReward(25, 20);
    _persistAll();
    emitToast('Peti hadiah dibuka! +25 EXP & +20 Koin.');
    notifyListeners();
  }

  void buyFreeze() {
    if (game.freezes >= StriveDatasets.maxFreezes || game.coins < StriveDatasets.freezePrice) return;
    _haptic();
    game = game.copyWith(
      freezes: game.freezes + 1,
      coins: game.coins - StriveDatasets.freezePrice,
    );
    _persistAll();
    emitToast('Streak Freeze berhasil dibeli!');
    notifyListeners();
  }

  void buyOrSelectTheme(String themeId) {
    final pal = StriveColors.paletteOf(themeId);
    if (game.themesOwned.contains(themeId)) {
      _haptic();
      game = game.copyWith(theme: themeId);
      _persistAll();
      emitToast('Tema ${pal.name} diaktifkan.');
      notifyListeners();
      return;
    }
    if (game.coins < pal.price) return;
    _haptic();
    game = game.copyWith(
      coins: game.coins - pal.price,
      themesOwned: [...game.themesOwned, themeId],
      theme: themeId,
    );
    _persistAll();
    emitToast('Tema ${pal.name} dibuka & diaktifkan!');
    notifyListeners();
  }

  // ==================== TRYOUT / SKD / PSIKOTES / SAMAPTA ====================
  void addTryout({required String track, required String platform, required String date, required Map<String, double> scores}) {
    _haptic();
    tryouts = [TryoutRecord(id: _uid(), track: track, platform: platform, date: date, scores: scores), ...tryouts];
    _grantReward(50, 10, markActive: true);
    _persistAll();
    emitToast('TryOut ${track.toUpperCase()} tercatat (+50 EXP & +10 Koin).');
    notifyListeners();
  }

  void deleteTryout(String id) {
    tryouts = tryouts.where((e) => e.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  void addPsikotes(PsikotesRecord rec) {
    _haptic();
    psikotes = [rec, ...psikotes];
    _grantReward(40, 8, markActive: true);
    _persistAll();
    emitToast('Catatan Psikotes tersimpan (+40 EXP & +8 Koin).');
    notifyListeners();
  }

  void deletePsikotes(String id) {
    psikotes = psikotes.where((e) => e.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  void addSamapta(SamaptaRecord rec) {
    _haptic();
    samapta = [rec, ...samapta];
    _grantReward(60, 12, markActive: true);
    _persistAll();
    emitToast('Tes Fisik Samapta tersimpan (+60 EXP & +12 Koin).');
    notifyListeners();
  }

  void deleteSamapta(String id) {
    samapta = samapta.where((e) => e.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  void updateHealth({String? heightCm, String? weightKg}) {
    health = health.copyWith(heightCm: heightCm, weightKg: weightKg);
    _persistAll();
    notifyListeners();
  }

  void toggleHealthCheck(String id) {
    _haptic();
    final next = Map<String, bool>.from(health.checks);
    next[id] = !(next[id] ?? false);
    health = health.copyWith(checks: next);
    _persistAll();
    notifyListeners();
  }

  // ==================== SYLLABUS / MISTAKES / VAULT / PLANNER ====================
  void cycleSyllabus(String topicId) {
    _haptic();
    final cur = syllabus[topicId] ?? 'red';
    final next = cur == 'red' ? 'yellow' : (cur == 'yellow' ? 'green' : 'red');
    syllabus = {...syllabus, topicId: next};
    todaySyllabusHits++;
    if (next == 'green' && cur != 'green') {
      _grantReward(5, 1);
    }
    _persistAll();
    notifyListeners();
  }

  void addMistake({required String track, required String subtest, required String topic, required String reason, required String note}) {
    _haptic();
    mistakes = [
      MistakeNote(id: _uid(), track: track, subtest: subtest, topic: topic, reason: reason, note: note, createdAt: DateHelper.todayStr()),
      ...mistakes,
    ];
    todaySyllabusHits++;
    _grantReward(10, 2);
    _persistAll();
    emitToast('Catatan salah disimpan (+10 EXP).');
    notifyListeners();
  }

  void toggleMistakeResolved(String id) {
    _haptic();
    mistakes = mistakes.map((m) => m.id == id ? m.copyWith(resolved: !m.resolved) : m).toList();
    _persistAll();
    notifyListeners();
  }

  void deleteMistake(String id) {
    mistakes = mistakes.where((m) => m.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  void addVault({required String track, required String title, required String url, String note = ''}) {
    _haptic();
    var cleanUrl = url.trim();
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(cleanUrl)) {
      cleanUrl = 'https://$cleanUrl';
    }
    vault = [
      VaultLink(id: _uid(), track: track, title: title, url: cleanUrl, note: note, createdAt: DateHelper.todayStr()),
      ...vault,
    ];
    _grantReward(3, 0);
    _persistAll();
    emitToast('Link disimpan ke Brankas.');
    notifyListeners();
  }

  void deleteVault(String id) {
    vault = vault.where((v) => v.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  void addPlanItem({required int day, required String time, required String title, required String track}) {
    _haptic();
    planner = [...planner, PlannerItem(id: _uid(), day: day, time: time, title: title, track: track)];
    _persistAll();
    notifyListeners();
  }

  void togglePlanDone(String id) {
    _haptic();
    final today = DateHelper.todayStr();
    planner = planner.map((p) {
      if (p.id != id) return p;
      final dates = List<String>.from(p.doneDates);
      if (dates.contains(today)) {
        dates.remove(today);
      } else {
        dates.add(today);
      }
      return p.copyWith(doneDates: dates);
    }).toList();
    _persistAll();
    notifyListeners();
  }

  void deletePlanItem(String id) {
    planner = planner.where((p) => p.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  // ==================== BACKUP JSON EXPORT / IMPORT ====================
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'strive',
      'version': '2.7.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile?.toJson(),
      'game': game.toJson(),
      'logs': logs.map((e) => e.toJson()).toList(),
      'tryouts': tryouts.map((e) => e.toJson()).toList(),
      'samapta': samapta.map((e) => e.toJson()).toList(),
      'psikotes': psikotes.map((e) => e.toJson()).toList(),
      'syllabus': syllabus,
      'vault': vault.map((e) => e.toJson()).toList(),
      'mistakes': mistakes.map((e) => e.toJson()).toList(),
      'planner': planner.map((e) => e.toJson()).toList(),
      'health': health.toJson(),
    });
  }

  bool importBackupJson(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['profile'] is Map<String, dynamic>) profile = UserProfile.fromJson(j['profile']);
      if (j['game'] is Map<String, dynamic>) game = GameState.fromJson(j['game']);
      if (j['logs'] is List) logs = (j['logs'] as List).map((e) => StudyLog.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['tryouts'] is List) tryouts = (j['tryouts'] as List).map((e) => TryoutRecord.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['samapta'] is List) samapta = (j['samapta'] as List).map((e) => SamaptaRecord.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['psikotes'] is List) psikotes = (j['psikotes'] as List).map((e) => PsikotesRecord.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['syllabus'] is Map) syllabus = Map<String, String>.from(j['syllabus']);
      if (j['vault'] is List) vault = (j['vault'] as List).map((e) => VaultLink.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['mistakes'] is List) mistakes = (j['mistakes'] as List).map((e) => MistakeNote.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['planner'] is List) planner = (j['planner'] as List).map((e) => PlannerItem.fromJson(Map<String, dynamic>.from(e))).toList();
      if (j['health'] is Map<String, dynamic>) health = HealthProfile.fromJson(j['health']);
      _persistAll();
      emitToast('Backup JSON berhasil dipulihkan!');
      notifyListeners();
      return true;
    } catch (_) {
      emitToast('Format JSON tidak valid.');
      return false;
    }
  }
}
