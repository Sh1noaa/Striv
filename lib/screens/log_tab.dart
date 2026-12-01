import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../data/strive_datasets.dart';
import '../modals/pauli_drill_modal.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/samapta_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

class LogTab extends StatefulWidget {
  final StriveStore store;
  final String? initialSubTab;

  const LogTab({
    super.key,
    required this.store,
    this.initialSubTab,
  });

  @override
  State<LogTab> createState() => _LogTabState();
}

class _LogTabState extends State<LogTab> {
  String _sub = 'utbk';
  String _tryoutMode = 'utbk';
  String _samView = 'score';
  bool _showPlan = false;

  final Set<String> _expandedTryouts = {};
  final Set<String> _expandedSkd = {};
  final Set<String> _expandedPsi = {};
  final Set<String> _expandedCoach = {};
  final Set<String> _expandedSam = {};

  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;

  @override
  void initState() {
    super.initState();
    _heightCtrl = TextEditingController(text: widget.store.health.heightCm);
    _weightCtrl = TextEditingController(text: widget.store.health.weightKg);
    _syncTabs(useInitial: true);
  }

  @override
  void didUpdateWidget(covariant LogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != null && widget.initialSubTab != oldWidget.initialSubTab) {
      _syncTabs(useInitial: true);
    } else {
      _syncTabs(useInitial: false);
    }
    if (_heightCtrl.text != widget.store.health.heightCm) {
      _heightCtrl.text = widget.store.health.heightCm;
    }
    if (_weightCtrl.text != widget.store.health.weightKg) {
      _weightCtrl.text = widget.store.health.weightKg;
    }
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  List<(String, String)> _availableTabs() {
    final profile = widget.store.profile;
    final showPtn = profile?.hasPtn ?? true;
    final showKed = profile?.hasKedinasan ?? false;
    final items = <(String, String)>[
      if (showPtn) ('utbk', 'TryOut'),
      if (showKed) ...[
        ('skd', 'SKD & Psiko'),
        ('samapta', 'Samapta'),
      ],
    ];
    return items.isEmpty ? [('utbk', 'TryOut')] : items;
  }

  void _syncTabs({required bool useInitial}) {
    final items = _availableTabs();
    final tracks = widget.store.profile?.tracks ?? const ['utbk'];
    if (useInitial && widget.initialSubTab != null && items.any((e) => e.$1 == widget.initialSubTab)) {
      _sub = widget.initialSubTab!;
    } else if (!items.any((e) => e.$1 == _sub)) {
      _sub = items.first.$1;
    }
    if (!tracks.contains(_tryoutMode)) {
      _tryoutMode = tracks.contains('utbk') ? 'utbk' : (tracks.contains('tka') ? 'tka' : 'utbk');
    }
  }

  Future<String?> _pickDate(String initialIso) async {
    final init = DateHelper.parse(initialIso);
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2024),
      lastDate: DateTime(2028, 12, 31),
    );
    return picked == null ? null : DateHelper.formatIso(picked);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.store.palette;
    final items = _availableTabs();
    final activeSub = items.any((e) => e.$1 == _sub) ? _sub : items.first.$1;

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 108),
      children: [
        const Text(
          'Catat',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: StriveColors.ink,
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 14),
          StriveSegmentTabs(
            items: items,
            value: activeSub,
            onChange: (v) => setState(() => _sub = v),
            palette: palette,
          ),
        ],
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: Column(
            key: ValueKey(activeSub),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: activeSub == 'utbk'
                ? _buildTryoutSection(palette)
                : (activeSub == 'skd'
                      ? _buildSkdPsikoSection(palette)
                      : _buildSamaptaSection(palette)),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // 1. TRYOUT (UTBK / TKA)
  // =========================================================================
  List<Widget> _buildTryoutSection(StrivePalette palette) {
    final store = widget.store;
    final profile = store.profile;
    final tracks = profile?.tracks ?? const ['utbk'];
    final hasUtbk = tracks.contains('utbk');
    final hasTka = tracks.contains('tka');
    final mode = (hasUtbk && hasTka) ? _tryoutMode : (hasUtbk ? 'utbk' : 'tka');
    final subs = StriveDatasets.subtestsFor(mode, profile);
    final targets = AnalyticsEngine.targets(profile);
    final targetScore = mode == 'tka' ? targets['tka']! : targets['utbk']!;

    final filtered = store.tryouts.where((t) => t.track == mode).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final latest = filtered.isNotEmpty ? filtered.first : null;
    final latestTotal = latest != null ? AnalyticsEngine.tryoutTotal(latest) : null;
    final prevTotal = filtered.length > 1 ? AnalyticsEngine.tryoutTotal(filtered[1]) : null;
    final latestDelta = (latestTotal != null && prevTotal != null)
        ? AnalyticsEngine.round1(latestTotal - prevTotal)
        : null;

    return [
      if (hasUtbk && hasTka) ...[
        Row(
          children: ['utbk', 'tka'].map((t) {
            final active = mode == t;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _tryoutMode = t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? palette.brand50 : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: active ? palette.brand200 : StriveColors.line),
                  ),
                  child: Text(
                    t.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? palette.brand700 : StriveColors.inkMuted,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
      ],

      if (latest != null && latestTotal != null) ...[
        StriveCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const StriveIllustration(type: StriveArtType.trophy, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Skor ${mode.toUpperCase()} Terbaru',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          StriveRollingNumber(
                            value: latestTotal,
                            decimals: 1,
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: StriveColors.ink, height: 1.0),
                          ),
                          if (latestDelta != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              latestDelta > 0 ? '+$latestDelta' : '$latestDelta',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: latestDelta >= 0 ? palette.brand600 : StriveColors.redInk,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${latest.platform} · ${DateHelper.formatHuman(latest.date)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                    ),
                  ],
                ),
              ),
              StriveStatusPill(
                label: latestTotal >= targetScore ? 'Tercapai' : 'Target ${targetScore.round()}',
                tone: latestTotal >= targetScore ? 'brand' : 'slate',
                palette: palette,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],

      StriveButton(
        onPressed: () => _openTryoutSheet(mode, hasUtbk, hasTka, palette),
        palette: palette,
        size: StriveButtonSize.lg,
        fullWidth: true,
        child: const Text('+ Catat TryOut'),
      ),
      const SizedBox(height: 18),

      if (filtered.isEmpty)
        StriveEmptyState(
          icon: 'trophy',
          tone: 'brand',
          title: 'Belum ada TryOut ${mode.toUpperCase()}',
          desc: 'Catat hasil TryOut pertamamu untuk memantau progres skor.',
          palette: palette,
        )
      else
        StriveCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(filtered.length, (idx) {
              final item = filtered[idx];
              final total = AnalyticsEngine.tryoutTotal(item) ?? 0.0;
              final prev = idx + 1 < filtered.length ? AnalyticsEngine.tryoutTotal(filtered[idx + 1]) : null;
              final delta = prev != null ? AnalyticsEngine.round1(total - prev) : null;
              final open = _expandedTryouts.contains(item.id);

              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                  InkWell(
                    onTap: () => setState(() {
                      if (open) {
                        _expandedTryouts.remove(item.id);
                      } else {
                        _expandedTryouts.add(item.id);
                      }
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.platform,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateHelper.formatHuman(item.date),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$total',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: total >= targetScore ? palette.brand700 : StriveColors.ink,
                                ),
                              ),
                              if (delta != null)
                                Text(
                                  delta > 0 ? '+$delta' : '$delta',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: delta > 0
                                        ? palette.brand600
                                        : delta < 0
                                            ? StriveColors.redInk
                                            : StriveColors.inkMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: StriveColors.inkLight,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: subs.where((s) => item.scores.containsKey(s.id)).map((s) {
                              final val = item.scores[s.id]!;
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: StriveColors.well,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${s.short} ${val.round()}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () => store.deleteTryout(item.id),
                              child: const Text(
                                'Hapus',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.redInk),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
    ];
  }

  void _openTryoutSheet(String initialMode, bool hasUtbk, bool hasTka, StrivePalette palette) {
    var mode = initialMode;
    final platCtrl = TextEditingController(text: StriveDatasets.platforms.first);
    var dateIso = DateHelper.todayStr();
    final controllers = <String, TextEditingController>{};

    TextEditingController ctrlFor(String id) => controllers.putIfAbsent(id, () => TextEditingController());

    showStriveSheet<void>(
      context: context,
      title: 'Catat TryOut',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final subs = StriveDatasets.subtestsFor(mode, widget.store.profile);
          final parsed = <String, double>{};
          var hasOutOfRange = false;
          for (final s in subs) {
            final v = double.tryParse(ctrlFor(s.id).text.trim());
            if (v != null) {
              if (v < s.min || v > s.max) {
                hasOutOfRange = true;
              }
              parsed[s.id] = v.clamp(s.min, s.max).toDouble();
            }
          }
          final liveAvg = parsed.isEmpty
              ? null
              : AnalyticsEngine.round1(parsed.values.reduce((a, b) => a + b) / parsed.length);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasUtbk && hasTka) ...[
                StriveSegmentTabs(
                  items: const [('utbk', 'UTBK'), ('tka', 'TKA')],
                  value: mode,
                  onChange: (v) => setSheetState(() => mode = v),
                  palette: palette,
                ),
                const SizedBox(height: 14),
              ],
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: StriveDatasets.platforms.take(6).map((p) {
                  final active = platCtrl.text == p;
                  return GestureDetector(
                    onTap: () => setSheetState(() => platCtrl.text = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? palette.brand50 : StriveColors.well,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? palette.brand700 : StriveColors.inkMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              StriveInputField(
                palette: palette,
                placeholder: 'Platform TryOut',
                controller: platCtrl,
                onChanged: (_) => setSheetState(() {}),
              ),
              const SizedBox(height: 12),
              _DatePickerRow(
                label: 'Tanggal',
                dateIso: dateIso,
                onPick: () async {
                  final next = await _pickDate(dateIso);
                  if (next != null) setSheetState(() => dateIso = next);
                },
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    mode == 'tka' ? 'Skor TKA (200 - 800)' : 'Skor Subtes UTBK (maks. 1000)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: StriveColors.ink),
                  ),
                  if (liveAvg != null)
                    StriveStatusPill(label: 'Rata-rata $liveAvg', tone: 'brand', palette: palette),
                ],
              ),
              if (hasOutOfRange) ...[
                const SizedBox(height: 6),
                Text(
                  mode == 'tka'
                      ? 'Skor TKA berada pada rentang 200 - 800 dan otomatis disesuaikan.'
                      : 'Maksimal skor UTBK per subtes adalah 1000.',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.orangeInk),
                ),
              ],
              const SizedBox(height: 10),
              ..._buildTwoColGrid(
                subs.map((s) {
                  return StriveInputField(
                    palette: palette,
                    label: s.short,
                    placeholder: '${s.min} - ${s.max}',
                    controller: ctrlFor(s.id),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setSheetState(() {}),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              StriveButton(
                onPressed: parsed.isEmpty
                    ? null
                    : () {
                        widget.store.addTryout(
                          track: mode,
                          platform: platCtrl.text.trim().isEmpty ? 'TO Mandiri' : platCtrl.text.trim(),
                          date: dateIso,
                          scores: parsed,
                        );
                        Navigator.of(ctx).pop();
                      },
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan TryOut'),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================================================================
  // 2. SKD & PSIKO
  // =========================================================================
  List<Widget> _buildSkdPsikoSection(StrivePalette palette) {
    final store = widget.store;
    final skdTarget = AnalyticsEngine.targets(store.profile)['skd']!.round();
    final skdList = store.tryouts.where((t) => t.track == 'skd').toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final psiList = List<PsikotesRecord>.from(store.psikotes)..sort((a, b) => b.date.compareTo(a.date));

    final latestSkd = skdList.isNotEmpty ? skdList.first : null;
    final latestCheck = latestSkd != null ? AnalyticsEngine.skdCheck(latestSkd.scores, skdTarget) : null;

    return [
      // Clean Drill Pauli 60 Detik tap card
      StriveCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showPauliDrillModal(context, store),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                const StriveIllustration(type: StriveArtType.brain, size: 44),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Drill Pauli 60 Detik',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Latihan kecermatan',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 20, color: StriveColors.inkLight),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),

      // Latest SKD Card
      if (latestSkd != null && latestCheck != null) ...[
        StriveCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const StriveIllustration(type: StriveArtType.shield, size: 44),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SKD Terbaru',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${latestCheck.total} / 550',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: StriveColors.ink, height: 1.05),
                          ),
                        ],
                      ),
                    ],
                  ),
                  StriveStatusPill(
                    label: latestCheck.allPass ? 'Lulus PG' : 'Belum PG',
                    tone: latestCheck.allPass ? 'brand' : 'red',
                    palette: palette,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: latestCheck.items.map((sub) {
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: sub == latestCheck.items.last ? 0 : 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sub.pass ? StriveColors.well : StriveColors.redSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            sub.id,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${sub.score}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: sub.pass ? StriveColors.ink : StriveColors.redInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],

      // Action Buttons Row
      Row(
        children: [
          Expanded(
            child: StriveButton(
              onPressed: () => _openSkdSheet(skdTarget, palette),
              palette: palette,
              fullWidth: true,
              child: const Text('+ Catat SKD'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StriveButton(
              onPressed: () => _openPsiSheet(palette),
              palette: palette,
              variant: StriveButtonVariant.soft,
              fullWidth: true,
              child: const Text('+ Catat Psiko'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),

      // Pauli Stability Mini LineChart
      if (psiList.isNotEmpty && psiList.first.columns.length >= 3) ...[
        _buildPauliMiniChart(psiList.first, palette),
        const SizedBox(height: 18),
      ],

      // SKD History List
      if (skdList.isNotEmpty) ...[
        const Text(
          'Riwayat SKD',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
        ),
        const SizedBox(height: 10),
        StriveCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(skdList.length, (idx) {
              final item = skdList[idx];
              final c = AnalyticsEngine.skdCheck(item.scores, skdTarget);
              final open = _expandedSkd.contains(item.id);
              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                  InkWell(
                    onTap: () => setState(() {
                      if (open) {
                        _expandedSkd.remove(item.id);
                      } else {
                        _expandedSkd.add(item.id);
                      }
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.platform,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateHelper.formatHuman(item.date),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${c.total}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: StriveColors.ink),
                          ),
                          const SizedBox(width: 8),
                          StriveStatusPill(
                            label: c.allPass ? 'Lulus' : 'Belum',
                            tone: c.allPass ? 'brand' : 'red',
                            palette: palette,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.items.map((s) => '${s.id} ${s.score}').join(' · '),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => store.deleteTryout(item.id),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.redInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 18),
      ],

      // Psikotes History List
      if (psiList.isNotEmpty) ...[
        const Text(
          'Riwayat Psikotes',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
        ),
        const SizedBox(height: 10),
        StriveCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(psiList.length, (idx) {
              final item = psiList[idx];
              final sum = AnalyticsEngine.psikotesSummary(item);
              final open = _expandedPsi.contains(item.id);
              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                  InkWell(
                    onTap: () => setState(() {
                      if (open) {
                        _expandedPsi.remove(item.id);
                      } else {
                        _expandedPsi.add(item.id);
                      }
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.platform,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateHelper.formatHuman(item.date),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          StriveStatusPill(
                            label: '${sum.overall}',
                            tone: sum.pass ? 'brand' : 'amber',
                            palette: palette,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Cerdas ${sum.kecerdasan} · Pribadi ${sum.kepribadian.round()} · Cermat ${sum.kecermatan}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => store.deletePsikotes(item.id),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.redInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ] else if (skdList.isEmpty)
        StriveEmptyState(
          icon: 'shield',
          tone: 'brand',
          title: 'Belum ada data SKD & Psiko',
          desc: 'Catat hasil simulasi SKD atau mulai Drill Pauli di atas.',
          palette: palette,
        ),
    ];
  }

  Widget _buildPauliMiniChart(PsikotesRecord latest, StrivePalette palette) {
    final sum = AnalyticsEngine.psikotesSummary(latest);
    final cols = latest.columns;
    final spots = List.generate(cols.length, (i) => FlSpot(i.toDouble(), cols[i].toDouble()));
    final maxV = cols.fold<int>(20, (m, v) => math.max(m, v)).toDouble() + 5;

    return StriveCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Stabilitas Pauli',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              Text(
                '${sum.stability}% · Akurasi ${sum.accuracy.round()}%',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (cols.length - 1).toDouble(),
                minY: 0,
                maxY: maxV,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: StriveColors.line, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        space: 4,
                        child: Text(
                          v.round().toString(),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: StriveColors.inkLight),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 22,
                      getTitlesWidget: (v, meta) {
                        final i = v.round();
                        if ((v - i).abs() > 0.05 || i < 0 || i >= cols.length) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          space: 4,
                          child: Text(
                            'K${i + 1}',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: palette.brand500,
                    barWidth: 2.6,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          palette.brand500.withValues(alpha: 0.20),
                          palette.brand50.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4,
                        color: palette.brand500,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSkdSheet(int skdTarget, StrivePalette palette) {
    final platCtrl = TextEditingController(text: StriveDatasets.skdPlatforms.first);
    var dateIso = DateHelper.todayStr();
    final twkCtrl = TextEditingController();
    final tiuCtrl = TextEditingController();
    final tkpCtrl = TextEditingController();

    showStriveSheet<void>(
      context: context,
      title: 'Catat SKD CAT',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final hasInput = twkCtrl.text.isNotEmpty || tiuCtrl.text.isNotEmpty || tkpCtrl.text.isNotEmpty;
          final live = hasInput
              ? AnalyticsEngine.skdCheck({
                  'TWK': (double.tryParse(twkCtrl.text) ?? 0).clamp(0, 150),
                  'TIU': (double.tryParse(tiuCtrl.text) ?? 0).clamp(0, 175),
                  'TKP': (double.tryParse(tkpCtrl.text) ?? 0).clamp(0, 225),
                }, skdTarget)
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StriveInputField(palette: palette, label: 'Platform', controller: platCtrl),
              const SizedBox(height: 12),
              _DatePickerRow(
                label: 'Tanggal',
                dateIso: dateIso,
                onPick: () async {
                  final next = await _pickDate(dateIso);
                  if (next != null) setSheetState(() => dateIso = next);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StriveInputField(
                      palette: palette,
                      label: 'TWK (PG 65)',
                      placeholder: '0-150',
                      controller: twkCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StriveInputField(
                      palette: palette,
                      label: 'TIU (PG 80)',
                      placeholder: '0-175',
                      controller: tiuCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StriveInputField(
                      palette: palette,
                      label: 'TKP (PG 166)',
                      placeholder: '0-225',
                      controller: tkpCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ),
                ],
              ),
              if (live != null) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total ${live.total} / 550',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                    ),
                    StriveStatusPill(
                      label: live.allPass ? 'Lulus PG' : 'Belum PG',
                      tone: live.allPass ? 'brand' : 'red',
                      palette: palette,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              StriveButton(
                onPressed: live == null
                    ? null
                    : () {
                        widget.store.addTryout(
                          track: 'skd',
                          platform: platCtrl.text.trim().isEmpty ? 'Simulasi CAT BKN' : platCtrl.text.trim(),
                          date: dateIso,
                          scores: {
                            'TWK': (double.tryParse(twkCtrl.text) ?? 0).clamp(0, 150),
                            'TIU': (double.tryParse(tiuCtrl.text) ?? 0).clamp(0, 175),
                            'TKP': (double.tryParse(tkpCtrl.text) ?? 0).clamp(0, 225),
                          },
                        );
                        Navigator.of(ctx).pop();
                      },
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan SKD'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPsiSheet(StrivePalette palette) {
    final platCtrl = TextEditingController(text: 'Simulasi Mandiri');
    var dateIso = DateHelper.todayStr();
    final logCtrl = TextEditingController(text: '75');
    final verCtrl = TextEditingController(text: '78');
    final numCtrl = TextEditingController(text: '72');
    final kepCtrl = TextEditingController(text: '80');
    final accCtrl = TextEditingController(text: '90');
    final colsCtrl = TextEditingController(text: '20, 21, 20, 19, 20, 19');

    showStriveSheet<void>(
      context: context,
      title: 'Catat Psikotes',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StriveInputField(palette: palette, label: 'Sumber', controller: platCtrl),
              const SizedBox(height: 12),
              _DatePickerRow(
                label: 'Tanggal',
                dateIso: dateIso,
                onPick: () async {
                  final next = await _pickDate(dateIso);
                  if (next != null) setSheetState(() => dateIso = next);
                },
              ),
              const SizedBox(height: 12),
              ..._buildTwoColGrid([
                StriveInputField(palette: palette, label: 'Logika', controller: logCtrl, keyboardType: TextInputType.number),
                StriveInputField(palette: palette, label: 'Verbal', controller: verCtrl, keyboardType: TextInputType.number),
                StriveInputField(palette: palette, label: 'Numerik', controller: numCtrl, keyboardType: TextInputType.number),
                StriveInputField(palette: palette, label: 'Kepribadian', controller: kepCtrl, keyboardType: TextInputType.number),
              ]),
              StriveInputField(palette: palette, label: 'Akurasi (%)', controller: accCtrl, keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              StriveInputField(palette: palette, label: 'Kolom Pauli (pisahkan koma)', controller: colsCtrl),
              const SizedBox(height: 18),
              StriveButton(
                onPressed: () {
                  final cols = colsCtrl.text
                      .split(RegExp(r'[,\s]+'))
                      .map((e) => int.tryParse(e))
                      .where((n) => n != null && n > 0)
                      .cast<int>()
                      .take(12)
                      .toList();
                  final speed = cols.isNotEmpty
                      ? AnalyticsEngine.round1(cols.reduce((a, b) => a + b) / cols.length) ?? 18.0
                      : 18.0;
                  widget.store.addPsikotes(
                    PsikotesRecord(
                      id: '${DateTime.now().microsecondsSinceEpoch}',
                      date: dateIso,
                      platform: platCtrl.text.trim().isEmpty ? 'Simulasi Mandiri' : platCtrl.text.trim(),
                      logika: (double.tryParse(logCtrl.text) ?? 75).clamp(0, 100),
                      verbal: (double.tryParse(verCtrl.text) ?? 75).clamp(0, 100),
                      numerik: (double.tryParse(numCtrl.text) ?? 75).clamp(0, 100),
                      kepribadian: (double.tryParse(kepCtrl.text) ?? 80).clamp(0, 100),
                      accuracy: (double.tryParse(accCtrl.text) ?? 90).clamp(0, 100),
                      speed: speed,
                      columns: cols.isNotEmpty ? cols : [speed.round(), speed.round(), speed.round(), speed.round()],
                    ),
                  );
                  Navigator.of(ctx).pop();
                },
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan Psikotes'),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================================================================
  // 3. SAMAPTA & BMI
  // =========================================================================
  List<Widget> _buildSamaptaSection(StrivePalette palette) {
    final store = widget.store;
    final gender = store.profile?.gender == 'wanita' ? 'wanita' : 'pria';
    final sorted = List<SamaptaRecord>.from(store.samapta)..sort((a, b) => b.date.compareTo(a.date));
    final latest = sorted.isNotEmpty ? sorted.first : null;
    final diag = latest != null ? SamaptaEngine.prescribe(latest, gender) : null;

    String zoneShort(String key) => key == 'hijau' ? 'Hijau' : (key == 'kuning' ? 'Kuning' : 'Merah');
    String zoneTone(String key) => key == 'hijau' ? 'brand' : (key == 'kuning' ? 'amber' : 'red');

    return [
      StriveSegmentTabs(
        items: const [('score', 'Skor & Coach'), ('health', 'BMI & Sehat')],
        value: _samView,
        onChange: (v) => setState(() => _samView = v),
        palette: palette,
      ),
      const SizedBox(height: 16),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _samView == 'health'
            ? Column(
                key: const ValueKey('sam-health'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _buildHealthBmiSection(gender, palette),
              )
            : Column(
                key: const ValueKey('sam-score'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (latest != null && diag != null) ...[
                    StriveCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const StriveMascot(mood: 'coach', size: 50, animated: true),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Nilai Akhir',
                                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${diag.result.finalScore ?? '-'}',
                                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: StriveColors.ink, height: 1.0),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              StriveStatusPill(
                                label: diag.result.pass ? 'Lulus' : 'Belum',
                                tone: diag.result.pass ? 'brand' : 'red',
                                palette: palette,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _MiniMetric(label: 'Samapta A', value: '${diag.result.scoreA ?? '-'}'),
                              const SizedBox(width: 10),
                              _MiniMetric(label: 'Samapta B', value: '${diag.result.scoreB ?? '-'}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  StriveButton(
                    onPressed: () => _openSamaptaSheet(gender, palette),
                    palette: palette,
                    size: StriveButtonSize.lg,
                    fullWidth: true,
                    child: const Text('+ Catat Samapta'),
                  ),
                  const SizedBox(height: 18),

                  if (latest == null || diag == null)
                    StriveEmptyState(
                      icon: 'dumbbell',
                      tone: 'brand',
                      title: 'Belum ada tes Samapta',
                      desc: 'Catat hasil latihan fisikmu untuk skor otomatis dan saran AI Coach.',
                      palette: palette,
                    )
                  else ...[
                    // Clean Expandable AI Coach List
                    const Text(
                      'AI Coach',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
                    ),
                    const SizedBox(height: 10),
                    StriveCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: List.generate(diag.cards.length, (idx) {
                          final c = diag.cards[idx];
                          final open = _expandedCoach.contains(c.id);
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                              InkWell(
                                onTap: () => setState(() {
                                  if (open) {
                                    _expandedCoach.remove(c.id);
                                  } else {
                                    _expandedCoach.add(c.id);
                                  }
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                        ),
                                      ),
                                      Text(
                                        '${c.score}',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                      ),
                                      const SizedBox(width: 8),
                                      StriveStatusPill(
                                        label: zoneShort(c.zone.key),
                                        tone: zoneTone(c.zone.key),
                                        palette: palette,
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: StriveColors.inkLight,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (open)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.weeks > 0
                                            ? 'Saat ini ${SamaptaEngine.formatRaw(c.id, c.raw)} · Target ${SamaptaEngine.formatRaw(c.id, c.safe)} (~${c.weeks} mgg)'
                                            : 'Saat ini ${SamaptaEngine.formatRaw(c.id, c.raw)} · Sudah melewati target aman',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                                      ),
                                      const SizedBox(height: 8),
                                      ...c.drills.map((d) => Padding(
                                            padding: const EdgeInsets.only(bottom: 5),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 5),
                                                  child: Container(
                                                    width: 5,
                                                    height: 5,
                                                    decoration: BoxDecoration(color: palette.brand500, shape: BoxShape.circle),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    d,
                                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: StriveColors.ink, height: 1.4),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Expandable Jadwal 7 Hari
                    StriveCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => setState(() => _showPlan = !_showPlan),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Jadwal 7 Hari',
                                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                    ),
                                  ),
                                  Icon(
                                    _showPlan ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                    size: 20,
                                    color: StriveColors.inkMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showPlan) ...[
                            const Divider(height: 1, color: StriveColors.line),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                children: diag.plan.asMap().entries.map((entry) {
                                  final p = entry.value;
                                  return Padding(
                                    padding: EdgeInsets.only(bottom: entry.key < diag.plan.length - 1 ? 10 : 0),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 34,
                                          child: Text(
                                            p.day,
                                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.brand700),
                                          ),
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.focus,
                                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                              ),
                                              Text(
                                                p.detail,
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Progression LineChart
                    if (sorted.length >= 2) ...[
                      _buildSamaptaChart(sorted, gender, palette),
                      const SizedBox(height: 16),
                    ],

                    // History List
                    const Text(
                      'Riwayat Samapta',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
                    ),
                    const SizedBox(height: 10),
                    StriveCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: List.generate(sorted.length, (idx) {
                          final item = sorted[idx];
                          final res = SamaptaEngine.compute(item, gender);
                          final open = _expandedSam.contains(item.id);
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                              InkWell(
                                onTap: () => setState(() {
                                  if (open) {
                                    _expandedSam.remove(item.id);
                                  } else {
                                    _expandedSam.add(item.id);
                                  }
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          DateHelper.formatHuman(item.date),
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                        ),
                                      ),
                                      Text(
                                        '${res.finalScore ?? '-'}',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
                                      ),
                                      const SizedBox(width: 8),
                                      StriveStatusPill(
                                        label: res.pass ? 'Lulus' : 'Belum',
                                        tone: res.pass ? 'brand' : 'red',
                                        palette: palette,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (open)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          'Lari ${item.lari.round()}m',
                                          '${gender == 'wanita' ? 'Chin' : 'Pull'} ${item.pullup.round()}x',
                                          'Sit-up ${item.situp.round()}x',
                                          'Push-up ${item.pushup.round()}x',
                                          'Shuttle ${item.shuttle}d',
                                          'Renang ${item.renang != null ? '${item.renang}d' : item.renangStatus}',
                                        ].map((txt) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: StriveColors.well,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              txt,
                                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                      const SizedBox(height: 10),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: GestureDetector(
                                          onTap: () => store.deleteSamapta(item.id),
                                          child: const Text(
                                            'Hapus',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.redInk),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    ];
  }

  Widget _buildSamaptaChart(List<SamaptaRecord> descList, String gender, StrivePalette palette) {
    final asc = descList.reversed.toList();
    final spots = <FlSpot>[];
    for (var i = 0; i < asc.length; i++) {
      final sc = SamaptaEngine.compute(asc[i], gender).finalScore;
      if (sc != null) spots.add(FlSpot(i.toDouble(), sc));
    }

    return StriveCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progres Samapta',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
              ),
              Text(
                'Batas 65',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (asc.length - 1).toDouble(),
                minY: 0,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: StriveColors.line, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: SamaptaEngine.passScore.toDouble(),
                      color: StriveColors.inkLight,
                      strokeWidth: 1.4,
                      dashArray: [5, 5],
                    ),
                  ],
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        space: 4,
                        child: Text(
                          v.round().toString(),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: StriveColors.inkLight),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 22,
                      getTitlesWidget: (v, meta) {
                        final i = v.round();
                        if ((v - i).abs() > 0.05 || i < 0 || i >= asc.length) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          space: 4,
                          child: Text(
                            DateHelper.formatHuman(asc[i].date, withYear: false),
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: spots.length > 2,
                    preventCurveOverShooting: true,
                    color: palette.brand500,
                    barWidth: 2.8,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          palette.brand500.withValues(alpha: 0.20),
                          palette.brand50.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4.5,
                        color: palette.brand500,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSamaptaSheet(String gender, StrivePalette palette) {
    var dateIso = DateHelper.todayStr();
    final lariCtrl = TextEditingController(text: gender == 'wanita' ? '2000' : '2400');
    final pullCtrl = TextEditingController(text: gender == 'wanita' ? '35' : '8');
    final sitCtrl = TextEditingController(text: '30');
    final pushCtrl = TextEditingController(text: '30');
    final shutCtrl = TextEditingController(text: gender == 'wanita' ? '19.0' : '17.8');
    final renCtrl = TextEditingController();
    var renStatus = 'lulus';
    final noteCtrl = TextEditingController();

    showStriveSheet<void>(
      context: context,
      title: 'Catat Samapta',
      subtitle: 'Standar ${gender == 'wanita' ? 'Wanita' : 'Pria'}',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final draft = SamaptaRecord(
            id: 'preview',
            date: dateIso,
            gender: gender,
            lari: double.tryParse(lariCtrl.text) ?? 0,
            pullup: double.tryParse(pullCtrl.text) ?? 0,
            situp: double.tryParse(sitCtrl.text) ?? 0,
            pushup: double.tryParse(pushCtrl.text) ?? 0,
            shuttle: double.tryParse(shutCtrl.text) ?? 20,
            renang: renCtrl.text.trim().isEmpty ? null : double.tryParse(renCtrl.text),
            renangStatus: renStatus,
            note: noteCtrl.text.trim(),
          );
          final live = SamaptaEngine.compute(draft, gender);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: live.pass ? palette.brand50 : StriveColors.redSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nilai Akhir',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                        ),
                        Text(
                          '${live.finalScore ?? '-'} / 100',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: StriveColors.ink),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'A: ${live.scoreA ?? '-'} · B: ${live.scoreB ?? '-'}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                        ),
                        const SizedBox(height: 4),
                        StriveStatusPill(
                          label: live.pass ? 'Lulus' : 'Di bawah 65',
                          tone: live.pass ? 'brand' : 'red',
                          palette: palette,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _DatePickerRow(
                label: 'Tanggal',
                dateIso: dateIso,
                onPick: () async {
                  final next = await _pickDate(dateIso);
                  if (next != null) setSheetState(() => dateIso = next);
                },
              ),
              const SizedBox(height: 12),
              ..._buildTwoColGrid([
                StriveInputField(
                  palette: palette,
                  label: 'Lari 12m (m) · ${live.items['lari']?.score ?? '-'}',
                  controller: lariCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setSheetState(() {}),
                ),
                StriveInputField(
                  palette: palette,
                  label: '${gender == 'wanita' ? 'Chinning' : 'Pull-up'} · ${live.items['pullup']?.score ?? '-'}',
                  controller: pullCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setSheetState(() {}),
                ),
                StriveInputField(
                  palette: palette,
                  label: 'Sit-up · ${live.items['situp']?.score ?? '-'}',
                  controller: sitCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setSheetState(() {}),
                ),
                StriveInputField(
                  palette: palette,
                  label: 'Push-up · ${live.items['pushup']?.score ?? '-'}',
                  controller: pushCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setSheetState(() {}),
                ),
                StriveInputField(
                  palette: palette,
                  label: 'Shuttle (dtk) · ${live.items['shuttle']?.score ?? '-'}',
                  controller: shutCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setSheetState(() {}),
                ),
                StriveInputField(
                  palette: palette,
                  label: 'Renang 25m (dtk)',
                  placeholder: 'Opsional',
                  controller: renCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setSheetState(() {}),
                ),
              ]),
              const SizedBox(height: 4),
              StriveSegmentTabs(
                items: const [('lulus', 'Renang Lulus'), ('belum', 'Belum Lulus')],
                value: renStatus,
                onChange: (v) => setSheetState(() => renStatus = v),
                palette: palette,
              ),
              const SizedBox(height: 12),
              StriveInputField(
                palette: palette,
                label: 'Catatan (Opsional)',
                placeholder: 'Kondisi lapangan atau cuaca',
                controller: noteCtrl,
              ),
              const SizedBox(height: 18),
              StriveButton(
                onPressed: () {
                  widget.store.addSamapta(
                    SamaptaRecord(
                      id: '${DateTime.now().microsecondsSinceEpoch}',
                      date: dateIso,
                      gender: gender,
                      lari: double.tryParse(lariCtrl.text) ?? 0,
                      pullup: double.tryParse(pullCtrl.text) ?? 0,
                      situp: double.tryParse(sitCtrl.text) ?? 0,
                      pushup: double.tryParse(pushCtrl.text) ?? 0,
                      shuttle: double.tryParse(shutCtrl.text) ?? 20,
                      renang: renCtrl.text.trim().isEmpty ? null : double.tryParse(renCtrl.text),
                      renangStatus: renStatus,
                      note: noteCtrl.text.trim(),
                    ),
                  );
                  Navigator.of(ctx).pop();
                },
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan Samapta'),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildHealthBmiSection(String gender, StrivePalette palette) {
    final store = widget.store;
    final health = store.health;
    final minHeight = gender == 'wanita' ? 155 : 165;
    final h = double.tryParse(health.heightCm) ?? 0;
    final w = double.tryParse(health.weightKg) ?? 0;
    final bmi = (h >= 100 && w >= 25) ? AnalyticsEngine.round1(w / math.pow(h / 100, 2)) : null;

    var bmiLabel = 'Isi data';
    var bmiTone = 'slate';
    if (bmi != null) {
      if (bmi < 18.5) {
        bmiLabel = 'Kurus ($bmi)';
        bmiTone = 'amber';
      } else if (bmi <= 24.9) {
        bmiLabel = 'Ideal ($bmi)';
        bmiTone = 'brand';
      } else {
        bmiLabel = 'Berlebih ($bmi)';
        bmiTone = 'red';
      }
    }

    final idealMin = h >= 100 ? (18.5 * math.pow(h / 100, 2)).round() : null;
    final idealMax = h >= 100 ? (24.5 * math.pow(h / 100, 2)).round() : null;
    final heightPass = h >= minHeight;

    final checks = health.checks;
    final doneCount = StriveDatasets.healthChecklist.where((c) => checks[c.id] == true).length;

    return [
      StriveCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'BMI & Postur',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
                ),
                StriveStatusPill(label: bmiLabel, tone: bmiTone, palette: palette),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StriveInputField(
                    palette: palette,
                    label: 'Tinggi (cm)',
                    placeholder: '170',
                    controller: _heightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => store.updateHealth(heightCm: v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StriveInputField(
                    palette: palette,
                    label: 'Berat (kg)',
                    placeholder: '63',
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => store.updateHealth(weightKg: v),
                  ),
                ),
              ],
            ),
            if (bmi != null) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Berat ideal: $idealMin - $idealMax kg',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                  ),
                  Text(
                    heightPass ? 'Tinggi aman' : 'Min. $minHeight cm',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: heightPass ? palette.brand600 : StriveColors.orangeInk,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      StriveCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Checklist Kesehatan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: StriveColors.ink),
                  ),
                  Text(
                    '$doneCount/${StriveDatasets.healthChecklist.length}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                  ),
                ],
              ),
            ),
            ...StriveDatasets.healthChecklist.map((item) {
              final done = checks[item.id] == true;
              return Column(
                children: [
                  const Divider(height: 1, color: StriveColors.line),
                  InkWell(
                    onTap: () => store.toggleHealthCheck(item.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: done ? palette.brand500 : Colors.white,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: done ? palette.brand500 : const Color(0xFFD1D5DB),
                                width: 1.5,
                              ),
                            ),
                            child: done ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: done ? StriveColors.inkMuted : StriveColors.ink,
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildTwoColGrid(List<Widget> children) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox.shrink()),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}

class _DatePickerRow extends StatelessWidget {
  final String label;
  final String dateIso;
  final VoidCallback onPick;

  const _DatePickerRow({required this.label, required this.dateIso, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onPick,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: StriveColors.well,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateHelper.formatHuman(dateIso),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                ),
                const Icon(Icons.calendar_today_rounded, size: 16, color: StriveColors.inkMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: StriveColors.well,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: StriveColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
