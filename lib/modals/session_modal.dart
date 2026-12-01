import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../data/strive_datasets.dart';
import '../services/notification_service.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';
import '../widgets/strive_streak_logo.dart';

/// Opens the 4-stage Strive Focus & Samapta Session Modal:
/// setup -> timer -> mood -> celebrate.
Future<void> showSessionModal(
  BuildContext context,
  StriveStore store, {
  String? initialTrack,
  String? initialSubtest,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SessionModalSheet(
      store: store,
      initialTrack: initialTrack,
      initialSubtest: initialSubtest,
    ),
  );
}

class _PresetItem {
  final String label;
  final int seconds;
  const _PresetItem(this.label, this.seconds);
}

class _MoodItem {
  final String id;
  final String icon;
  final String tone;
  final String title;
  final String subtitle;
  const _MoodItem({
    required this.id,
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
  });
}

const List<_PresetItem> _academicPresets = [
  _PresetItem('5m', 5 * 60),
  _PresetItem('10m', 10 * 60),
  _PresetItem('15m', 15 * 60),
  _PresetItem('25m', 25 * 60),
  _PresetItem('30m', 30 * 60),
  _PresetItem('45m', 45 * 60),
  _PresetItem('60m', 60 * 60),
];

const List<_PresetItem> _samaptaPresets = [
  _PresetItem('60d', 60),
  _PresetItem('5m', 5 * 60),
  _PresetItem('12m', 12 * 60),
  _PresetItem('20m', 20 * 60),
  _PresetItem('30m', 30 * 60),
];

const List<int> _manualPresets = [15, 25, 30, 45, 60, 90];

const List<_MoodItem> _moodOptions = [
  _MoodItem(
    id: 'semangat',
    icon: 'smile',
    tone: 'brand',
    title: 'Semangat',
    subtitle: 'Fokus terjaga (+10 EXP bonus)',
  ),
  _MoodItem(
    id: 'biasa',
    icon: 'meh',
    tone: 'blue',
    title: 'Biasa Saja',
    subtitle: 'Sesi berjalan stabil sesuai rencana',
  ),
  _MoodItem(
    id: 'ngebul',
    icon: 'tired',
    tone: 'red',
    title: 'Lelah',
    subtitle: 'Catat kelelahan untuk pantauan ritme',
  ),
];

class _SessionModalSheet extends StatefulWidget {
  final StriveStore store;
  final String? initialTrack;
  final String? initialSubtest;

  const _SessionModalSheet({
    required this.store,
    this.initialTrack,
    this.initialSubtest,
  });

  @override
  State<_SessionModalSheet> createState() => _SessionModalSheetState();
}

class _SessionModalSheetState extends State<_SessionModalSheet>
    with WidgetsBindingObserver {
  late final List<String> _tracks;
  late String _track;
  late String _subtest;
  String _stage = 'setup'; // setup | timer | break | mood | celebrate
  bool _manualMode = false;
  bool _autoBreak = true;
  int _completedRounds = 0;

  final TextEditingController _goalCtrl = TextEditingController();

  int _totalSec = 25 * 60;
  int _leftSec = 25 * 60;
  static const int _breakTotalSec = 5 * 60;
  int _breakLeftSec = _breakTotalSec;
  bool _running = false;
  Timer? _timer;
  DateTime? _endAt;

  int _manualMinutes = 25;
  int _finalMinutes = 25;
  String _mood = 'semangat';

  ({int exp, int coins, bool increased})? _rewardResult;

  bool get _isPhysical => _track == 'samapta';
  bool get _showSecondsUnit => _isPhysical && _totalSec < 120;
  bool get _isLockedStage => _stage == 'timer' || _stage == 'break';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final vis = StriveDatasets.visibleTracks(
      widget.store.profile,
      widget.store.game.viewMode,
    );
    _tracks = vis.isNotEmpty ? vis : ['utbk'];
    _track = (widget.initialTrack != null && _tracks.contains(widget.initialTrack))
        ? widget.initialTrack!
        : _tracks.first;

    final subs = StriveDatasets.subtestsFor(_track, widget.store.profile);
    _subtest = (widget.initialSubtest != null &&
            subs.any((s) => s.id == widget.initialSubtest))
        ? widget.initialSubtest!
        : (subs.isNotEmpty ? subs.first.id : 'PU');

    final defaultSec = _isPhysical ? 60 : 25 * 60;
    _totalSec = defaultSec;
    _leftSec = defaultSec;
    _manualMinutes = _isPhysical ? 20 : 25;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _goalCtrl.dispose();
    NotificationService.instance.cancelFocusEnd();
    _setWakelock(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _running && _endAt != null) {
      _syncClockFromWallTime();
    }
  }

  void _syncClockFromWallTime() {
    if (!mounted || !_running || _endAt == null) return;
    final remaining = _endAt!.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      _onCountdownFinished();
    } else {
      setState(() {
        if (_stage == 'break') {
          _breakLeftSec = remaining;
        } else {
          _leftSec = remaining;
        }
      });
    }
  }

  Future<void> _setWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  void _hapticLight() {
    if (widget.store.game.soundEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  String _shortTrackLabel(String id) {
    switch (id) {
      case 'utbk':
        return 'UTBK';
      case 'tka':
        return 'TKA';
      case 'skd':
        return 'SKD';
      case 'psikotes':
        return 'Psiko';
      case 'samapta':
        return 'Samapta';
      default:
        return StriveDatasets.tracks[id]?['short'] ?? id.toUpperCase();
    }
  }

  void _selectTrack(String nextTrack) {
    _hapticLight();
    final wasPhysical = _isPhysical;
    final nextPhysical = nextTrack == 'samapta';
    final subs = StriveDatasets.subtestsFor(nextTrack, widget.store.profile);
    setState(() {
      _track = nextTrack;
      _subtest = subs.isNotEmpty ? subs.first.id : 'PU';
      if (wasPhysical != nextPhysical) {
        final sec = nextPhysical ? 60 : 25 * 60;
        _totalSec = sec;
        _leftSec = sec;
        _manualMinutes = nextPhysical ? 20 : 25;
      }
    });
  }

  void _pickPreset(int seconds) {
    _hapticLight();
    setState(() {
      _totalSec = seconds;
      _leftSec = seconds;
    });
  }

  void _stepDuration(int deltaMinutes) {
    _hapticLight();
    setState(() {
      if (_manualMode) {
        _manualMinutes = (_manualMinutes + deltaMinutes).clamp(5, 240);
        return;
      }
      if (_isPhysical) {
        if (_totalSec == 60 && deltaMinutes > 0) {
          _totalSec = 5 * 60;
        } else if (_totalSec <= 5 * 60 && deltaMinutes < 0) {
          _totalSec = 60;
        } else {
          final nextMin = ((_totalSec / 60).round() + deltaMinutes).clamp(1, 180);
          _totalSec = nextMin * 60;
        }
      } else {
        final nextMin = ((_totalSec / 60).round() + deltaMinutes).clamp(5, 180);
        _totalSec = nextMin * 60;
      }
      _leftSec = _totalSec;
    });
  }

  void _startTimerStage() {
    _hapticLight();
    setState(() {
      _leftSec = _totalSec;
      _stage = 'timer';
      _running = true;
    });
    _endAt = DateTime.now().add(Duration(seconds: _totalSec));
    NotificationService.instance.scheduleFocusEnd(
      after: Duration(seconds: _totalSec),
      label: '${_shortTrackLabel(_track)} $_subtest',
    );
    _setWakelock(true);
    _startTicker();
  }

  void _startBreakStage() {
    _hapticLight();
    _timer?.cancel();
    setState(() {
      _breakLeftSec = _breakTotalSec;
      _stage = 'break';
      _running = true;
    });
    _endAt = DateTime.now().add(const Duration(seconds: _breakTotalSec));
    NotificationService.instance.scheduleFocusEnd(
      after: const Duration(seconds: _breakTotalSec),
      label: 'Istirahat 5 menit',
    );
    _setWakelock(true);
    _startTicker();
  }

  void _onCountdownFinished() {
    _timer?.cancel();
    _endAt = null;
    NotificationService.instance.cancelFocusEnd();
    _setWakelock(false);
    if (widget.store.game.soundEnabled) {
      HapticFeedback.heavyImpact();
    }
    if (_stage == 'break') {
      setState(() {
        _breakLeftSec = 0;
        _running = false;
        _stage = 'mood';
      });
      return;
    }

    _completedRounds += 1;
    final elapsedMins = _computeElapsedMinutes();
    if (_autoBreak && !_isPhysical && _totalSec >= 10 * 60) {
      setState(() {
        _leftSec = 0;
        _finalMinutes = elapsedMins;
      });
      _startBreakStage();
    } else {
      setState(() {
        _leftSec = 0;
        _running = false;
        _finalMinutes = elapsedMins;
        _stage = 'mood';
      });
    }
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_endAt != null) {
        final rem = _endAt!.difference(DateTime.now()).inSeconds;
        if (rem <= 0) {
          t.cancel();
          _onCountdownFinished();
        } else {
          setState(() {
            if (_stage == 'break') {
              _breakLeftSec = rem;
            } else {
              _leftSec = rem;
            }
          });
        }
      }
    });
  }

  void _togglePause() {
    _hapticLight();
    if (_running) {
      _timer?.cancel();
      _endAt = null;
      NotificationService.instance.cancelFocusEnd();
      _setWakelock(false);
      setState(() => _running = false);
    } else {
      final rem = _stage == 'break' ? _breakLeftSec : _leftSec;
      _endAt = DateTime.now().add(Duration(seconds: math.max(1, rem)));
      NotificationService.instance.scheduleFocusEnd(
        after: Duration(seconds: math.max(1, rem)),
        label: _stage == 'break'
            ? 'Istirahat'
            : '${_shortTrackLabel(_track)} $_subtest',
      );
      setState(() => _running = true);
      _setWakelock(true);
      _startTicker();
    }
  }

  void _addFiveMinutes() {
    _hapticLight();
    setState(() {
      if (_stage == 'break') {
        _breakLeftSec += 5 * 60;
      } else {
        _totalSec += 5 * 60;
        _leftSec += 5 * 60;
      }
    });
    if (_running) {
      final rem = _stage == 'break' ? _breakLeftSec : _leftSec;
      _endAt = DateTime.now().add(Duration(seconds: rem));
      NotificationService.instance.scheduleFocusEnd(
        after: Duration(seconds: rem),
        label: '${_shortTrackLabel(_track)} $_subtest',
      );
    }
  }

  void _resetTimer() {
    _hapticLight();
    _timer?.cancel();
    _endAt = null;
    NotificationService.instance.cancelFocusEnd();
    _setWakelock(false);
    setState(() {
      _running = false;
      _leftSec = _totalSec;
    });
  }

  int _computeElapsedMinutes() {
    if (_manualMode) {
      return _manualMinutes.clamp(1, 480);
    }
    final spent = _totalSec - _leftSec;
    if (spent <= 0) return math.max(1, (_totalSec / 60).round());
    return math.max(1, (spent / 60).ceil());
  }

  void _goToMoodStage() {
    _hapticLight();
    _timer?.cancel();
    _endAt = null;
    NotificationService.instance.cancelFocusEnd();
    _setWakelock(false);
    final mins = _stage == 'break' ? _finalMinutes : _computeElapsedMinutes();
    setState(() {
      _running = false;
      _finalMinutes = mins;
      _stage = 'mood';
    });
  }

  Future<void> _confirmExitActiveSession() async {
    final palette = widget.store.palette;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Keluar dari Sesi Berjalan?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          _stage == 'break'
              ? 'Istirahat masih berjalan. Kamu bisa langsung catat sesi fokusmu sekarang atau lanjut istirahat.'
              : 'Timer fokus masih aktif. Pilih Selesai & Catat agar menit belajarmu tetap tersimpan.',
          style: const TextStyle(fontSize: 13, color: StriveColors.inkMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: const Text('Batal Sesi', style: TextStyle(color: StriveColors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('stay'),
            child: Text('Lanjut', style: TextStyle(color: palette.brand600, fontWeight: FontWeight.w700)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: palette.ctaDark),
            onPressed: () => Navigator.of(ctx).pop('finish'),
            child: const Text('Catat Sesi'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'finish') {
      _goToMoodStage();
    } else if (choice == 'cancel') {
      _timer?.cancel();
      _endAt = null;
      NotificationService.instance.cancelFocusEnd();
      _setWakelock(false);
      Navigator.of(context).pop();
    }
  }

  void _handleTopBack() {
    if (_isLockedStage) {
      _confirmExitActiveSession();
      return;
    }
    if (_stage == 'mood') {
      _timer?.cancel();
      _endAt = null;
      NotificationService.instance.cancelFocusEnd();
      _setWakelock(false);
      setState(() {
        _running = false;
        _stage = 'setup';
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  void _saveSession() {
    final mins = _finalMinutes.clamp(1, 480);
    final res = widget.store.logSession(
      track: _track,
      subtest: _subtest,
      type: _isPhysical ? 'physical' : 'academic',
      minutes: mins,
      mood: _mood,
    );
    setState(() {
      _rewardResult = res;
      _stage = 'celebrate';
    });
  }

  String _fmtTime(int sec) {
    final s = math.max(0, sec);
    final m = s ~/ 60;
    final r = s % 60;
    return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }

  String _headerTitle() {
    switch (_stage) {
      case 'break':
        return 'Istirahat Sejenak';
      case 'mood':
        return 'Check-in Sesi';
      case 'celebrate':
        return 'Sesi Selesai';
      case 'timer':
      case 'setup':
      default:
        return 'Sesi Fokus';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.store.palette;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final subs = StriveDatasets.subtestsFor(_track, widget.store.profile);
    SubtestDef? selectedSub;
    for (final s in subs) {
      if (s.id == _subtest) {
        selectedSub = s;
        break;
      }
    }
    final trackLabel =
        StriveDatasets.tracks[_track]?['name'] ?? _track.toUpperCase();

    return PopScope(
      canPop: !_isLockedStage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isLockedStage) {
          _confirmExitActiveSession();
        }
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: const BoxDecoration(
            color: StriveColors.bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DFEE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                // Top bar: circular white < close/back button left + centered "Sesi Fokus" title
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                  child: Row(
                    children: [
                      StriveBouncyTap(
                        scaleDown: 0.90,
                        onTap: _handleTopBack,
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
                                    .withValues(alpha: 0.07),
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
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            _headerTitle(),
                            key: ValueKey('title-$_stage'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: StriveColors.ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 36),
                    ],
                  ),
                ),

                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.04),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey('stage-$_stage'),
                        child: _stage == 'setup'
                            ? _buildSetupStage(palette, subs)
                            : _stage == 'timer'
                                ? _buildTimerStage(
                                    palette,
                                    trackLabel,
                                    selectedSub?.short ?? _subtest,
                                  )
                                : _stage == 'break'
                                    ? _buildBreakStage(
                                        palette,
                                        trackLabel,
                                        selectedSub?.short ?? _subtest,
                                      )
                                    : _stage == 'mood'
                                        ? _buildMoodStage(palette)
                                        : _buildCelebrateStage(
                                            palette,
                                            trackLabel,
                                            selectedSub?.short ?? _subtest,
                                          ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== STAGE 0: SETUP (IMAGE 1 RIGHT PHONE) ====================
  Widget _buildSetupStage(StrivePalette palette, List<SubtestDef> subs) {
    final presets = _isPhysical ? _samaptaPresets : _academicPresets;
    final displayNumber = _manualMode
        ? '$_manualMinutes'
        : (_showSecondsUnit ? '$_totalSec' : '${(_totalSec / 60).round()}');
    final displayUnit = _manualMode
        ? 'menit'
        : (_showSecondsUnit ? 'detik' : 'menit');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Centered friendly subtitle
        const Text(
          'Strive siap fokus bareng kamu!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 6),

        // Peeking Blue Dragon Mascot flanked by sparkles behind Card 1 top edge
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 112,
              child: StriveSparklesOverlay(
                color: palette.brand400.withValues(alpha: 0.72),
                secondaryColor: palette.brand200,
                dense: true,
              ),
            ),
            const Positioned(
              top: 2,
              child: StriveMascot(
                mood: 'cheer',
                size: 96,
                animated: true,
              ),
            ),

            // Card 1: Mau fokus apa?
            Padding(
              padding: const EdgeInsets.only(top: 68),
              child: StriveCard(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mau fokus apa?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: StriveColors.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tracks.map((tId) {
                        final active = _track == tId;
                        return _SkyPillChip(
                          label: _shortTrackLabel(tId),
                          selected: active,
                          palette: palette,
                          onTap: () => _selectTrack(tId),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _isPhysical ? 'Latihan fisik' : 'Subtes',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: StriveColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: subs.asMap().entries.map((entry) {
                          final s = entry.value;
                          final active = _subtest == s.id;
                          return Padding(
                            padding: EdgeInsets.only(
                              right: entry.key == subs.length - 1 ? 0 : 7,
                            ),
                            child: _SkyPillChip(
                              label: s.short,
                              selected: active,
                              compact: true,
                              palette: palette,
                              onTap: () {
                                _hapticLight();
                                setState(() => _subtest = s.id);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Card 2: Durasi fokus
        StriveCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Durasi fokus',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: StriveColors.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StriveBouncyTap(
                    scaleDown: 0.94,
                    onTap: () {
                      _hapticLight();
                      setState(() => _manualMode = !_manualMode);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _manualMode
                            ? palette.brand500
                            : palette.brand50,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _manualMode
                              ? palette.brand500
                              : palette.brand100,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _manualMode
                                ? Icons.edit_note_rounded
                                : Icons.timer_outlined,
                            size: 13.5,
                            color: _manualMode
                                ? Colors.white
                                : palette.brand700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Catat Manual',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _manualMode
                                  ? Colors.white
                                  : palette.brand700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Big centered animated number flanked by circular - and + stepper buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CircleStepButton(
                    icon: Icons.remove_rounded,
                    onTap: () => _stepDuration(-5),
                  ),
                  const SizedBox(width: 28),
                  SizedBox(
                    width: 108,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 190),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.86, end: 1.0)
                                  .animate(anim),
                              child: child,
                            ),
                          ),
                          child: Text(
                            displayNumber,
                            key: ValueKey('dur-$displayNumber-$displayUnit'),
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              color: StriveColors.ink,
                              letterSpacing: -1.0,
                              height: 1.05,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayUnit,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: StriveColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 28),
                  _CircleStepButton(
                    icon: Icons.add_rounded,
                    onTap: () => _stepDuration(5),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Quick preset pills
              if (!_manualMode)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 7,
                  runSpacing: 7,
                  children: presets.map((p) {
                    return _SkyPillChip(
                      label: p.label,
                      selected: _totalSec == p.seconds,
                      compact: true,
                      palette: palette,
                      onTap: () => _pickPreset(p.seconds),
                    );
                  }).toList(),
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 7,
                  runSpacing: 7,
                  children: _manualPresets.map((m) {
                    return _SkyPillChip(
                      label: '${m}m',
                      selected: _manualMinutes == m,
                      compact: true,
                      palette: palette,
                      onTap: () {
                        _hapticLight();
                        setState(() => _manualMinutes = m);
                      },
                    );
                  }).toList(),
                ),
              if (!_manualMode && !_isPhysical) ...[
                const SizedBox(height: 14),
                const Divider(height: 1, color: StriveColors.well),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.autorenew_rounded,
                      size: 16,
                      color: _autoBreak ? palette.brand600 : StriveColors.inkMuted,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Istirahat Pomodoro 5m otomatis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: StriveColors.ink,
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: _autoBreak,
                      activeTrackColor: palette.brand500,
                      onChanged: (v) {
                        _hapticLight();
                        setState(() => _autoBreak = v);
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Optional mini session target
        StriveInputField(
          palette: palette,
          controller: _goalCtrl,
          placeholder: 'Target mini sesi ini (opsional, mis. 20 soal PK)',
          prefixIcon: const Icon(
            Icons.flag_outlined,
            size: 18,
            color: StriveColors.inkMuted,
          ),
        ),

        const SizedBox(height: 16),

        // Bottom full-width Deep Midnight Navy CTA
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.primary,
          size: StriveButtonSize.lg,
          fullWidth: true,
          onPressed: _manualMode ? _goToMoodStage : _startTimerStage,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _manualMode
                    ? Icons.check_circle_outline_rounded
                    : Icons.play_arrow_rounded,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(_manualMode ? 'Lanjut Check-in' : 'Mulai sesi fokus'),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== STAGE 1: LIVE GLOWING TIMER ====================
  Widget _buildTimerStage(
    StrivePalette palette,
    String trackLabel,
    String subLabel,
  ) {
    final progress = _totalSec > 0
        ? ((_totalSec - _leftSec) / _totalSec).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      children: [
        const SizedBox(height: 4),
        StriveStatusPill(
          label: '$trackLabel · $subLabel',
          tone: 'brand',
          icon: _isPhysical ? 'dumbbell' : 'clock',
          palette: palette,
        ),
        if (_goalCtrl.text.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: StriveColors.line),
            ),
            child: Text(
              'Target: ${_goalCtrl.text.trim()}',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: StriveColors.ink,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),

        // Glowing blue circular countdown ring with animated breathing coach mascot
        Container(
          width: 244,
          height: 244,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: palette.brand500
                    .withValues(alpha: _running ? 0.22 : 0.08),
                blurRadius: _running ? 34 : 18,
                spreadRadius: _running ? 2 : 0,
              ),
            ],
          ),
          child: CustomPaint(
            painter: _CountdownRingPainter(
              progress: progress,
              trackColor: palette.brand100,
              startColor: palette.brand600,
              endColor: palette.brand400,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StriveMascot(
                    mood: 'coach',
                    size: 68,
                    animated: true,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _fmtTime(_leftSec),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: StriveColors.ink,
                      letterSpacing: -0.6,
                      height: 1.05,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _running ? palette.brand50 : StriveColors.well,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _running ? 'Fokus Berjalan' : 'Dijeda',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _running
                            ? palette.brand600
                            : StriveColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 14),
        const Text(
          'Timer tetap akurat di background & layar terjaga menyala',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: StriveColors.inkMuted,
          ),
        ),

        const SizedBox(height: 22),

        // Timer controls row: Reset, Pause/Resume, +5 mnt
        Row(
          children: [
            StriveButton(
              palette: palette,
              variant: StriveButtonVariant.outline,
              onPressed: _resetTimer,
              child: const Icon(Icons.refresh_rounded, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StriveButton(
                palette: palette,
                variant: _running
                    ? StriveButtonVariant.outline
                    : StriveButtonVariant.secondary,
                fullWidth: true,
                onPressed: _togglePause,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _running
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(_running ? 'Jeda' : 'Lanjutkan'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            StriveButton(
              palette: palette,
              variant: StriveButtonVariant.soft,
              onPressed: _addFiveMinutes,
              child: const Text('+5 mnt'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.primary,
          size: StriveButtonSize.lg,
          fullWidth: true,
          onPressed: _goToMoodStage,
          child: const Text('Selesai'),
        ),
      ],
    );
  }

  // ==================== STAGE 1B: POMODORO BREAK ====================
  Widget _buildBreakStage(
    StrivePalette palette,
    String trackLabel,
    String subLabel,
  ) {
    final progress = _breakTotalSec > 0
        ? ((_breakTotalSec - _breakLeftSec) / _breakTotalSec).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      children: [
        const SizedBox(height: 4),
        StriveStatusPill(
          label: 'Ronde $_completedRounds selesai · Istirahat 5 menit',
          tone: 'green',
          palette: palette,
        ),
        const SizedBox(height: 20),
        Container(
          width: 232,
          height: 232,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: StriveColors.emerald.withValues(alpha: 0.18),
                blurRadius: 30,
              ),
            ],
          ),
          child: CustomPaint(
            painter: _CountdownRingPainter(
              progress: progress,
              trackColor: StriveColors.emeraldSoft,
              startColor: StriveColors.emerald,
              endColor: StriveColors.lime400,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StriveMascot(
                    mood: 'happy',
                    size: 64,
                    animated: true,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _fmtTime(_breakLeftSec),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: StriveColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tarik napas & minum air',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StriveColors.emeraldInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Fokus $trackLabel · $subLabel ($_finalMinutes menit) sudah aman tercatat.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.outline,
                fullWidth: true,
                onPressed: _togglePause,
                child: Text(_running ? 'Jeda' : 'Lanjut'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.primary,
                fullWidth: true,
                onPressed: _goToMoodStage,
                child: const Text('Catat Mood'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== STAGE 2: MOOD CHECK-IN ====================
  Widget _buildMoodStage(StrivePalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Bagaimana perasaanmu setelah sesi ini?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 14),
        StriveEntrance(
          delay: Duration.zero,
          child: StriveCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Durasi sesi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: StriveColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Sesuaikan menit jika perlu',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                _CircleStepButton(
                  icon: Icons.remove_rounded,
                  size: 34,
                  onTap: () {
                    _hapticLight();
                    setState(
                      () => _finalMinutes = math.max(1, _finalMinutes - 5),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '$_finalMinutes mnt',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: StriveColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                _CircleStepButton(
                  icon: Icons.add_rounded,
                  size: 34,
                  onTap: () {
                    _hapticLight();
                    setState(
                      () => _finalMinutes = math.min(480, _finalMinutes + 5),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ..._moodOptions.asMap().entries.map((entry) {
          final idx = entry.key;
          final m = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StriveEntrance(
              delay: Duration(milliseconds: 55 * (idx + 1)),
              child: StriveOptionCard(
                palette: palette,
                selected: _mood == m.id,
                onTap: () {
                  _hapticLight();
                  setState(() => _mood = m.id);
                },
                icon: m.icon,
                tone: m.tone,
                title: m.title,
                subtitle: m.subtitle,
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.outline,
                size: StriveButtonSize.lg,
                fullWidth: true,
                onPressed: () => setState(() => _stage = 'setup'),
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.primary,
                size: StriveButtonSize.lg,
                fullWidth: true,
                onPressed: _saveSession,
                child: const Text('Simpan Sesi'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== STAGE 3: DREAMY CELEBRATION ====================
  Widget _buildCelebrateStage(
    StrivePalette palette,
    String trackLabel,
    String subLabel,
  ) {
    final res = _rewardResult;
    final streak = widget.store.game.streak;
    return Column(
      children: [
        SizedBox(
          height: 158,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      palette.glowStart.withValues(alpha: 0.72),
                      palette.brand50.withValues(alpha: 0.20),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: palette.brand400.withValues(alpha: 0.75),
                  secondaryColor: StriveColors.gold.withValues(alpha: 0.85),
                  dense: true,
                ),
              ),
              // Left floating Streak Flame badge
              Positioned(
                left: 34,
                top: 28,
                child: StriveFloat(
                  distance: 5,
                  phase: 1.0,
                  child: Container(
                    padding: const EdgeInsets.all(9),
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
                      size: 38,
                      animated: true,
                    ),
                  ),
                ),
              ),
              // Right floating Trophy badge
              Positioned(
                right: 34,
                top: 28,
                child: StriveFloat(
                  distance: 5,
                  phase: 2.6,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: StriveColors.gold.withValues(alpha: 0.22),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const StriveIllustration(
                      type: StriveArtType.trophy,
                      size: 38,
                    ),
                  ),
                ),
              ),
              // Center joyful star mascot
              StriveFloat(
                distance: 6,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.85),
                    boxShadow: [
                      BoxShadow(
                        color: palette.brand500.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const StriveMascot(
                    mood: 'star',
                    size: 94,
                    animated: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const StriveEntrance(
          delay: Duration(milliseconds: 50),
          child: Text(
            'Kerja bagus, sesi tuntas!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: StriveColors.ink,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 5),
        StriveEntrance(
          delay: const Duration(milliseconds: 100),
          child: Text(
            (res?.increased ?? false)
                ? 'Streak aktif di $streak hari beruntun.'
                : 'Konsistensi harianmu makin terjaga.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkMuted,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: StriveEntrance(
                delay: const Duration(milliseconds: 120),
                child: StriveStatFrame(
                  label: 'EXP',
                  value: '+${res?.exp ?? 0}',
                  icon: 'zap',
                  color: 'brand',
                  palette: palette,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StriveEntrance(
                delay: const Duration(milliseconds: 170),
                child: StriveStatFrame(
                  label: 'Koin',
                  value: '+${res?.coins ?? 0}',
                  icon: 'coins',
                  color: 'gold',
                  palette: palette,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StriveEntrance(
                delay: const Duration(milliseconds: 220),
                child: StriveStatFrame(
                  label: 'Streak',
                  value: '$streak hr',
                  art: const StriveStreakLogo(
                    state: 'active',
                    size: 34,
                    animated: true,
                  ),
                  color: 'orange',
                  palette: palette,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        StriveStatusPill(
          label: '$_finalMinutes mnt · $trackLabel · $subLabel',
          tone: 'brand',
          palette: palette,
        ),
        const SizedBox(height: 20),
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.primary,
          size: StriveButtonSize.lg,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Selesai'),
        ),
      ],
    );
  }
}

class _SkyPillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _SkyPillChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      scaleDown: 0.93,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 13 : 15,
          vertical: compact ? 7.5 : 9,
        ),
        decoration: BoxDecoration(
          color: selected ? palette.brand500 : StriveColors.well,
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.brand500.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 12.5 : 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : StriveColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _CircleStepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _CircleStepButton({
    required this.icon,
    required this.onTap,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      scaleDown: 0.88,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: StriveColors.well,
          shape: BoxShape.circle,
          border: Border.all(color: StriveColors.line, width: 1),
        ),
        child: Icon(
          icon,
          size: size * 0.48,
          color: StriveColors.ink,
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  const _CountdownRingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = trackColor,
    );

    if (progress > 0) {
      final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [endColor, startColor],
          ).createShader(rect),
      );

      final tipAngle = -math.pi / 2 + sweep;
      final tip = Offset(
        center.dx + radius * math.cos(tipAngle),
        center.dy + radius * math.sin(tipAngle),
      );
      canvas.drawCircle(
        tip,
        5.5,
        Paint()..color = startColor.withValues(alpha: 0.28),
      );
      canvas.drawCircle(tip, 3.2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.startColor != startColor ||
      oldDelegate.trackColor != trackColor;
}
