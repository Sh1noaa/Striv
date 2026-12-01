import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

/// Opens the 3-Mode 60-Second Micro-Drill Hub:
/// - 'pauli': Pauli / Kraepelin penjumlahan cepat 6 kolom x 10 detik
/// - 'hilang': Tes Kecermatan Angka & Huruf Hilang (Polri / TNI / Kedinasan)
/// - 'hitung': Sprint Hitung Cepat TIU & Pengetahuan Kuantitatif
Future<void> showPauliDrillModal(
  BuildContext context,
  StriveStore store, {
  String initialMode = 'pauli',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PauliDrillSheet(
      store: store,
      initialMode: initialMode,
    ),
  );
}

class _MathQuestion {
  final String prompt;
  final List<String> options;
  final int correctIndex;

  const _MathQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });
}

class _MissingPuzzle {
  final List<String> keys; // 5 characters mapped to A, B, C, D, E
  final List<String> shown; // 4 of the 5 characters shuffled
  final int missingIndex; // 0..4 (A..E)

  const _MissingPuzzle({
    required this.keys,
    required this.shown,
    required this.missingIndex,
  });
}

class _PauliDrillSheet extends StatefulWidget {
  final StriveStore store;
  final String initialMode;

  const _PauliDrillSheet({
    required this.store,
    this.initialMode = 'pauli',
  });

  @override
  State<_PauliDrillSheet> createState() => _PauliDrillSheetState();
}

class _PauliDrillSheetState extends State<_PauliDrillSheet> {
  static const int _totalSeconds = 60;
  static const int _intervals = 6;
  static const List<String> _abcde = ['A', 'B', 'C', 'D', 'E'];

  final math.Random _rng = math.Random();
  late String _mode; // 'pauli' | 'hilang' | 'hitung'
  String _stage = 'ready'; // ready | play | result
  int _timeLeft = _totalSeconds;

  // Shared stats
  int _correct = 0;
  int _wrong = 0;
  int _combo = 0;
  int _bestCombo = 0;
  List<int> _buckets = List<int>.filled(_intervals, 0);
  String? _flash; // 'ok' | 'bad' | null
  Timer? _timer;
  Timer? _flashTimer;

  // Mode-specific active questions
  late (int, int) _pauliPair;
  late List<String> _missingPool;
  late _MissingPuzzle _missingPuzzle;
  late _MathQuestion _mathQuestion;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _pauliPair = _nextPauliPair();
    _missingPool = _buildMissingPool();
    _missingPuzzle = _nextMissingPuzzle(_missingPool);
    _mathQuestion = _nextMathQuestion();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  (int, int) _nextPauliPair() => (_rng.nextInt(9) + 1, _rng.nextInt(9) + 1);

  List<String> _buildMissingPool() {
    const sets = [
      ['1', '4', '7', '2', '9'],
      ['3', '8', '5', '0', '6'],
      ['K', 'M', 'P', 'R', 'W'],
      ['2', '6', '9', '3', '7'],
      ['B', 'D', 'F', 'H', 'N'],
      ['5', '1', '8', '4', '0'],
    ];
    return List<String>.from(sets[_rng.nextInt(sets.length)]);
  }

  _MissingPuzzle _nextMissingPuzzle(List<String> keys) {
    final missingIdx = _rng.nextInt(5);
    final shown = <String>[];
    for (var i = 0; i < 5; i++) {
      if (i != missingIdx) shown.add(keys[i]);
    }
    shown.shuffle(_rng);
    return _MissingPuzzle(keys: keys, shown: shown, missingIndex: missingIdx);
  }

  _MathQuestion _nextMathQuestion() {
    final kind = _rng.nextInt(4);
    late String prompt;
    late int answer;

    if (kind == 0) {
      // Fast addition / subtraction
      final a = 14 + _rng.nextInt(65);
      final b = 12 + _rng.nextInt(48);
      if (_rng.nextBool()) {
        prompt = '$a + $b = ?';
        answer = a + b;
      } else {
        final hi = math.max(a, b) + 15;
        final lo = math.min(a, b);
        prompt = '$hi - $lo = ?';
        answer = hi - lo;
      }
    } else if (kind == 1) {
      // Fast multiplication
      final a = 6 + _rng.nextInt(14);
      final b = 3 + _rng.nextInt(9);
      prompt = '$a x $b = ?';
      answer = a * b;
    } else if (kind == 2) {
      // Percentage (TIU / PK classic)
      const pcts = [10, 20, 25, 50];
      final pct = pcts[_rng.nextInt(pcts.length)];
      final mult = 2 + _rng.nextInt(12);
      final base = pct == 25 ? mult * 20 : mult * 10;
      prompt = '$pct% dari $base = ?';
      answer = (base * pct) ~/ 100;
    } else {
      // Number series (TIU Deret Angka)
      final start = 3 + _rng.nextInt(12);
      final step = 3 + _rng.nextInt(7);
      final n1 = start;
      final n2 = start + step;
      final n3 = start + step * 2;
      final n4 = start + step * 3;
      prompt = '$n1, $n2, $n3, $n4, ...';
      answer = start + step * 4;
    }

    final wrongs = <int>{};
    const deltas = [-10, -4, -3, -2, -1, 1, 2, 3, 4, 10];
    while (wrongs.length < 3) {
      final candidate = answer + deltas[_rng.nextInt(deltas.length)];
      if (candidate > 0 && candidate != answer) {
        wrongs.add(candidate);
      }
    }
    final all = [answer, ...wrongs]..shuffle(_rng);
    return _MathQuestion(
      prompt: prompt,
      options: all.map((e) => '$e').toList(),
      correctIndex: all.indexOf(answer),
    );
  }

  void _startDrill() {
    _timer?.cancel();
    _flashTimer?.cancel();
    if (widget.store.game.soundEnabled) {
      HapticFeedback.lightImpact();
    }
    final newPool = _buildMissingPool();
    setState(() {
      _stage = 'play';
      _timeLeft = _totalSeconds;
      _correct = 0;
      _wrong = 0;
      _combo = 0;
      _bestCombo = 0;
      _buckets = List<int>.filled(_intervals, 0);
      _pauliPair = _nextPauliPair();
      _missingPool = newPool;
      _missingPuzzle = _nextMissingPuzzle(newPool);
      _mathQuestion = _nextMathQuestion();
      _flash = null;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timeLeft <= 1) {
        t.cancel();
        if (widget.store.game.soundEnabled) {
          HapticFeedback.heavyImpact();
        }
        setState(() {
          _timeLeft = 0;
          _stage = 'result';
        });
      } else {
        final nextLeft = _timeLeft - 1;
        // Rotate missing-character column keys every 10s (authentic Polri/TNI kecermatan!)
        final prevCol = (_totalSeconds - _timeLeft) ~/ 10;
        final nextCol = (_totalSeconds - nextLeft) ~/ 10;
        setState(() {
          _timeLeft = nextLeft;
          if (_mode == 'hilang' && nextCol != prevCol) {
            _missingPool = _buildMissingPool();
            _missingPuzzle = _nextMissingPuzzle(_missingPool);
          }
        });
      }
    });
  }

  void _recordAnswer(bool isCorrect) {
    final elapsed = _totalSeconds - _timeLeft;
    final bucketIdx = (elapsed ~/ 10).clamp(0, _intervals - 1);

    if (widget.store.game.soundEnabled) {
      if (isCorrect) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.mediumImpact();
      }
    }

    setState(() {
      if (isCorrect) {
        _correct += 1;
        _combo += 1;
        if (_combo > _bestCombo) _bestCombo = _combo;
        _buckets[bucketIdx] += 1;
        _flash = 'ok';
      } else {
        _wrong += 1;
        _combo = 0;
        _flash = 'bad';
      }
      if (_mode == 'pauli') {
        _pauliPair = _nextPauliPair();
      } else if (_mode == 'hilang') {
        _missingPuzzle = _nextMissingPuzzle(_missingPool);
      } else {
        _mathQuestion = _nextMathQuestion();
      }
    });

    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  void _handlePauliDigit(int digit) {
    if (_stage != 'play') return;
    final expected = (_pauliPair.$1 + _pauliPair.$2) % 10;
    _recordAnswer(digit == expected);
  }

  void _handleMissingPick(int idx) {
    if (_stage != 'play') return;
    _recordAnswer(idx == _missingPuzzle.missingIndex);
  }

  void _handleMathPick(int idx) {
    if (_stage != 'play') return;
    _recordAnswer(idx == _mathQuestion.correctIndex);
  }

  void _finishEarly() {
    _timer?.cancel();
    setState(() => _stage = 'result');
  }

  Future<void> _handleExitAttempt() async {
    if (_stage != 'play') {
      Navigator.of(context).pop();
      return;
    }
    final palette = widget.store.palette;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Hentikan Drill 60 Detik?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Latihan masih berjalan. Kamu bisa lanjutkan atau langsung lihat skor sejauh ini.',
          style: TextStyle(fontSize: 13, color: StriveColors.inkMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('quit'),
            child: const Text('Keluar', style: TextStyle(color: StriveColors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('stay'),
            child: Text('Lanjut', style: TextStyle(color: palette.brand600, fontWeight: FontWeight.w700)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: palette.ctaDark),
            onPressed: () => Navigator.of(ctx).pop('result'),
            child: const Text('Lihat Hasil'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'quit') {
      _timer?.cancel();
      Navigator.of(context).pop();
    } else if (choice == 'result') {
      _finishEarly();
    }
  }

  int get _totalAttempts => _correct + _wrong;

  int get _accuracy =>
      _totalAttempts > 0 ? ((_correct / _totalAttempts) * 100).round() : 0;

  List<int> get _colsScaled => _buckets.map((b) => math.max(1, b * 3)).toList();

  int get _stability => AnalyticsEngine.stabilityIndex(_colsScaled);

  double get _avgSpeed {
    final sum = _colsScaled.fold<int>(0, (a, b) => a + b);
    return ((sum / _intervals) * 10).round() / 10.0;
  }

  String get _modeTitle {
    switch (_mode) {
      case 'hilang':
        return 'Kecermatan Hilang';
      case 'hitung':
        return 'Sprint Hitung Cepat';
      case 'pauli':
      default:
        return 'Pauli / Kraepelin';
    }
  }

  void _saveResult() {
    if (_mode == 'hitung') {
      final exp = (20 + _correct * 2).clamp(20, 60);
      final coins = (5 + _correct ~/ 4).clamp(5, 14);
      widget.store.recordMicroDrill(
        label: 'Sprint Hitung Cepat ($_correct benar)',
        exp: exp,
        coins: coins,
      );
      Navigator.of(context).pop();
      return;
    }

    final acc = _accuracy;
    final rec = PsikotesRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateHelper.todayStr(),
      platform: _mode == 'hilang'
          ? 'Drill Kecermatan Hilang Strive (60 dtk)'
          : 'Simulasi Pauli Strive (60 dtk)',
      logika: (acc * 0.86).round().clamp(55, 100).toDouble(),
      verbal: (acc * 0.82).round().clamp(55, 100).toDouble(),
      numerik: ((_correct / 32.0) * 100).round().clamp(50, 100).toDouble(),
      kepribadian: 80,
      accuracy: acc.toDouble(),
      speed: _avgSpeed,
      columns: _colsScaled,
    );
    widget.store.addPsikotes(rec);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.store.palette;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;
    final currentCol = (((_totalSeconds - _timeLeft) ~/ 10) + 1).clamp(1, _intervals);

    return PopScope(
      canPop: _stage != 'play',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stage == 'play') {
          _handleExitAttempt();
        }
      },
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
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Row(
                  children: [
                    StriveBouncyTap(
                      onTap: _handleExitAttempt,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: StriveColors.line),
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          size: 22,
                          color: StriveColors.ink,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Micro-Drill 60 Detik',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: StriveColors.ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            _modeTitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.brand600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 36),
                  ],
                ),
              ),
              const Divider(height: 1, color: StriveColors.line),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                  child: _stage == 'ready'
                      ? _buildReadyStage(palette)
                      : _stage == 'play'
                          ? _buildPlayStage(palette, currentCol)
                          : _buildResultStage(palette),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReadyStage(StrivePalette palette) {
    final desc = _mode == 'hilang'
        ? 'Setiap 10 detik kunci A-E berubah. Temukan 1 karakter yang HILANG dari 4 karakter yang tampil secepat mungkin.'
        : _mode == 'hitung'
            ? 'Latih refleks aritmetika cepat, persen, dan deret angka khas TIU SKD & PK UTBK dalam 60 detik.'
            : 'Jumlahkan 2 angka yang muncul lalu tekan digit SATUAN-nya (misal 7 + 8 = 15 -> tekan 5). Latih kecepatan & stabilitas 6 kolom.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 3-mode selector pills
        StriveSegmentTabs(
          palette: palette,
          value: _mode,
          items: const [
            ('pauli', 'Pauli'),
            ('hilang', 'Kecermatan'),
            ('hitung', 'Hitung Cepat'),
          ],
          onChange: (v) => setState(() => _mode = v),
        ),
        const SizedBox(height: 16),
        StriveCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const StriveMascot(mood: 'coach', size: 84, animated: true),
              const SizedBox(height: 12),
              Text(
                _modeTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: StriveColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: StriveColors.inkMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  StriveStatusPill(label: '60 Detik', tone: 'blue', palette: palette),
                  StriveStatusPill(label: '6 Kolom Grafik', tone: 'green', palette: palette),
                  StriveStatusPill(label: 'Bonus EXP & Streak', tone: 'amber', palette: palette),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.primary,
          size: StriveButtonSize.lg,
          fullWidth: true,
          onPressed: _startDrill,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, size: 20),
              SizedBox(width: 6),
              Text('Mulai Drill 60 Detik'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayStage(StrivePalette palette, int currentCol) {
    final flashColor = _flash == 'ok'
        ? StriveColors.emerald
        : _flash == 'bad'
            ? StriveColors.red
            : StriveColors.line;
    final flashBg = _flash == 'ok'
        ? StriveColors.emeraldSoft
        : _flash == 'bad'
            ? StriveColors.redSoft
            : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live HUD bar
        Row(
          children: [
            Expanded(
              child: _MiniHudTile(
                label: 'Sisa Waktu',
                value: '${_timeLeft}d',
                valueColor: _timeLeft <= 10 ? StriveColors.red : palette.brand700,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniHudTile(
                label: 'Kolom',
                value: '$currentCol/6',
                valueColor: StriveColors.ink,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniHudTile(
                label: 'Benar',
                value: '$_correct',
                valueColor: StriveColors.emeraldInk,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniHudTile(
                label: 'Combo',
                value: '${_combo}x',
                valueColor: StriveColors.orangeInk,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StriveProgressBar(
          value: ((_totalSeconds - _timeLeft) / _totalSeconds) * 100,
          palette: palette,
          color: _timeLeft <= 10 ? 'red' : 'brand',
          height: 8,
        ),
        const SizedBox(height: 14),

        // Interactive Question Stage
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: flashBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: flashColor, width: 1.5),
          ),
          child: _mode == 'pauli'
              ? _buildPauliPrompt()
              : _mode == 'hilang'
                  ? _buildMissingPrompt(palette)
                  : _buildMathPrompt(),
        ),
        const SizedBox(height: 14),

        // Input Keypad / Answer Choices
        if (_mode == 'pauli')
          _buildPauliKeypad(palette)
        else if (_mode == 'hilang')
          _buildMissingButtons(palette)
        else
          _buildMathButtons(palette),

        const SizedBox(height: 12),
        StriveButton(
          palette: palette,
          variant: StriveButtonVariant.outline,
          fullWidth: true,
          onPressed: _finishEarly,
          child: const Text('Selesaikan Lebih Awal'),
        ),
      ],
    );
  }

  Widget _buildPauliPrompt() {
    return Column(
      children: [
        const Text(
          'Ketuk digit satuan dari penjumlahan:',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${_pauliPair.$1}',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: StriveColors.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '+',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: StriveColors.inkMuted,
                ),
              ),
            ),
            Text(
              '${_pauliPair.$2}',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: StriveColors.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMissingPrompt(StrivePalette palette) {
    return Column(
      children: [
        const Text(
          'Kunci Kolom (berubah tiap 10 detik)',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (i) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: palette.brand50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.brand200),
                ),
                child: Column(
                  children: [
                    Text(
                      _abcde[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: palette.brand700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _missingPuzzle.keys[i],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: StriveColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        const Text(
          'Huruf/Angka mana yang HILANG?',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _missingPuzzle.shown.map((ch) {
            return Container(
              width: 50,
              height: 50,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: StriveColors.cardSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: StriveColors.line),
              ),
              child: Center(
                child: Text(
                  ch,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: StriveColors.ink,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMathPrompt() {
    return Column(
      children: [
        const Text(
          'Jawab secepat mungkin:',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: StriveColors.inkMuted,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _mathQuestion.prompt,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: StriveColors.ink,
            letterSpacing: -0.4,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildPauliKeypad(StrivePalette palette) {
    Widget keyBtn(int n) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: StriveBouncyTap(
              scaleDown: 0.93,
              onTap: () => _handlePauliDigit(n),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: StriveColors.line),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '$n',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: StriveColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    return Column(
      children: [
        Row(children: [keyBtn(1), keyBtn(2), keyBtn(3), keyBtn(4), keyBtn(5)]),
        Row(children: [keyBtn(6), keyBtn(7), keyBtn(8), keyBtn(9), keyBtn(0)]),
      ],
    );
  }

  Widget _buildMissingButtons(StrivePalette palette) {
    return Row(
      children: List.generate(5, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == 4 ? 0 : 6),
            child: StriveBouncyTap(
              scaleDown: 0.92,
              onTap: () => _handleMissingPick(i),
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  color: palette.ctaDark,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    _abcde[i],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMathButtons(StrivePalette palette) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.6,
      children: List.generate(_mathQuestion.options.length, (i) {
        return StriveBouncyTap(
          scaleDown: 0.95,
          onTap: () => _handleMathPick(i),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: palette.brand200, width: 1.2),
            ),
            child: Center(
              child: Text(
                _mathQuestion.options[i],
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: palette.brand700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildResultStage(StrivePalette palette) {
    final maxCol = _buckets.fold<int>(1, (a, b) => math.max(a, b));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StriveCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const StriveMascot(mood: 'star', size: 78, animated: true),
              const SizedBox(height: 10),
              Text(
                '$_modeTitle Selesai!',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: StriveColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MiniHudTile(
                      label: 'Benar',
                      value: '$_correct',
                      valueColor: StriveColors.emeraldInk,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniHudTile(
                      label: 'Akurasi',
                      value: '$_accuracy%',
                      valueColor: palette.brand700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniHudTile(
                      label: _mode == 'hitung' ? 'Best Combo' : 'Stabilitas',
                      value: _mode == 'hitung' ? '${_bestCombo}x' : '$_stability%',
                      valueColor: StriveColors.orangeInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ritme Kecepatan per 10 Detik (6 Kolom)',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: StriveColors.inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 68,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(_intervals, (i) {
                    final ratio = (_buckets[i] / maxCol).clamp(0.12, 1.0);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${_buckets[i]}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Flexible(
                              child: FractionallySizedBox(
                                heightFactor: ratio,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: palette.brand500,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.outline,
                fullWidth: true,
                onPressed: _startDrill,
                child: const Text('Ulangi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: StriveButton(
                palette: palette,
                variant: StriveButtonVariant.primary,
                fullWidth: true,
                onPressed: _saveResult,
                child: Text(
                  _mode == 'hitung'
                      ? 'Klaim EXP & Koin'
                      : 'Simpan ke Psikotes',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniHudTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniHudTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: StriveColors.line),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: StriveColors.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
