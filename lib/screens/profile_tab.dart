import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../modals/share_card_modal.dart';
import '../modals/shop_modal.dart';
import '../modals/target_picker_sheets.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';
import '../widgets/strive_streak_logo.dart';

class ProfileTab extends StatefulWidget {
  final StriveStore store;

  const ProfileTab({super.key, required this.store});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Future<void> _exportJson() async {
    final jsonStr = widget.store.exportBackupJson();
    try {
      final stamp = DateHelper.todayStr();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/json',
              name: 'striv-backup-$stamp.json',
            ),
          ],
          text: 'Backup Data Striv 2027 ($stamp)',
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: jsonStr));
      widget.store.emitToast('Backup JSON disalin ke clipboard.');
    }
  }

  Future<void> _copyJson() async {
    final jsonStr = widget.store.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonStr));
    widget.store.emitToast('Backup JSON disalin ke clipboard.');
  }

  Future<void> _importFromFile() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final raw = utf8.decode(bytes);
      widget.store.importBackupJson(raw);
    } catch (_) {
      widget.store.emitToast('Gagal membaca file JSON. Coba Tempel JSON.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final profile = store.profile;
    final account = store.activeAccount;
    final game = store.game;
    final palette = store.palette;

    final lvl = AnalyticsEngine.levelInfo(game.exp);
    final burnout = AnalyticsEngine.computeBurnout(store.logs);
    final badges = AnalyticsEngine.evaluateBadges(
      profile: profile,
      game: game,
      logs: store.logs,
      tryouts: store.tryouts,
      samapta: store.samapta,
      syllabus: store.syllabus,
    );
    final unlockedCount = badges.where((b) => b.unlocked).length;
    final totalMins = store.logs.fold<int>(0, (acc, l) => acc + l.minutes);
    final totalHours = (totalMins / 60.0).toStringAsFixed(1);

    final capsule = profile?.timeCapsule;
    final capsuleDays = capsule != null ? DateHelper.countdown(capsule.unlockDate) : 365;
    final capsuleUnlocked = capsuleDays <= 0;

    final dragonMood = burnout.score >= 65 ? 'tired' : (game.streak >= 7 ? 'star' : 'happy');
    final subtitleText = (account != null && account.email.isNotEmpty)
        ? account.email
        : (profile?.school ?? 'Pejuang 2027');

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
      children: [
        // 1. Dreamy Sky-Blue Sunlit Mini Banner with Animated Dragon Mascot
        StriveEntrance(
          delay: Duration.zero,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: palette.brand500.withValues(alpha: 0.11),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: StriveSunlitStage(
              palette: palette,
              borderRadius: 26,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                child: Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.92),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: palette.brand500.withValues(alpha: 0.16),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: StriveMascot(
                          mood: dragonMood,
                          size: 84,
                          animated: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?.name ?? 'Pejuang 2027',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: StriveColors.midnight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 11),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Lv.${lvl.level} · ${lvl.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.brand700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 2. 3 Clean Illustrated KPI Tiles
        StriveEntrance(
          delay: const Duration(milliseconds: 60),
          child: Row(
            children: [
              Expanded(
                child: StriveStatFrame(
                  label: 'Streak',
                  value: '${game.streak} hr',
                  art: StriveStreakLogo(
                    state: game.streak > 0 ? 'active' : 'idle',
                    size: 34,
                    animated: true,
                  ),
                  palette: palette,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StriveStatFrame(
                  label: 'Jam',
                  value: '${totalHours}j',
                  art: const StriveIllustration(type: StriveArtType.stopwatch, size: 36),
                  palette: palette,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StriveStatFrame(
                  label: 'Lencana',
                  value: '$unlockedCount/${badges.length}',
                  art: const StriveIllustration(type: StriveArtType.trophy, size: 36),
                  palette: palette,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // 3. Group 1: Profil & Tampilan
        StriveEntrance(
          delay: const Duration(milliseconds: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _GroupHeading('Profil & Tampilan'),
              const SizedBox(height: 8),
              StriveCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuRow(
                      icon: 'target',
                      tone: 'brand',
                      title: 'Profil & Target',
                      palette: palette,
                      onTap: () => _openEditProfileSheet(palette),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'star',
                      tone: 'blue',
                      title: 'Kartu Progres PNG',
                      palette: palette,
                      onTap: () => showShareCardModal(context, store),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'coins',
                      tone: 'amber',
                      title: 'Streak & Tema',
                      trailingText: '${game.coins} koin',
                      palette: palette,
                      onTap: () => showShopModal(context, store),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'zap',
                      tone: 'slate',
                      title: 'Suara & Getar',
                      palette: palette,
                      trailing: Switch.adaptive(
                        value: game.soundEnabled,
                        activeTrackColor: palette.brand500,
                        onChanged: (_) => store.toggleSound(),
                      ),
                      onTap: store.toggleSound,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 4. Group 2: Insight & Progres
        StriveEntrance(
          delay: const Duration(milliseconds: 180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _GroupHeading('Insight & Progres'),
              const SizedBox(height: 8),
              StriveCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuRow(
                      icon: 'heart',
                      tone: burnout.tone,
                      title: 'Pantauan Burnout',
                      palette: palette,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StriveStatusPill(label: burnout.level, tone: burnout.tone, palette: palette),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded, size: 18, color: StriveColors.inkLight),
                        ],
                      ),
                      onTap: () => _openBurnoutSheet(burnout, palette),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'award',
                      tone: 'gold',
                      title: 'Lencana Pencapaian',
                      trailingText: '$unlockedCount/${badges.length}',
                      palette: palette,
                      onTap: () => _openBadgesSheet(badges, unlockedCount, palette),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: capsuleUnlocked ? 'unlock' : 'lock',
                      tone: 'brand',
                      title: 'Kapsul Waktu 2027',
                      trailingText: capsuleUnlocked ? 'Terbuka' : 'H-$capsuleDays',
                      palette: palette,
                      onTap: () => _openCapsuleSheet(capsuleUnlocked, capsuleDays, palette),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 5. Group 3: Data & Akun
        StriveEntrance(
          delay: const Duration(milliseconds: 240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _GroupHeading('Data & Akun'),
              const SizedBox(height: 8),
              StriveCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuRow(
                      icon: 'bell',
                      tone: game.reminderEnabled ? 'brand' : 'slate',
                      title: 'Pengingat Streak & Ujian',
                      trailingText: game.reminderEnabled
                          ? '${game.reminderHour.toString().padLeft(2, '0')}:${game.reminderMinute.toString().padLeft(2, '0')}'
                          : 'Nonaktif',
                      palette: palette,
                      onTap: () => _openReminderSheet(palette),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'book',
                      tone: 'blue',
                      title: 'Backup & Restore JSON',
                      palette: palette,
                      onTap: () => _openBackupSheet(palette),
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'star',
                      tone: 'brand',
                      title: 'Muat Data Demo 4 Bulan',
                      palette: palette,
                      onTap: store.loadDemo,
                    ),
                    const Divider(height: 1, indent: 60, color: StriveColors.line),
                    _MenuRow(
                      icon: 'fail',
                      tone: 'red',
                      title: 'Keluar Akun',
                      destructive: true,
                      palette: palette,
                      onTap: () => _openLogoutSheet(palette),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openReminderSheet(StrivePalette palette) {
    final store = widget.store;
    var enabled = store.game.reminderEnabled;
    var hour = store.game.reminderHour;

    showStriveSheet<void>(
      context: context,
      title: 'Pengingat Streak & Ujian',
      subtitle: 'Notifikasi pintar otomatis jika hari ini belum belajar',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StriveCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aktifkan Pengingat Harian',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: StriveColors.ink,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Termasuk H-30 & H-7 ujian 2027',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: StriveColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: enabled,
                    activeTrackColor: palette.brand500,
                    onChanged: (v) async {
                      setS(() => enabled = v);
                      await store.setReminderSettings(enabled: v);
                    },
                  ),
                ],
              ),
            ),
            if (enabled) ...[
              const SizedBox(height: 14),
              const Text(
                'Jam Pengingat Anti-Putus Streak',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: StriveColors.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [18, 19, 20, 21].map((h) {
                  final active = hour == h;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: h == 21 ? 0 : 8),
                      child: StriveBouncyTap(
                        onTap: () async {
                          setS(() => hour = h);
                          await store.setReminderSettings(hour: h, minute: 0);
                        },
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: active ? palette.brand500 : StriveColors.cardSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active ? palette.brand500 : StriveColors.line,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '$h:00',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : StriveColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            StriveButton(
              palette: palette,
              variant: StriveButtonVariant.outline,
              fullWidth: true,
              onPressed: () => store.sendTestReminder(),
              child: const Text('Kirim Notifikasi Uji Coba'),
            ),
          ],
        ),
      ),
    );
  }

  void _openBurnoutSheet(BurnoutInfo burnout, StrivePalette palette) {
    showStriveSheet<void>(
      context: context,
      title: 'Pantauan Burnout',
      subtitle: 'Ringkasan 7 hari terakhir',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Skor Beban: ${burnout.score}%',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              StriveStatusPill(label: burnout.level, tone: burnout.tone, palette: palette),
            ],
          ),
          const SizedBox(height: 10),
          StriveProgressBar(
            value: burnout.score.toDouble(),
            color: burnout.tone == 'green' ? 'brand' : (burnout.tone == 'amber' ? 'orange' : 'red'),
            height: 8,
            palette: palette,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StriveStatFrame(label: 'Sesi', value: '${burnout.sessions}', icon: 'zap', color: 'brand', palette: palette),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StriveStatFrame(label: 'Menit', value: '${burnout.minutes}', icon: 'clock', color: 'blue', palette: palette),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StriveStatFrame(label: 'Lelah', value: '${burnout.ngebul}x', icon: 'tired', color: 'orange', palette: palette),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            burnout.advice,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: StriveColors.inkMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  void _openBadgesSheet(List<BadgeStatus> badges, int unlockedCount, StrivePalette palette) {
    showStriveSheet<void>(
      context: context,
      title: 'Lencana Pencapaian',
      subtitle: '$unlockedCount dari ${badges.length} terbuka',
      builder: (ctx) {
        final rows = <Widget>[];
        for (var i = 0; i < badges.length; i += 2) {
          rows.add(
            Padding(
              padding: EdgeInsets.only(bottom: i + 2 < badges.length ? 10 : 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _BadgeTile(badge: badges[i], palette: palette)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: i + 1 < badges.length
                          ? _BadgeTile(badge: badges[i + 1], palette: palette)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }

  void _openCapsuleSheet(bool unlocked, int daysLeft, StrivePalette palette) {
    final profile = widget.store.profile;
    if (profile == null) return;
    final capsule = profile.timeCapsule;
    var preview = unlocked;
    var editing = false;
    final msgCtrl = TextEditingController(text: capsule.message);

    showStriveSheet<void>(
      context: context,
      title: 'Kapsul Waktu 2027',
      subtitle: unlocked ? 'Terbuka' : 'Terbuka dalam H-$daysLeft (${DateHelper.formatHuman(capsule.unlockDate)})',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          if (editing) {
            return Column(
              children: [
                StriveInputField(
                  palette: palette,
                  label: 'Pesan untuk 2027',
                  placeholder: 'Tulis pesan motivasimu...',
                  controller: msgCtrl,
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                StriveButton(
                  onPressed: () {
                    final next = msgCtrl.text.trim();
                    if (next.isEmpty) return;
                    widget.store.updateProfile(
                      profile.copyWith(
                        timeCapsule: TimeCapsule(
                          message: next,
                          writtenAt: DateHelper.todayStr(),
                          unlockDate: capsule.unlockDate,
                        ),
                      ),
                    );
                    Navigator.of(ctx).pop();
                  },
                  palette: palette,
                  size: StriveButtonSize.lg,
                  fullWidth: true,
                  child: const Text('Simpan Pesan'),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: StriveColors.well,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  preview
                      ? capsule.message
                      : 'Pesan disegel pada ${DateHelper.formatHuman(capsule.writtenAt)} dan terbuka pada ${DateHelper.formatHuman(capsule.unlockDate)}.',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: StriveColors.ink, height: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (!unlocked) ...[
                    Expanded(
                      child: StriveButton(
                        onPressed: () => setSheetState(() => preview = !preview),
                        palette: palette,
                        variant: StriveButtonVariant.outline,
                        fullWidth: true,
                        child: Text(preview ? 'Segel Lagi' : 'Intip Pesan'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: StriveButton(
                      onPressed: () => setSheetState(() => editing = true),
                      palette: palette,
                      fullWidth: true,
                      child: const Text('Ubah Pesan'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _openBackupSheet(StrivePalette palette) {
    final pasteCtrl = TextEditingController();
    var showPaste = false;

    showStriveSheet<void>(
      context: context,
      title: 'Backup & Restore JSON',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            children: [
              StriveButton(
                onPressed: _exportJson,
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Bagikan File JSON'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StriveButton(
                      onPressed: _copyJson,
                      palette: palette,
                      variant: StriveButtonVariant.outline,
                      fullWidth: true,
                      child: const Text('Salin JSON'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StriveButton(
                      onPressed: () async {
                        await _importFromFile();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      palette: palette,
                      variant: StriveButtonVariant.outline,
                      fullWidth: true,
                      child: const Text('Pilih File'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              StriveButton(
                onPressed: () => setSheetState(() => showPaste = !showPaste),
                palette: palette,
                variant: StriveButtonVariant.ghost,
                size: StriveButtonSize.sm,
                fullWidth: true,
                child: Text(showPaste ? 'Tutup Tempel JSON' : 'Tempel JSON Manual'),
              ),
              if (showPaste) ...[
                const SizedBox(height: 10),
                StriveInputField(
                  palette: palette,
                  placeholder: '{"app":"strive", ...}',
                  controller: pasteCtrl,
                  maxLines: 5,
                  onChanged: (_) => setSheetState(() {}),
                ),
                const SizedBox(height: 12),
                StriveButton(
                  onPressed: pasteCtrl.text.trim().isEmpty
                      ? null
                      : () {
                          if (widget.store.importBackupJson(pasteCtrl.text.trim())) {
                            Navigator.of(ctx).pop();
                          }
                        },
                  palette: palette,
                  size: StriveButtonSize.lg,
                  fullWidth: true,
                  child: const Text('Pulihkan Data'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openEditProfileSheet(StrivePalette palette) {
    final profile = widget.store.profile;
    if (profile == null) return;

    final nameCtrl = TextEditingController(text: profile.name);
    final schoolCtrl = TextEditingController(text: profile.school);
    var eGender = profile.gender;
    var eTracks = List<String>.from(profile.tracks);
    var eStats = profile.showAnalytics;
    var ePtn1 = profile.ptn1;
    var ePtn2 = profile.ptn2;
    var eTkaTarget = profile.tkaTarget.clamp(200, 800);
    var eKed = profile.kedinasan;
    final ptn1ScoreCtrl = TextEditingController(text: '${ePtn1?.targetScore ?? 700}');
    final skdCtrl = TextEditingController(text: '${eKed?.skdTarget ?? 430}');
    final samCtrl = TextEditingController(text: '${eKed?.samaptaMin ?? 65}');

    showStriveSheet<void>(
      context: context,
      title: 'Profil & Target',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void toggleTrack(String id) {
            setSheetState(() {
              if (eTracks.contains(id)) {
                if (eTracks.length > 1) eTracks.remove(id);
              } else {
                eTracks.add(id);
              }
            });
          }

          final hasPtn = eTracks.contains('utbk') || eTracks.contains('tka');
          final hasKed = eTracks.contains('kedinasan');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StriveInputField(palette: palette, label: 'Nama', controller: nameCtrl),
              const SizedBox(height: 12),
              StriveInputField(palette: palette, label: 'Sekolah / Kelas', controller: schoolCtrl),
              const SizedBox(height: 14),
              const Text(
                'Jenis Kelamin',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: StriveOptionCard(
                      selected: eGender == 'pria',
                      onTap: () => setSheetState(() => eGender = 'pria'),
                      title: 'Pria',
                      palette: palette,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StriveOptionCard(
                      selected: eGender == 'wanita',
                      onTap: () => setSheetState(() => eGender = 'wanita'),
                      title: 'Wanita',
                      palette: palette,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Jalur & Fitur',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
              const SizedBox(height: 8),
              StriveOptionCard(
                multi: true,
                selected: eTracks.contains('utbk'),
                onTap: () => toggleTrack('utbk'),
                icon: 'grad',
                tone: 'blue',
                title: 'UTBK-SNBT',
                palette: palette,
              ),
              const SizedBox(height: 8),
              StriveOptionCard(
                multi: true,
                selected: eTracks.contains('tka'),
                onTap: () => toggleTrack('tka'),
                icon: 'book',
                tone: 'purple',
                title: 'TKA',
                palette: palette,
              ),
              const SizedBox(height: 8),
              StriveOptionCard(
                multi: true,
                selected: eTracks.contains('kedinasan'),
                onTap: () => toggleTrack('kedinasan'),
                icon: 'shield',
                tone: 'brand',
                title: 'Sekolah Kedinasan',
                palette: palette,
              ),
              const SizedBox(height: 8),
              StriveOptionCard(
                multi: true,
                selected: eStats,
                onTap: () => setSheetState(() => eStats = !eStats),
                icon: 'trending',
                tone: 'brand',
                title: 'Tampilkan Grafik Analitik',
                palette: palette,
              ),
              if (hasPtn) ...[
                const SizedBox(height: 14),
                StriveCard(
                  color: StriveColors.cardSoft,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PTN Pilihan 1',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                                ),
                                Text(
                                  ePtn1 != null ? '${ePtn1!.majorName} (${ePtn1!.univShort})' : 'Belum dipilih',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                ),
                              ],
                            ),
                          ),
                          StriveButton(
                            onPressed: () async {
                              final picked = await showPtnPickerSheet(ctx, palette, ePtn1);
                              if (picked != null) {
                                setSheetState(() {
                                  ePtn1 = picked;
                                  ptn1ScoreCtrl.text = '${picked.targetScore}';
                                });
                              }
                            },
                            palette: palette,
                            variant: StriveButtonVariant.outline,
                            size: StriveButtonSize.sm,
                            child: const Text('Pilih'),
                          ),
                        ],
                      ),
                      if (ePtn1 != null) ...[
                        const SizedBox(height: 10),
                        StriveInputField(
                          palette: palette,
                          label: 'Target Skor UTBK (maks. 1000/subtes)',
                          controller: ptn1ScoreCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                      if (eTracks.contains('tka')) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Target Skor TKA (200-800)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                            StriveStatusPill(
                              label: '$eTkaTarget',
                              tone: 'brand',
                              palette: palette,
                            ),
                          ],
                        ),
                        Slider(
                          value: eTkaTarget.clamp(200, 800).toDouble(),
                          min: 200,
                          max: 800,
                          divisions: 60,
                          activeColor: palette.brand500,
                          onChanged: (v) => setSheetState(() => eTkaTarget = v.round()),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: StriveColors.line),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PTN Pilihan 2 (Opsional)',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                                ),
                                Text(
                                  ePtn2 != null ? '${ePtn2!.majorName} (${ePtn2!.univShort})' : 'Belum dipilih',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                ),
                              ],
                            ),
                          ),
                          StriveButton(
                            onPressed: () async {
                              final picked = await showPtnPickerSheet(ctx, palette, ePtn2);
                              if (picked != null) setSheetState(() => ePtn2 = picked);
                            },
                            palette: palette,
                            variant: StriveButtonVariant.outline,
                            size: StriveButtonSize.sm,
                            child: const Text('Pilih'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (hasKed) ...[
                const SizedBox(height: 12),
                StriveCard(
                  color: StriveColors.cardSoft,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Target Kedinasan',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                                ),
                                Text(
                                  eKed?.name ?? 'Belum dipilih',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                ),
                              ],
                            ),
                          ),
                          StriveButton(
                            onPressed: () async {
                              final picked = await showKedinasanPickerSheet(ctx, palette, eKed);
                              if (picked != null) {
                                setSheetState(() {
                                  eKed = picked;
                                  skdCtrl.text = '${picked.skdTarget}';
                                  samCtrl.text = '${picked.samaptaMin}';
                                });
                              }
                            },
                            palette: palette,
                            variant: StriveButtonVariant.outline,
                            size: StriveButtonSize.sm,
                            child: const Text('Pilih'),
                          ),
                        ],
                      ),
                      if (eKed != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: StriveInputField(
                                palette: palette,
                                label: 'Target SKD',
                                controller: skdCtrl,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StriveInputField(
                                palette: palette,
                                label: 'Min. Samapta',
                                controller: samCtrl,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              StriveButton(
                onPressed: () {
                  final cleanName = nameCtrl.text.trim();
                  if (cleanName.isEmpty) return;
                  final finalPtn1 = hasPtn && ePtn1 != null
                      ? ePtn1!.copyWith(
                          targetScore: (int.tryParse(ptn1ScoreCtrl.text) ?? ePtn1!.targetScore)
                              .clamp(400, 1000),
                        )
                      : null;
                  final finalPtn2 = hasPtn ? ePtn2 : null;
                  final finalKed = hasKed && eKed != null
                      ? eKed!.copyWith(
                          skdTarget: int.tryParse(skdCtrl.text) ?? eKed!.skdTarget,
                          samaptaMin: int.tryParse(samCtrl.text) ?? eKed!.samaptaMin,
                        )
                      : null;
                  widget.store.updateProfile(
                    profile.copyWith(
                      name: cleanName,
                      school: schoolCtrl.text.trim().isEmpty ? 'Pejuang 2027' : schoolCtrl.text.trim(),
                      gender: eGender,
                      tracks: eTracks,
                      showAnalytics: eStats,
                      tkaTarget: eTkaTarget.clamp(200, 800),
                      ptn1: finalPtn1,
                      clearPtn1: finalPtn1 == null,
                      ptn2: finalPtn2,
                      clearPtn2: finalPtn2 == null,
                      kedinasan: finalKed,
                      clearKedinasan: finalKed == null,
                    ),
                  );
                  Navigator.of(ctx).pop();
                },
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan Perubahan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openLogoutSheet(StrivePalette palette) {
    final account = widget.store.activeAccount;
    showStriveSheet<void>(
      context: context,
      title: 'Keluar Akun',
      subtitle: account != null && account.email.isNotEmpty ? account.email : 'Kembali ke halaman masuk',
      builder: (ctx) => Column(
        children: [
          StriveButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.store.logout(mode: 'account');
            },
            palette: palette,
            variant: StriveButtonVariant.primary,
            size: StriveButtonSize.lg,
            fullWidth: true,
            child: const Text('Keluar (Simpan Progres)'),
          ),
          const SizedBox(height: 10),
          StriveButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.store.logout(mode: 'account-recustomize');
            },
            palette: palette,
            variant: StriveButtonVariant.soft,
            size: StriveButtonSize.lg,
            fullWidth: true,
            child: const Text('Keluar & Atur Ulang Jalur'),
          ),
          const SizedBox(height: 10),
          StriveButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.store.logout(mode: 'reset');
            },
            palette: palette,
            variant: StriveButtonVariant.danger,
            size: StriveButtonSize.lg,
            fullWidth: true,
            child: const Text('Hapus Data Akun & Keluar'),
          ),
          const SizedBox(height: 10),
          StriveButton(
            onPressed: () => Navigator.of(ctx).pop(),
            palette: palette,
            variant: StriveButtonVariant.ghost,
            fullWidth: true,
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  final String text;
  const _GroupHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: StriveColors.inkMuted,
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final String icon;
  final String tone;
  final String title;
  final String? trailingText;
  final Widget? trailing;
  final bool destructive;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.palette,
    required this.onTap,
    this.trailingText,
    this.trailing,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              StriveSymbolBadge(icon: icon, tone: tone, size: 'sm', palette: palette),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: destructive ? StriveColors.redInk : StriveColors.ink,
                  ),
                ),
              ),
              if (trailing != null)
                trailing!
              else ...[
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                  ),
                  const SizedBox(width: 4),
                ],
                const Icon(Icons.chevron_right_rounded, size: 19, color: StriveColors.inkLight),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeStatus badge;
  final StrivePalette palette;

  const _BadgeTile({required this.badge, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: badge.unlocked ? 1.0 : 0.52,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: badge.unlocked ? Colors.white : StriveColors.cardSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StriveColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StriveSymbolBadge(
              icon: badge.icon,
              tone: badge.unlocked ? badge.tone : 'slate',
              size: 'sm',
              palette: palette,
            ),
            const SizedBox(height: 10),
            Text(
              badge.title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: StriveColors.ink, height: 1.2),
            ),
            const SizedBox(height: 3),
            Text(
              badge.desc,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: StriveColors.inkMuted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
