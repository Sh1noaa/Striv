import 'package:flutter/material.dart';
import '../data/strive_datasets.dart';
import '../models/strive_models.dart';
import '../services/analytics_engine.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

/// Opens the offline Smart Prodi & Kedinasan Recommender powered by
/// 177 universities (8.528 majors) and 119 Sekolah Kedinasan/PTKL (651 majors).
Future<void> showProdiRecommenderModal(
  BuildContext context,
  StriveStore store, {
  String initialMode = 'ptn', // 'ptn' | 'kedinasan'
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ProdiRecommenderSheet(
      store: store,
      initialMode: initialMode,
    ),
  );
}

class _PtnMatch {
  final PtnUniversityItem univ;
  final PtnMajorItem major;
  final int delta; // simScore - targetScore (>= 0 means safe)

  const _PtnMatch(this.univ, this.major, this.delta);
}

class _KedMatch {
  final KedinasanItem inst;
  final KedinasanMajorItem major;
  final int delta; // simSkd - major.skdTarget

  const _KedMatch(this.inst, this.major, this.delta);
}

class _ProdiRecommenderSheet extends StatefulWidget {
  final StriveStore store;
  final String initialMode;

  const _ProdiRecommenderSheet({
    required this.store,
    required this.initialMode,
  });

  @override
  State<_ProdiRecommenderSheet> createState() => _ProdiRecommenderSheetState();
}

class _ProdiRecommenderSheetState extends State<_ProdiRecommenderSheet> {
  static const List<String> _kRegions = [
    'Semua',
    'Jawa',
    'Sumatera',
    'Kalimantan',
    'Sulawesi',
    'Bali & Nusra',
    'Maluku & Papua',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  late String _mode; // 'ptn' | 'kedinasan'
  String _bucket = 'safe'; // 'safe' | 'close' | 'dream'
  String _rumpun = 'Semua'; // 'Semua' | 'Saintek' | 'Soshum'
  String _region = 'Semua';
  String _query = '';

  double _simUtbk = 650;
  double _simSkd = 415;
  int? _realUtbkAvg;
  int? _realSkdAvg;

  List<PtnUniversityItem> _universities = const [];
  List<KedinasanItem> _kedinasan = const [];
  bool _loading = true;
  int _visibleLimit = 40;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final boss = AnalyticsEngine.bossStats(
      profile: widget.store.profile,
      tryouts: widget.store.tryouts,
      samapta: widget.store.samapta,
    );
    if (boss.utbk.avg != null) {
      _realUtbkAvg = boss.utbk.avg!.round();
      _simUtbk = _realUtbkAvg!.toDouble().clamp(480, 760);
    }
    if (boss.skd.avg != null) {
      _realSkdAvg = boss.skd.avg!.round();
      _simSkd = _realSkdAvg!.toDouble().clamp(350, 500);
    }
    _loadAll();
  }

  Future<void> _loadAll() async {
    final u = await StriveDatasets.loadUniversities();
    final k = await StriveDatasets.loadKedinasan();
    if (!mounted) return;
    setState(() {
      _universities = u;
      _kedinasan = k;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  ({List<_PtnMatch> safe, List<_PtnMatch> close, List<_PtnMatch> dream})
      _computePtnBuckets() {
    final sim = _simUtbk.round();
    final rawQ = _query.trim().toLowerCase();
    final tokens = rawQ.isEmpty
        ? const <String>[]
        : rawQ.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final safe = <_PtnMatch>[];
    final close = <_PtnMatch>[];
    final dream = <_PtnMatch>[];

    for (final u in _universities) {
      if (_region != 'Semua' && u.region != _region) continue;
      final remaining = tokens.isEmpty
          ? const <String>[]
          : tokens.where((tok) => !u.searchText.contains(tok)).toList();

      for (final m in u.majors) {
        if (_rumpun != 'Semua' &&
            m.category.toLowerCase() != _rumpun.toLowerCase()) {
          continue;
        }
        if (remaining.isNotEmpty) {
          var ok = true;
          for (final tok in remaining) {
            if (!m.searchText.contains(tok)) {
              ok = false;
              break;
            }
          }
          if (!ok) continue;
        }

        final delta = sim - m.targetScore;
        if (delta >= 0) {
          safe.add(_PtnMatch(u, m, delta));
        } else if (delta >= -25) {
          close.add(_PtnMatch(u, m, delta));
        } else if (delta >= -60) {
          dream.add(_PtnMatch(u, m, delta));
        }
      }
    }

    // Sort highest score / closest match first
    safe.sort((a, b) => b.major.targetScore.compareTo(a.major.targetScore));
    close.sort((a, b) => b.delta.compareTo(a.delta));
    dream.sort((a, b) => b.delta.compareTo(a.delta));
    return (safe: safe, close: close, dream: dream);
  }

  ({List<_KedMatch> safe, List<_KedMatch> close, List<_KedMatch> dream})
      _computeKedBuckets() {
    final sim = _simSkd.round();
    final rawQ = _query.trim().toLowerCase();
    final tokens = rawQ.isEmpty
        ? const <String>[]
        : rawQ.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final safe = <_KedMatch>[];
    final close = <_KedMatch>[];
    final dream = <_KedMatch>[];

    for (final k in _kedinasan) {
      final kSearch = k.effectiveSearch;
      final remaining = tokens.isEmpty
          ? const <String>[]
          : tokens.where((tok) => !kSearch.contains(tok)).toList();

      for (final m in k.majors) {
        if (remaining.isNotEmpty) {
          var ok = true;
          for (final tok in remaining) {
            if (!m.searchText.contains(tok)) {
              ok = false;
              break;
            }
          }
          if (!ok) continue;
        }
        final delta = sim - m.skdTarget;
        if (delta >= 0) {
          safe.add(_KedMatch(k, m, delta));
        } else if (delta >= -20) {
          close.add(_KedMatch(k, m, delta));
        } else if (delta >= -45) {
          dream.add(_KedMatch(k, m, delta));
        }
      }
    }

    safe.sort((a, b) => b.major.skdTarget.compareTo(a.major.skdTarget));
    close.sort((a, b) => b.delta.compareTo(a.delta));
    dream.sort((a, b) => b.delta.compareTo(a.delta));
    return (safe: safe, close: close, dream: dream);
  }

  Future<void> _applyPtn(_PtnMatch match) async {
    final palette = widget.store.palette;
    final slot = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          '${match.univ.shortName} · ${match.major.name}',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Skor aman ${match.major.targetScore} (${match.major.degree} · ${match.major.category}). Simpan sebagai target pilihan ke berapa?',
          style: const TextStyle(fontSize: 13, color: StriveColors.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(2),
            child: Text(
              'Pilihan 2',
              style: TextStyle(color: palette.brand600, fontWeight: FontWeight.w700),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: palette.ctaDark),
            onPressed: () => Navigator.of(ctx).pop(1),
            child: const Text('Pilihan 1'),
          ),
        ],
      ),
    );
    if (slot == null || !mounted) return;
    widget.store.applyRecommendedPtn(
      PtnTarget(
        univId: match.univ.id,
        univName: match.univ.name,
        majorId: match.major.id,
        majorName: match.major.name,
        targetScore: match.major.targetScore,
      ),
      slot: slot,
    );
    Navigator.of(context).pop();
  }

  void _applyKed(_KedMatch match) {
    widget.store.applyRecommendedKedinasan(
      KedinasanTarget(
        id: match.major.id,
        name: '${match.inst.short} - ${match.major.name}',
        skdTarget: match.major.skdTarget,
        samaptaMin: match.major.samaptaMin,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.store.palette;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final ptnRes = _mode == 'ptn' ? _computePtnBuckets() : null;
    final kedRes = _mode == 'kedinasan' ? _computeKedBuckets() : null;

    final safeCount = _mode == 'ptn' ? ptnRes!.safe.length : kedRes!.safe.length;
    final closeCount = _mode == 'ptn' ? ptnRes!.close.length : kedRes!.close.length;
    final dreamCount = _mode == 'ptn' ? ptnRes!.dream.length : kedRes!.dream.length;

    final activeListLen = _bucket == 'safe'
        ? safeCount
        : (_bucket == 'close' ? closeCount : dreamCount);
    final shownCount = activeListLen > _visibleLimit ? _visibleLimit : activeListLen;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: maxH,
        decoration: const BoxDecoration(
          color: StriveColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // Header
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rekomendasi Prodi Otomatis',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: StriveColors.ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _mode == 'ptn'
                                ? 'Analisis instan dari 8.528 prodi di 177 kampus Indonesia'
                                : 'Analisis instan dari 651 prodi di 119 sekolah kedinasan & PTKL',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: StriveColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StriveBouncyTap(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: StriveColors.cardSoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: StriveColors.line),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 19,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: StriveColors.line),

              // Controls panel
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StriveSegmentTabs(
                      palette: palette,
                      value: _mode,
                      items: const [
                        ('ptn', 'PTN / Kampus (UTBK)'),
                        ('kedinasan', 'Kedinasan (SKD)'),
                      ],
                      onChange: (v) => setState(() {
                        _mode = v;
                        _visibleLimit = 40;
                      }),
                    ),
                    const SizedBox(height: 10),
                    // Interactive score simulator slider
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      decoration: BoxDecoration(
                        color: palette.brand50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.brand100),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _mode == 'ptn'
                                      ? (_realUtbkAvg != null
                                          ? 'Simulasi Skor UTBK (TO-mu: $_realUtbkAvg)'
                                          : 'Simulasi Skor UTBK')
                                      : (_realSkdAvg != null
                                          ? 'Simulasi Skor SKD (TO-mu: $_realSkdAvg)'
                                          : 'Simulasi Skor SKD'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.brand700,
                                  ),
                                ),
                              ),
                              Text(
                                _mode == 'ptn'
                                    ? '${_simUtbk.round()}'
                                    : '${_simSkd.round()}',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: palette.brand700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 8,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 16,
                              ),
                              activeTrackColor: palette.brand500,
                              inactiveTrackColor: palette.brand200,
                              thumbColor: palette.ctaDark,
                            ),
                            child: Slider(
                              value: _mode == 'ptn' ? _simUtbk : _simSkd,
                              min: _mode == 'ptn' ? 480 : 350,
                              max: _mode == 'ptn' ? 760 : 500,
                              divisions: _mode == 'ptn' ? 56 : 30,
                              onChanged: (v) => setState(() {
                                if (_mode == 'ptn') {
                                  _simUtbk = v;
                                } else {
                                  _simSkd = v;
                                }
                                _visibleLimit = 40;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // 3 Bucket selector cards
                    Row(
                      children: [
                        _BucketPill(
                          label: 'Sudah Aman',
                          count: safeCount,
                          active: _bucket == 'safe',
                          activeColor: StriveColors.emerald,
                          onTap: () => setState(() {
                            _bucket = 'safe';
                            _visibleLimit = 40;
                          }),
                        ),
                        const SizedBox(width: 7),
                        _BucketPill(
                          label: 'Hampir Tembus',
                          count: closeCount,
                          active: _bucket == 'close',
                          activeColor: StriveColors.orange,
                          onTap: () => setState(() {
                            _bucket = 'close';
                            _visibleLimit = 40;
                          }),
                        ),
                        const SizedBox(width: 7),
                        _BucketPill(
                          label: 'Target Impian',
                          count: dreamCount,
                          active: _bucket == 'dream',
                          activeColor: palette.brand500,
                          onTap: () => setState(() {
                            _bucket = 'dream';
                            _visibleLimit = 40;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    // Search + compact filters
                    StriveInputField(
                      palette: palette,
                      controller: _searchCtrl,
                      placeholder: _mode == 'ptn'
                          ? 'Filter prodi / kampus / provinsi...'
                          : 'Filter instansi / kementerian / prodi...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: StriveColors.inkMuted,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 17),
                            )
                          : null,
                      onChanged: (v) => setState(() {
                        _query = v;
                        _visibleLimit = 40;
                      }),
                    ),
                    if (_mode == 'ptn') ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 30,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ...['Semua', 'Saintek', 'Soshum'].map((r) {
                              final active = _rumpun == r;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: StriveBouncyTap(
                                  onTap: () => setState(() {
                                    _rumpun = r;
                                    _visibleLimit = 40;
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? palette.ctaDark
                                          : StriveColors.cardSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Center(
                                      child: Text(
                                        r == 'Semua' ? 'Semua Rumpun' : r,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: active
                                              ? Colors.white
                                              : StriveColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                            ..._kRegions.where((rg) => rg != 'Semua').map((rg) {
                              final active = _region == rg;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: StriveBouncyTap(
                                  onTap: () => setState(() {
                                    _region = active ? 'Semua' : rg;
                                    _visibleLimit = 40;
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? palette.brand50
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: active
                                            ? palette.brand500
                                            : StriveColors.line,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        rg,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: active
                                              ? palette.brand700
                                              : StriveColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, color: StriveColors.line),

              // Results list
              Expanded(
                child: _loading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: palette.brand500,
                        ),
                      )
                    : activeListLen == 0
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: StriveEmptyState(
                              palette: palette,
                              icon: 'target',
                              tone: 'blue',
                              title: 'Belum Ada Prodi di Rentang Ini',
                              desc:
                                  'Geser slider simulasi skor atau ubah filter wilayah/rumpun untuk melihat pilihan lainnya.',
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: shownCount +
                                (activeListLen > shownCount ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, idx) {
                              if (idx == shownCount) {
                                return StriveButton(
                                  palette: palette,
                                  variant: StriveButtonVariant.soft,
                                  fullWidth: true,
                                  onPressed: () =>
                                      setState(() => _visibleLimit += 60),
                                  child: Text(
                                    'Muat lebih banyak (${activeListLen - shownCount} prodi lagi)',
                                  ),
                                );
                              }
                              if (_mode == 'ptn') {
                                final list = _bucket == 'safe'
                                    ? ptnRes!.safe
                                    : (_bucket == 'close'
                                        ? ptnRes!.close
                                        : ptnRes!.dream);
                                final item = list[idx];
                                return _PtnRecoTile(
                                  palette: palette,
                                  item: item,
                                  onTap: () => _applyPtn(item),
                                );
                              } else {
                                final list = _bucket == 'safe'
                                    ? kedRes!.safe
                                    : (_bucket == 'close'
                                        ? kedRes!.close
                                        : kedRes!.dream);
                                final item = list[idx];
                                return _KedRecoTile(
                                  palette: palette,
                                  item: item,
                                  onTap: () => _applyKed(item),
                                );
                              }
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BucketPill extends StatelessWidget {
  final String label;
  final int count;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _BucketPill({
    required this.label,
    required this.count,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: StriveBouncyTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: active ? activeColor : StriveColors.cardSoft,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active ? activeColor : StriveColors.line,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : StriveColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: active
                      ? Colors.white.withValues(alpha: 0.92)
                      : StriveColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PtnRecoTile extends StatelessWidget {
  final StrivePalette palette;
  final _PtnMatch item;
  final VoidCallback onTap;

  const _PtnRecoTile({
    required this.palette,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safe = item.delta >= 0;
    final deltaText = safe ? '+${item.delta} aman' : '${item.delta} poin';
    final deltaTone = safe ? 'green' : (item.delta >= -25 ? 'amber' : 'blue');

    return StriveBouncyTap(
      scaleDown: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StriveColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.major.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: StriveColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.univ.shortName} · ${item.univ.province}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      StriveStatusPill(
                        label: item.major.degree,
                        tone: 'slate',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: item.major.category,
                        tone: 'blue',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: deltaText,
                        tone: deltaTone,
                        palette: palette,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${item.major.targetScore}',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: palette.brand700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Text(
                  'Jadikan Target',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: StriveColors.inkMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KedRecoTile extends StatelessWidget {
  final StrivePalette palette;
  final _KedMatch item;
  final VoidCallback onTap;

  const _KedRecoTile({
    required this.palette,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safe = item.delta >= 0;
    final deltaText = safe ? '+${item.delta} aman' : '${item.delta} SKD';
    final deltaTone = safe ? 'green' : (item.delta >= -20 ? 'amber' : 'blue');

    return StriveBouncyTap(
      scaleDown: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StriveColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.inst.short} · ${item.major.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: StriveColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.inst.ministry} · ${item.inst.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: StriveColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      StriveStatusPill(
                        label: item.major.degree,
                        tone: 'slate',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: item.inst.group,
                        tone: 'blue',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: deltaText,
                        tone: deltaTone,
                        palette: palette,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${item.major.skdTarget}',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: palette.brand700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Fisik >= ${item.major.samaptaMin}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: StriveColors.inkMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
