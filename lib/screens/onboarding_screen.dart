import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/strive_datasets.dart';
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

class _DailyGoalOption {
  final int minutes;
  final String title;
  final String subtitle;
  final String icon;
  final String tone;

  const _DailyGoalOption({
    required this.minutes,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
  });
}

const List<_DailyGoalOption> _dailyGoalOptions = [
  _DailyGoalOption(
    minutes: 30,
    title: 'Santai · 30 mnt/hari',
    subtitle: 'Ringan untuk menjaga kebiasaan harian',
    icon: 'clock',
    tone: 'blue',
  ),
  _DailyGoalOption(
    minutes: 60,
    title: 'Reguler · 60 mnt/hari',
    subtitle: 'Seimbang dan konsisten setiap hari',
    icon: 'zap',
    tone: 'brand',
  ),
  _DailyGoalOption(
    minutes: 90,
    title: 'Serius · 90 mnt/hari',
    subtitle: 'Ritme ideal untuk target ketat',
    icon: 'target',
    tone: 'green',
  ),
  _DailyGoalOption(
    minutes: 120,
    title: 'Intensif · 120 mnt/hari',
    subtitle: 'Persiapan penuh menuju 2027',
    icon: 'flame',
    tone: 'orange',
  ),
];

/// Dreamy Sky-Blue Companion 7-stage Strive 2027 Onboarding Flow.
class OnboardingScreen extends StatefulWidget {
  final StriveStore? store;

  const OnboardingScreen({super.key, this.store});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 7;

  final ScrollController _scrollCtrl = ScrollController();
  bool _seeded = false;
  int _step = 0;
  bool _goingForward = true;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _schoolCtrl = TextEditingController();
  String _gender = 'pria';

  List<String> _tracks = ['utbk', 'kedinasan'];
  bool _showAnalytics = true;
  String _tkaType = 'saintek';
  List<String> _tkaCustom = [];

  PtnTarget? _ptn1 = const PtnTarget(
    univId: 'itb',
    univName: 'Institut Teknologi Bandung (ITB)',
    majorId: 'itb-stei-k',
    majorName: 'STEI - Komputasi (Informatika & Sistem Informasi)',
    targetScore: 745,
  );
  PtnTarget? _ptn2;
  int _tkaTarget = 620;
  KedinasanTarget? _kedinasan = const KedinasanTarget(
    id: 'stis',
    name: 'Polstat STIS',
    skdTarget: 445,
    samaptaMin: 65,
  );
  Map<String, String> _examDates = Map<String, String>.from(
    StriveDatasets.defaultExamDates,
  );

  int _dailyGoal = 90;
  final TextEditingController _ptn1ScoreCtrl = TextEditingController(text: '745');
  final TextEditingController _kedSkdCtrl = TextEditingController(text: '445');
  final TextEditingController _kedSamCtrl = TextEditingController(text: '65');
  final TextEditingController _capsuleCtrl = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final store = widget.store ?? context.read<StriveStore>();
    final draft = store.draftProfile;
    _nameCtrl.text = draft?.name ?? store.activeAccount?.name ?? '';
    _schoolCtrl.text = draft?.school ?? '';
    _gender = draft?.gender ?? 'pria';
    _tracks = List<String>.from(draft?.tracks ?? ['utbk', 'kedinasan']);
    _showAnalytics = draft?.showAnalytics ?? true;
    _tkaType = draft?.tkaType ?? 'saintek';
    _tkaCustom = List<String>.from(draft?.tkaCustom ?? const []);
    if (draft?.ptn1 != null) _ptn1 = draft!.ptn1;
    _ptn2 = draft?.ptn2;
    _tkaTarget = (draft?.tkaTarget ?? math.min(800, _ptn1?.targetScore ?? 620)).clamp(200, 800);
    if (draft?.kedinasan != null) _kedinasan = draft!.kedinasan;
    if (draft?.examDates != null && draft!.examDates.isNotEmpty) {
      _examDates = Map<String, String>.from(draft.examDates);
    }
    const presets = [30, 60, 90, 120];
    _dailyGoal = presets.contains(store.game.dailyGoal)
        ? store.game.dailyGoal
        : 90;
    _ptn1ScoreCtrl.text = '${_ptn1?.targetScore ?? 680}';
    _kedSkdCtrl.text = '${_kedinasan?.skdTarget ?? 420}';
    _kedSamCtrl.text = '${_kedinasan?.samaptaMin ?? 65}';
    _capsuleCtrl.text = draft?.timeCapsule.message ?? '';
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _schoolCtrl.dispose();
    _ptn1ScoreCtrl.dispose();
    _kedSkdCtrl.dispose();
    _kedSamCtrl.dispose();
    _capsuleCtrl.dispose();
    super.dispose();
  }

  bool get _needsPtn => _tracks.contains('utbk') || _tracks.contains('tka');
  bool get _needsTka => _tracks.contains('tka');
  bool get _needsKed => _tracks.contains('kedinasan');
  bool get _isIntroStage => _step <= 2;

  void _goToStep(int target, StriveStore store) {
    if (target == _step || target < 0 || target >= _totalSteps) return;
    if (store.game.soundEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _goingForward = target > _step;
      _step = target;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleTrack(String id) {
    setState(() {
      if (_tracks.contains(id)) {
        if (_tracks.length > 1) {
          _tracks = _tracks.where((x) => x != id).toList();
        }
      } else {
        _tracks = [..._tracks, id];
      }
    });
  }

  bool get _canNext {
    if (_step == 3) return _nameCtrl.text.trim().length >= 2;
    if (_step == 4) return _tracks.isNotEmpty;
    if (_step == 5) {
      if (_needsPtn && _ptn1 == null) return false;
      if (_needsKed && _kedinasan == null) return false;
      return true;
    }
    return true;
  }

  String _ctaLabel() {
    if (_step == 0 || _step == 1) return 'Lanjut';
    if (_step == 2) return 'Mulai Personalisasi';
    if (_step < _totalSteps - 1) return 'Lanjut';
    return 'Mulai Sekarang';
  }

  Future<void> _pickPtn(int slot, StrivePalette palette) async {
    final picked = await showPtnPickerSheet(
      context,
      palette,
      slot == 2 ? _ptn2 : _ptn1,
      title: slot == 2 ? 'Pilih PTN Pilihan 2' : 'Pilih PTN Pilihan 1',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (slot == 2) {
        _ptn2 = picked;
      } else {
        _ptn1 = picked;
        _ptn1ScoreCtrl.text = '${picked.targetScore}';
      }
    });
  }

  Future<void> _pickKedinasan(StrivePalette palette) async {
    final picked = await showKedinasanPickerSheet(
      context,
      palette,
      _kedinasan,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _kedinasan = picked;
      _kedSkdCtrl.text = '${picked.skdTarget}';
      _kedSamCtrl.text = '${picked.samaptaMin}';
    });
  }

  Future<void> _pickExamDate(String key) async {
    final currentIso = _examDates[key] ??
        StriveDatasets.defaultExamDates[key] ??
        '2027-04-21';
    final initial = DateHelper.parse(currentIso);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2028, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _examDates = {
        ..._examDates,
        key: DateHelper.formatIso(picked),
      };
    });
  }

  void _finish(StriveStore store) {
    final draft = store.draftProfile;
    final cleanName = _nameCtrl.text.trim();
    final cleanSchool = _schoolCtrl.text.trim().isEmpty
        ? 'Pejuang 2027'
        : _schoolCtrl.text.trim();
    final unlockDate = _needsPtn
        ? (_examDates['utbk'] ?? StriveDatasets.defaultExamDates['utbk']!)
        : (_examDates['kedinasan'] ??
            StriveDatasets.defaultExamDates['kedinasan']!);

    final finalPtn1 = _needsPtn && _ptn1 != null
        ? _ptn1!.copyWith(
            targetScore: (int.tryParse(_ptn1ScoreCtrl.text.trim()) ??
                    _ptn1!.targetScore)
                .clamp(400, 1000),
          )
        : null;
    final finalKed = _needsKed && _kedinasan != null
        ? _kedinasan!.copyWith(
            skdTarget: (int.tryParse(_kedSkdCtrl.text.trim()) ??
                    _kedinasan!.skdTarget)
                .clamp(311, 550),
            samaptaMin: (int.tryParse(_kedSamCtrl.text.trim()) ??
                    _kedinasan!.samaptaMin)
                .clamp(50, 100),
          )
        : null;

    final capsuleText = _capsuleCtrl.text.trim().isNotEmpty
        ? _capsuleCtrl.text.trim()
        : '$cleanName, ingat semua usaha yang kamu bangun dari hari pertama di Striv. Terus melangkah sampai lolos di 2027.';

    final newProfile = UserProfile(
      name: cleanName,
      school: cleanSchool,
      gender: _gender,
      tracks: _tracks,
      showAnalytics: _showAnalytics,
      tkaType: _tkaType,
      tkaCustom: _tkaCustom,
      ptn1: finalPtn1,
      ptn2: _needsPtn ? _ptn2 : null,
      tkaTarget: _needsTka
          ? _tkaTarget.clamp(200, 800)
          : (finalPtn1?.targetScore ?? 620).clamp(200, 800),
      kedinasan: finalKed,
      examDates: _examDates,
      timeCapsule: TimeCapsule(
        message: capsuleText,
        writtenAt: draft?.timeCapsule.writtenAt ?? DateHelper.todayStr(),
        unlockDate: unlockDate,
      ),
      createdAt: draft?.createdAt ?? DateHelper.todayStr(),
    );

    store.game = store.game.copyWith(dailyGoal: _dailyGoal);
    store.completeOnboarding(newProfile);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store ?? context.watch<StriveStore>();
    final palette = store.palette;
    final progress = (_step + 1) / _totalSteps;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: StriveAmbientBackdrop(
          palette: palette,
          child: Stack(
            children: [
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: palette.brand300.withValues(alpha: 0.45),
                  secondaryColor: palette.brand200.withValues(alpha: 0.50),
                ),
              ),
              Column(
                children: [
                  // Top bar: circular white < back button (hidden on step 0) + 4.5px blue progress bar
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Row(
                        children: [
                          AnimatedSize(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            child: _step > 0
                                ? Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: StriveBouncyTap(
                                      scaleDown: 0.90,
                                      onTap: () => _goToStep(_step - 1, store),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: StriveColors.line,
                                            width: 1,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF1E3A8A)
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.chevron_left_rounded,
                                          size: 22,
                                          color: StriveColors.ink,
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          Expanded(
                            child: Container(
                              height: 4.5,
                              decoration: BoxDecoration(
                                color: palette.brand100,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: AnimatedFractionallySizedBox(
                                  duration: const Duration(milliseconds: 360),
                                  curve: Curves.easeOutCubic,
                                  widthFactor: progress.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          palette.brand600,
                                          palette.brand400,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Scrollable / centered stage body with silky slide + fade transition
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          controller: _scrollCtrl,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            22,
                            _isIntroStage ? 8 : 12,
                            22,
                            24,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, constraints.maxHeight - 36),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 340),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                final beginOffset = _goingForward
                                    ? const Offset(0.07, 0)
                                    : const Offset(-0.07, 0);
                                final slide = Tween<Offset>(
                                  begin: beginOffset,
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                );
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: slide,
                                    child: child,
                                  ),
                                );
                              },
                              child: KeyedSubtree(
                                key: ValueKey('onboarding-step-$_step'),
                                child: _buildStageContent(palette, store),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Pinned bottom CTA area
                  _buildBottomFooter(palette, store),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStageContent(StrivePalette palette, StriveStore store) {
    switch (_step) {
      case 0:
        return _buildIntroStage0Companion(palette);
      case 1:
        return _buildIntroStage1Progress(palette);
      case 2:
        return _buildIntroStage2Celebrate(palette);
      case 3:
        return _buildStage3Identity(palette, store);
      case 4:
        return _buildStage4Tracks(palette);
      case 5:
        return _buildStage5Targets(palette);
      case 6:
      default:
        return _buildStage6DailyGoal(palette);
    }
  }

  Widget _buildBottomFooter(StrivePalette palette, StriveStore store) {
    final isIntro = _isIntroStage;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: EdgeInsets.fromLTRB(22, 12, 22, isIntro ? 10 : 16),
      decoration: BoxDecoration(
        color: isIntro
            ? Colors.white.withValues(alpha: 0.0)
            : Colors.white.withValues(alpha: 0.92),
        border: Border(
          top: BorderSide(
            color: isIntro ? Colors.transparent : StriveColors.line,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StriveButton(
              palette: palette,
              variant: StriveButtonVariant.primary,
              size: StriveButtonSize.lg,
              fullWidth: true,
              onPressed: _step < _totalSteps - 1
                  ? (_canNext ? () => _goToStep(_step + 1, store) : null)
                  : () => _finish(store),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_ctaLabel()),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: isIntro
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: StriveBouncyTap(
                        onTap: () => _goToStep(3, store),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          child: Text(
                            'Lewati',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: palette.brand600,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== STAGE 0: KENALAN DENGAN TEMAN FOKUSMU ====================
  Widget _buildIntroStage0Companion(StrivePalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 10),
        SizedBox(
          height: 332,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Soft sky radial halo
              Positioned(
                top: 46,
                child: Container(
                  width: 248,
                  height: 248,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        palette.glowStart.withValues(alpha: 0.62),
                        palette.brand50.withValues(alpha: 0.25),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: palette.brand400.withValues(alpha: 0.65),
                  secondaryColor: palette.brand200,
                  dense: true,
                ),
              ),

              // 4 gently floating tilted white mini-tiles arcing at top
              Positioned(
                top: 4,
                left: 8,
                right: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, 24),
                      child: StriveEntrance(
                        delay: const Duration(milliseconds: 60),
                        offset: const Offset(-10, 12),
                        child: StriveFloat(
                          distance: 6,
                          phase: 0.0,
                          child: Transform.rotate(
                            angle: -0.16,
                            child: const _FloatingMiniTile(
                              child: StriveIllustration(
                                type: StriveArtType.books,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    StriveEntrance(
                      delay: const Duration(milliseconds: 120),
                      offset: const Offset(0, 14),
                      child: StriveFloat(
                        distance: 7,
                        phase: 1.4,
                        child: Transform.rotate(
                          angle: -0.06,
                          child: const _FloatingMiniTile(
                            child: StriveStreakLogo(
                              state: 'active',
                              size: 30,
                              animated: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                    StriveEntrance(
                      delay: const Duration(milliseconds: 180),
                      offset: const Offset(0, 14),
                      child: StriveFloat(
                        distance: 7,
                        phase: 2.7,
                        child: Transform.rotate(
                          angle: 0.07,
                          child: const _FloatingMiniTile(
                            child: StriveIllustration(
                              type: StriveArtType.trophy,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, 24),
                      child: StriveEntrance(
                        delay: const Duration(milliseconds: 240),
                        offset: const Offset(10, 12),
                        child: StriveFloat(
                          distance: 6,
                          phase: 4.1,
                          child: Transform.rotate(
                            angle: 0.16,
                            child: const _FloatingMiniTile(
                              child: StriveIllustration(
                                type: StriveArtType.stopwatch,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Floating glossy white focus summary card with animated 28% ring
              Positioned(
                top: 102,
                left: 18,
                right: 18,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 140),
                  child: StriveFloat(
                    distance: 4.5,
                    phase: 0.9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: palette.brand100,
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.brand600.withValues(alpha: 0.11),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: palette.brand50,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              size: 20,
                              color: palette.brand600,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Fokus hari ini · 25 / 90 mnt',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: StriveColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'UTBK-SNBT · Penalaran Umum',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.brand600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          _AnimatedMiniRing(
                            targetProgress: 0.28,
                            palette: palette,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Lively animated Blue Dragon Mascot below the card
              Positioned(
                bottom: 4,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 80),
                  offset: const Offset(0, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: palette.brand500.withValues(alpha: 0.18),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const StriveMascot(
                          mood: 'happy',
                          size: 122,
                          animated: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const StriveEntrance(
          delay: Duration(milliseconds: 160),
          child: Text(
            'Kenalan dengan teman fokusmu',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: StriveColors.ink,
              letterSpacing: -0.4,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const StriveEntrance(
          delay: Duration(milliseconds: 220),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'Striv menemanimu membangun ritme belajar PTN dan Kedinasan 2027 dengan tenang, terarah, dan konsisten.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: StriveColors.inkMuted,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 1: LACAK WAKTU & PROGRESMU ====================
  Widget _buildIntroStage1Progress(StrivePalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // Peeking mascot behind the top edge of the card stack
              Positioned(
                top: 0,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 40),
                  offset: const Offset(0, 14),
                  child: const StriveMascot(
                    mood: 'cheer',
                    size: 106,
                    animated: true,
                  ),
                ),
              ),
              // 3 staggered floating progress cards overlapping the mascot lower edge
              Padding(
                padding: const EdgeInsets.only(top: 78),
                child: Column(
                  children: [
                    StriveEntrance(
                      delay: const Duration(milliseconds: 80),
                      child: StriveFloat(
                        distance: 3.5,
                        phase: 0.0,
                        child: _IntroProgressCard(
                          title: 'UTBK-SNBT · 8 sesi',
                          subtitle: '72% target minggu ini',
                          progress: 72,
                          color: 'blue',
                          icon: 'grad',
                          palette: palette,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: StriveEntrance(
                        delay: const Duration(milliseconds: 150),
                        child: StriveFloat(
                          distance: 3.5,
                          phase: 1.7,
                          child: _IntroProgressCard(
                            title: 'SKD CAT · 14 sesi',
                            subtitle: '86% passing grade aman',
                            progress: 86,
                            color: 'green',
                            icon: 'shield',
                            palette: palette,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: StriveEntrance(
                        delay: const Duration(milliseconds: 220),
                        child: StriveFloat(
                          distance: 3.5,
                          phase: 3.2,
                          child: _IntroProgressCard(
                            title: 'Samapta · 5 sesi',
                            subtitle: '58% latihan fisik rutin',
                            progress: 58,
                            color: 'orange',
                            icon: 'dumbbell',
                            palette: palette,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const StriveEntrance(
          delay: Duration(milliseconds: 180),
          child: Text(
            'Lacak waktu & progresmu',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: StriveColors.ink,
              letterSpacing: -0.4,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const StriveEntrance(
          delay: Duration(milliseconds: 240),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'Pantau sesi fokus, skor TryOut, hingga catatan fisik Samapta dalam satu ruang belajar yang bersih dan rapi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: StriveColors.inkMuted,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 2: RAYAKAN TIAP LANGKAH KECIL ====================
  Widget _buildIntroStage2Celebrate(StrivePalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        SizedBox(
          height: 306,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Dreamy glowing backdrop halo
              Container(
                width: 236,
                height: 236,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      palette.glowStart.withValues(alpha: 0.70),
                      palette.brand50.withValues(alpha: 0.28),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: palette.brand400.withValues(alpha: 0.72),
                  secondaryColor: StriveColors.gold.withValues(alpha: 0.78),
                  dense: true,
                ),
              ),

              // Floating Trophy (top-left)
              Positioned(
                top: 26,
                left: 12,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 80),
                  child: StriveFloat(
                    distance: 6,
                    phase: 0.6,
                    child: Transform.rotate(
                      angle: -0.10,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: palette.brand100,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: palette.brand500.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const StriveIllustration(
                          type: StriveArtType.trophy,
                          size: 50,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Floating Shield (top-right)
              Positioned(
                top: 34,
                right: 14,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 140),
                  child: StriveFloat(
                    distance: 7,
                    phase: 2.1,
                    child: Transform.rotate(
                      angle: 0.10,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: palette.brand100,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: palette.brand500.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const StriveIllustration(
                          type: StriveArtType.shield,
                          size: 42,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 3 lively animated Streak Flames orbiting softly
              Positioned(
                bottom: 58,
                left: 18,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 180),
                  child: StriveFloat(
                    distance: 5,
                    phase: 1.2,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: StriveColors.orange.withValues(alpha: 0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const StriveStreakLogo(
                        state: 'active',
                        size: 32,
                        animated: true,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 62,
                right: 18,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 220),
                  child: StriveFloat(
                    distance: 5.5,
                    phase: 3.1,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: StriveColors.orange.withValues(alpha: 0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const StriveStreakLogo(
                        state: 'active',
                        size: 32,
                        animated: true,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 110),
                  child: StriveFloat(
                    distance: 4.5,
                    phase: 4.4,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: StriveColors.orange.withValues(alpha: 0.16),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const StriveStreakLogo(
                        state: 'active',
                        size: 32,
                        animated: true,
                      ),
                    ),
                  ),
                ),
              ),

              // Center joyful star mascot inside StriveFloat(distance: 8)
              StriveEntrance(
                delay: const Duration(milliseconds: 40),
                child: StriveFloat(
                  distance: 8,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.80),
                      boxShadow: [
                        BoxShadow(
                          color: palette.brand500.withValues(alpha: 0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const StriveMascot(
                      mood: 'star',
                      size: 120,
                      animated: true,
                    ),
                  ),
                ),
              ),

              // Bottom reward highlight pill
              Positioned(
                bottom: 8,
                child: StriveEntrance(
                  delay: const Duration(milliseconds: 240),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.brand100, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: palette.brand600.withValues(alpha: 0.09),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: palette.brand500,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Streak terjaga · +120 EXP hari ini',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: StriveColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const StriveEntrance(
          delay: Duration(milliseconds: 160),
          child: Text(
            'Rayakan tiap langkah kecil',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: StriveColors.ink,
              letterSpacing: -0.4,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const StriveEntrance(
          delay: Duration(milliseconds: 220),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'Kumpulkan EXP, jaga nyala streak harian, dan buka hadiah progres di sepanjang jalanmu menuju 2027.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: StriveColors.inkMuted,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 3: IDENTITAS & GENDER ====================
  Widget _buildStage3Identity(StrivePalette palette, StriveStore store) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StriveEntrance(
          delay: Duration.zero,
          child: _buildStepHeader(
            'Halo, Pejuang 2027',
            'Kenalan singkat agar target belajar dan tabel Samapta sesuai.',
          ),
        ),
        const SizedBox(height: 6),
        StriveEntrance(
          delay: const Duration(milliseconds: 70),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Peeking mascot playfully above the top-right edge of the card
              const Positioned(
                top: 0,
                right: 18,
                child: StriveMascot(
                  mood: 'cheer',
                  size: 58,
                  animated: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 38),
                child: StriveCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StriveInputField(
                        palette: palette,
                        label: 'Nama panggilan',
                        placeholder: 'Contoh: Raka',
                        controller: _nameCtrl,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      StriveInputField(
                        palette: palette,
                        label: 'Asal sekolah',
                        placeholder: 'Contoh: SMAN 3 Bandung / Gap Year',
                        controller: _schoolCtrl,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const StriveEntrance(
          delay: Duration(milliseconds: 130),
          child: Text(
            'Jenis kelamin',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: StriveColors.inkMuted,
            ),
          ),
        ),
        const SizedBox(height: 8),
        StriveEntrance(
          delay: const Duration(milliseconds: 170),
          child: StriveOptionCard(
            palette: palette,
            selected: _gender == 'pria',
            onTap: () => setState(() => _gender = 'pria'),
            icon: 'dumbbell',
            tone: 'blue',
            title: 'Pria',
            subtitle: 'Standar Pull-up dan Lari 12 menit',
          ),
        ),
        const SizedBox(height: 10),
        StriveEntrance(
          delay: const Duration(milliseconds: 220),
          child: StriveOptionCard(
            palette: palette,
            selected: _gender == 'wanita',
            onTap: () => setState(() => _gender = 'wanita'),
            icon: 'heart-pulse',
            tone: 'purple',
            title: 'Wanita',
            subtitle: 'Standar Chinning dan Lari 12 menit',
          ),
        ),
        const SizedBox(height: 18),
        StriveEntrance(
          delay: const Duration(milliseconds: 270),
          child: Center(
            child: StriveBouncyTap(
              onTap: store.loadDemo,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  'Coba Akun Demo',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.brand600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 4: JALUR BELAJAR ====================
  Widget _buildStage4Tracks(StrivePalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StriveEntrance(
          delay: Duration.zero,
          child: _buildStepHeader(
            'Pilih jalur belajarmu',
            'Bisa pilih lebih dari satu dan ubah kapan saja di profil.',
          ),
        ),
        const SizedBox(height: 22),
        StriveEntrance(
          delay: const Duration(milliseconds: 60),
          child: StriveOptionCard(
            palette: palette,
            multi: true,
            selected: _tracks.contains('utbk'),
            onTap: () => _toggleTrack('utbk'),
            leading: const StriveIllustration(
              type: StriveArtType.books,
              size: 40,
            ),
            title: 'UTBK-SNBT',
            subtitle: '7 subtes TPS dan Literasi',
          ),
        ),
        const SizedBox(height: 10),
        StriveEntrance(
          delay: const Duration(milliseconds: 120),
          child: StriveOptionCard(
            palette: palette,
            multi: true,
            selected: _tracks.contains('tka'),
            onTap: () => _toggleTrack('tka'),
            leading: const StriveIllustration(
              type: StriveArtType.brain,
              size: 40,
            ),
            title: 'TKA',
            subtitle: 'Mapel jurusan Saintek, Soshum, atau Campuran',
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: _needsTka
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: StriveCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kelompok TKA',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: StriveColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            ('saintek', 'Saintek'),
                            ('soshum', 'Soshum'),
                            ('campuran', 'Campuran'),
                          ].map((opt) {
                            final active = _tkaType == opt.$1;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: opt.$1 == 'campuran' ? 0 : 8,
                                ),
                                child: StriveBouncyTap(
                                  onTap: () => setState(() => _tkaType = opt.$1),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? palette.brand500
                                          : StriveColors.well,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: active
                                          ? [
                                              BoxShadow(
                                                color: palette.brand500
                                                    .withValues(alpha: 0.24),
                                                blurRadius: 10,
                                                offset: const Offset(0, 3),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(
                                        opt.$2,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: active
                                              ? Colors.white
                                              : StriveColors.inkMuted,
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
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 10),
        StriveEntrance(
          delay: const Duration(milliseconds: 180),
          child: StriveOptionCard(
            palette: palette,
            multi: true,
            selected: _tracks.contains('kedinasan'),
            onTap: () => _toggleTrack('kedinasan'),
            leading: const StriveIllustration(
              type: StriveArtType.shield,
              size: 40,
            ),
            title: 'Sekolah Kedinasan',
            subtitle: 'SKD CAT, Psikotes, dan Samapta',
          ),
        ),
        const SizedBox(height: 18),
        StriveEntrance(
          delay: const Duration(milliseconds: 240),
          child: StriveCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const StriveIllustration(
                  type: StriveArtType.chart,
                  size: 38,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tampilkan Grafik Analitik',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: StriveColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tren skor, kuadran belajar, dan radar subtes',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _showAnalytics,
                  activeTrackColor: palette.brand500,
                  onChanged: (v) => setState(() => _showAnalytics = v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 5: TARGET KAMPUS & TANGGAL UJIAN ====================
  Widget _buildStage5Targets(StrivePalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StriveEntrance(
          delay: Duration.zero,
          child: _buildStepHeader(
            'Target kampusmu',
            'Pilih PTN atau sekolah kedinasan yang ingin kamu capai.',
          ),
        ),
        const SizedBox(height: 22),
        if (_needsPtn) ...[
          StriveEntrance(
            delay: const Duration(milliseconds: 60),
            child: _PickerRowCard(
              label: 'PTN Pilihan 1',
              title: _ptn1?.univName ?? 'Pilih PTN Pilihan 1',
              subtitle: _ptn1 != null
                  ? '${_ptn1!.majorName} · Target ${_ptn1ScoreCtrl.text.trim()}'
                  : 'Ketuk untuk memilih kampus dan prodi',
              icon: 'grad',
              tone: 'brand',
              palette: palette,
              onTap: () => _pickPtn(1, palette),
            ),
          ),
          const SizedBox(height: 10),
          StriveEntrance(
            delay: const Duration(milliseconds: 110),
            child: _PickerRowCard(
              label: 'PTN Pilihan 2 (Opsional)',
              title: _ptn2 != null
                  ? '${_ptn2!.univShort} · ${_ptn2!.majorName}'
                  : 'Tambah PTN Pilihan 2',
              subtitle: _ptn2 != null
                  ? 'Target ${_ptn2!.targetScore}'
                  : 'Pilihan cadangan untuk perbandingan',
              icon: 'compass',
              tone: 'slate',
              palette: palette,
              onTap: () => _pickPtn(2, palette),
              trailing: _ptn2 != null
                  ? IconButton(
                      onPressed: () => setState(() => _ptn2 = null),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: StriveColors.inkMuted,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          StriveEntrance(
            delay: const Duration(milliseconds: 150),
            child: StriveCard(
              padding: const EdgeInsets.all(16),
              child: StriveInputField(
                palette: palette,
                label: 'Target skor aman PTN 1 (400-1000)',
                placeholder: '700',
                controller: _ptn1ScoreCtrl,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  final parsed = int.tryParse(v.trim());
                  if (parsed != null && _ptn1 != null) {
                    setState(() {
                      _ptn1 = _ptn1!.copyWith(targetScore: parsed);
                    });
                  }
                },
              ),
            ),
          ),
          if (_needsTka) ...[
            const SizedBox(height: 12),
            StriveEntrance(
              delay: const Duration(milliseconds: 180),
              child: StriveCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Target skor TKA (200-800)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: StriveColors.ink,
                          ),
                        ),
                        StriveStatusPill(
                          label: '$_tkaTarget',
                          tone: 'brand',
                          palette: palette,
                        ),
                      ],
                    ),
                    Slider(
                      value: _tkaTarget.clamp(200, 800).toDouble(),
                      min: 200,
                      max: 800,
                      divisions: 60,
                      activeColor: palette.brand500,
                      onChanged: (v) => setState(() => _tkaTarget = v.round()),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
        if (_needsKed) ...[
          StriveEntrance(
            delay: const Duration(milliseconds: 190),
            child: _PickerRowCard(
              label: 'Sekolah Kedinasan',
              title: _kedinasan?.name ?? 'Pilih Sekolah Kedinasan',
              subtitle: _kedinasan != null
                  ? 'SKD ${_kedSkdCtrl.text.trim()} · Samapta min. ${_kedSamCtrl.text.trim()}'
                  : 'Ketuk untuk memilih instansi tujuan',
              icon: 'shield',
              tone: 'amber',
              palette: palette,
              onTap: () => _pickKedinasan(palette),
            ),
          ),
          const SizedBox(height: 12),
          StriveEntrance(
            delay: const Duration(milliseconds: 230),
            child: StriveCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: StriveInputField(
                      palette: palette,
                      label: 'Target SKD (maks. 550)',
                      placeholder: '430',
                      controller: _kedSkdCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (v) {
                        final p = int.tryParse(v.trim());
                        if (p != null && _kedinasan != null) {
                          setState(() {
                            _kedinasan = _kedinasan!.copyWith(skdTarget: p);
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StriveInputField(
                      palette: palette,
                      label: 'Min. Samapta',
                      placeholder: '65',
                      controller: _kedSamCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (v) {
                        final p = int.tryParse(v.trim());
                        if (p != null && _kedinasan != null) {
                          setState(() {
                            _kedinasan = _kedinasan!.copyWith(samaptaMin: p);
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        const StriveEntrance(
          delay: Duration(milliseconds: 250),
          child: Text(
            'Estimasi tanggal ujian',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: StriveColors.inkMuted,
            ),
          ),
        ),
        const SizedBox(height: 8),
        StriveEntrance(
          delay: const Duration(milliseconds: 280),
          child: StriveCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                if (_needsPtn)
                  _ExamDateRow(
                    label: 'UTBK-SNBT 2027',
                    isoDate: _examDates['utbk'] ?? '2027-04-21',
                    palette: palette,
                    onTap: () => _pickExamDate('utbk'),
                  ),
                if (_needsPtn && _needsKed)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: StriveColors.line),
                  ),
                if (_needsKed)
                  _ExamDateRow(
                    label: 'Seleksi Kedinasan 2027',
                    isoDate: _examDates['kedinasan'] ?? '2027-07-12',
                    palette: palette,
                    onTap: () => _pickExamDate('kedinasan'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 6: TARGET HARIAN & KAPSUL WAKTU 2027 ====================
  Widget _buildStage6DailyGoal(StrivePalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StriveEntrance(
          delay: Duration.zero,
          child: _buildStepHeader(
            'Target harianmu',
            'Pilih durasi fokus yang paling nyaman dijaga tiap hari.',
            trailingArt: const StriveMascot(
              mood: 'star',
              size: 58,
              animated: true,
            ),
          ),
        ),
        const SizedBox(height: 20),
        ..._dailyGoalOptions.asMap().entries.map((entry) {
          final idx = entry.key;
          final opt = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StriveEntrance(
              delay: Duration(milliseconds: 60 + idx * 55),
              child: StriveOptionCard(
                palette: palette,
                selected: _dailyGoal == opt.minutes,
                onTap: () => setState(() => _dailyGoal = opt.minutes),
                icon: opt.icon,
                tone: opt.tone,
                title: opt.title,
                subtitle: opt.subtitle,
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        StriveEntrance(
          delay: const Duration(milliseconds: 280),
          child: StriveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    StriveIllustration(
                      type: StriveArtType.capsule,
                      size: 30,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kapsul Waktu 2027 (Opsional)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: StriveColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                StriveInputField(
                  palette: palette,
                  placeholder: 'Tulis pengingat singkat untuk Hari-H 2027...',
                  controller: _capsuleCtrl,
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepHeader(String title, String subtitle, {Widget? trailingArt}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: StriveColors.ink,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: StriveColors.inkMuted,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        if (trailingArt != null) ...[
          const SizedBox(width: 12),
          trailingArt,
        ],
      ],
    );
  }
}

class _FloatingMiniTile extends StatelessWidget {
  final Widget child;

  const _FloatingMiniTile({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: StriveColors.line, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}

class _AnimatedMiniRing extends StatelessWidget {
  final double targetProgress;
  final StrivePalette palette;

  const _AnimatedMiniRing({
    required this.targetProgress,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: targetProgress),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        final pct = (val * 100).round();
        return SizedBox(
          width: 46,
          height: 46,
          child: CustomPaint(
            painter: _MiniProgressRingPainter(
              progress: val,
              trackColor: palette.brand100,
              activeColor: palette.brand500,
            ),
            child: Center(
              child: Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.brand700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniProgressRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  const _MiniProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 3.5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = trackColor,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..color = activeColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniProgressRingPainter old) =>
      old.progress != progress || old.activeColor != activeColor;
}

class _IntroProgressCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final String color;
  final String icon;
  final StrivePalette palette;

  const _IntroProgressCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.color,
    required this.icon,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: StriveColors.line, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.065),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          StriveSymbolBadge(
            icon: icon,
            tone: color,
            size: 'sm',
            palette: palette,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: StriveColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: StriveColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                StriveProgressBar(
                  value: progress,
                  color: color,
                  height: 6,
                  palette: palette,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: StriveColors.inkLight,
          ),
        ],
      ),
    );
  }
}

class _PickerRowCard extends StatelessWidget {
  final String label;
  final String title;
  final String subtitle;
  final String icon;
  final String tone;
  final StrivePalette palette;
  final VoidCallback onTap;
  final Widget? trailing;

  const _PickerRowCard({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.palette,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      scaleDown: 0.98,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: StriveColors.line, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E3A8A).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            StriveSymbolBadge(
              icon: icon,
              tone: tone,
              size: 'sm',
              palette: palette,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: StriveColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: StriveColors.inkLight,
                ),
          ],
        ),
      ),
    );
  }
}

class _ExamDateRow extends StatelessWidget {
  final String label;
  final String isoDate;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _ExamDateRow({
    required this.label,
    required this.isoDate,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      scaleDown: 0.98,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.brand50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.calendar_today_rounded,
              size: 16,
              color: palette.brand600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: StriveColors.inkMuted,
                  ),
                ),
                Text(
                  DateHelper.formatHuman(isoDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: StriveColors.ink,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Ubah',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: palette.brand600,
            ),
          ),
        ],
      ),
    );
  }
}
