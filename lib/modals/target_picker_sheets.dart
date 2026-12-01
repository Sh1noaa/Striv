import 'package:flutter/material.dart';
import '../data/strive_datasets.dart';
import '../models/strive_models.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

String _formatCount(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromRight = s.length - i;
    if (i > 0 && fromRight % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _tierTone(String tier) {
  if (tier == 'Sangat Ketat') return 'red';
  if (tier == 'Ketat') return 'amber';
  if (tier == 'Cukup Ketat') return 'blue';
  return 'green';
}

/// Searchable PTN, Politeknik, PTKIN, & PTS Unggulan bottom sheet supporting
/// multi-token search across 175+ campuses & 8.500+ majors, rumpun & campus-type filters,
/// and manual custom target fallback.
Future<PtnTarget?> showPtnPickerSheet(
  BuildContext context,
  StrivePalette palette,
  PtnTarget? current, {
  String title = 'Pilih Kampus & Prodi',
}) {
  return showModalBottomSheet<PtnTarget>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PtnPickerSheetBody(
      palette: palette,
      current: current,
      title: title,
    ),
  );
}

class _PtnPickerSheetBody extends StatefulWidget {
  final StrivePalette palette;
  final PtnTarget? current;
  final String title;

  const _PtnPickerSheetBody({
    required this.palette,
    required this.current,
    required this.title,
  });

  @override
  State<_PtnPickerSheetBody> createState() => _PtnPickerSheetBodyState();
}

class _PtnPickerSheetBodyState extends State<_PtnPickerSheetBody> {
  static const List<String> _kTypes = [
    'Semua',
    'PTN Akademik',
    'Politeknik Negeri',
    'PTKIN',
    'PTS Unggulan',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _cUnivCtrl;
  late final TextEditingController _cMajorCtrl;
  late final TextEditingController _cScoreCtrl;

  List<PtnUniversityItem> _universities = const [];
  bool _loading = true;
  String _query = '';
  String _category = 'Semua'; // Semua | Saintek | Soshum
  String _univType = 'Semua';
  String? _expandedUnivId;
  final Set<String> _showAllUnivIds = <String>{};
  bool _customMode = false;

  @override
  void initState() {
    super.initState();
    _cUnivCtrl = TextEditingController(text: widget.current?.univName ?? '');
    _cMajorCtrl = TextEditingController(text: widget.current?.majorName ?? '');
    _cScoreCtrl = TextEditingController(
      text: (widget.current?.targetScore ?? 680).toString(),
    );
    _expandedUnivId = widget.current?.univId;
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await StriveDatasets.loadUniversities();
    if (!mounted) return;
    setState(() {
      _universities = data;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _cUnivCtrl.dispose();
    _cMajorCtrl.dispose();
    _cScoreCtrl.dispose();
    super.dispose();
  }

  List<(PtnUniversityItem, List<PtnMajorItem>)> _filteredUniversities() {
    final rawQ = _query.trim().toLowerCase();
    final tokens = rawQ.isEmpty
        ? const <String>[]
        : rawQ.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final filterCat = _category != 'Semua';
    final targetCat = _category.toLowerCase();

    final out = <(PtnUniversityItem, List<PtnMajorItem>)>[];
    for (final u in _universities) {
      if (_univType != 'Semua' && u.type != _univType) continue;

      if (tokens.isEmpty) {
        final majors = filterCat
            ? u.majors.where((m) => m.category.toLowerCase() == targetCat).toList()
            : u.majors;
        if (majors.isNotEmpty) {
          out.add((u, majors));
        }
        continue;
      }

      // Check which tokens are NOT already satisfied by the university metadata
      final remainingTokens = <String>[];
      for (final tok in tokens) {
        if (!u.searchText.contains(tok)) {
          remainingTokens.add(tok);
        }
      }

      if (remainingTokens.isEmpty) {
        // Every search token matched the university itself (e.g. "ui" or "bandung")
        final majors = filterCat
            ? u.majors.where((m) => m.category.toLowerCase() == targetCat).toList()
            : u.majors;
        if (majors.isNotEmpty) {
          out.add((u, majors));
        }
      } else {
        // Match remaining tokens against individual majors
        final matched = <PtnMajorItem>[];
        for (final m in u.majors) {
          if (filterCat && m.category.toLowerCase() != targetCat) continue;
          var ok = true;
          for (final tok in remainingTokens) {
            if (!m.searchText.contains(tok)) {
              ok = false;
              break;
            }
          }
          if (ok) matched.add(m);
        }
        if (matched.isNotEmpty) {
          out.add((u, matched));
        }
      }
    }
    return out;
  }

  void _saveCustom() {
    final univ = _cUnivCtrl.text.trim();
    final major = _cMajorCtrl.text.trim();
    if (univ.isEmpty || major.isEmpty) return;
    final parsed = int.tryParse(_cScoreCtrl.text.trim()) ?? 650;
    final clamped = parsed.clamp(400, 1000);
    Navigator.of(context).pop(
      PtnTarget(
        univId: 'custom',
        univName: univ,
        majorId: 'custom',
        majorName: major,
        targetScore: clamped,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.90;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final filtered = _filteredUniversities();
    final totalFilteredMajors = filtered.fold<int>(0, (acc, e) => acc + e.$2.length);
    final hasQuery = _query.trim().isNotEmpty;
    final autoExpand = hasQuery && filtered.length <= 3;

    final subtitle = _customMode
        ? 'Tulis nama kampus, jurusan, dan target skor aman'
        : _loading
            ? 'Memuat ribuan data kampus dan prodi...'
            : '${_formatCount(filtered.length)} kampus · ${_formatCount(totalFilteredMajors)} program studi';

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: _customMode ? null : maxH,
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(
          color: StriveColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: StriveColors.line, width: 1),
            left: BorderSide(color: StriveColors.line, width: 1),
            right: BorderSide(color: StriveColors.line, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: _customMode ? MainAxisSize.min : MainAxisSize.max,
            children: [
              _SheetHeader(
                title: _customMode ? 'Input Kampus Custom' : widget.title,
                subtitle: subtitle,
                onClose: () => Navigator.of(context).pop(),
              ),
              const Divider(height: 1, thickness: 1, color: StriveColors.line),
              if (_customMode)
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Nama Kampus / PTN',
                          placeholder: 'Contoh: Universitas Negeri Padang',
                          controller: _cUnivCtrl,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Nama Program Studi',
                          placeholder: 'Contoh: Teknik Informatika',
                          controller: _cMajorCtrl,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Target Skor Aman UTBK (400-1000)',
                          placeholder: '680',
                          controller: _cScoreCtrl,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: StriveButton(
                                palette: widget.palette,
                                variant: StriveButtonVariant.outline,
                                fullWidth: true,
                                onPressed: () => setState(() => _customMode = false),
                                child: const Text('Kembali'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StriveButton(
                                palette: widget.palette,
                                variant: StriveButtonVariant.primary,
                                fullWidth: true,
                                onPressed: _cUnivCtrl.text.trim().isEmpty ||
                                        _cMajorCtrl.text.trim().isEmpty
                                    ? null
                                    : _saveCustom,
                                child: const Text('Simpan Target'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Column(
                          children: [
                            StriveInputField(
                              palette: widget.palette,
                              controller: _searchCtrl,
                              placeholder: 'Cari UI, ITB, Kedokteran, Polban, UIN, Bandung...',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: StriveColors.inkMuted,
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: StriveColors.inkMuted,
                                      ),
                                    )
                                  : null,
                              onChanged: (v) => setState(() => _query = v),
                            ),
                            const SizedBox(height: 10),
                            // Rumpun filter row
                            Row(
                              children: ['Semua', 'Saintek', 'Soshum'].map((cat) {
                                final active = _category == cat;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: cat == 'Soshum' ? 0 : 8,
                                    ),
                                    child: StriveBouncyTap(
                                      onTap: () => setState(() => _category = cat),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 160),
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? widget.palette.brand500
                                              : StriveColors.cardSoft,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: active
                                                ? widget.palette.brand500
                                                : StriveColors.line,
                                            width: 1,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            cat,
                                            style: TextStyle(
                                              fontSize: 12,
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
                            const SizedBox(height: 8),
                            // Campus type horizontal filter chips
                            SizedBox(
                              height: 32,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _kTypes.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 7),
                                itemBuilder: (_, i) {
                                  final t = _kTypes[i];
                                  final active = _univType == t;
                                  final label = t == 'Semua'
                                      ? 'Semua Kampus'
                                      : t == 'Politeknik Negeri'
                                          ? 'Politeknik'
                                          : t == 'PTKIN'
                                              ? 'PTKIN / UIN'
                                              : t;
                                  return StriveBouncyTap(
                                    onTap: () => setState(() => _univType = t),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? widget.palette.brand50
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: active
                                              ? widget.palette.brand500
                                              : StriveColors.line,
                                          width: 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: active
                                                ? widget.palette.brand700
                                                : StriveColors.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                            _DashedActionBanner(
                              label: 'Kampus atau Prodi Tidak Ada? Input Manual',
                              borderColor: widget.palette.brand400,
                              bgColor: widget.palette.brand50,
                              fgColor: widget.palette.brand700,
                              onTap: () => setState(() => _customMode = true),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: StriveColors.line),
                      Expanded(
                        child: _loading
                            ? Center(
                                child: CircularProgressIndicator(
                                  color: widget.palette.brand500,
                                ),
                              )
                            : filtered.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: StriveEmptyState(
                                      palette: widget.palette,
                                      icon: 'compass',
                                      tone: 'blue',
                                      title: 'Kampus atau Prodi Tidak Ditemukan',
                                      desc:
                                          'Coba kata kunci lain (misal nama kota atau prodi) atau masukkan secara manual.',
                                      actionLabel: 'Input Manual',
                                      onAction: () =>
                                          setState(() => _customMode = true),
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final (univ, majors) = filtered[index];
                                      final expanded = autoExpand ||
                                          _expandedUnivId == univ.id;
                                      final showAll = hasQuery ||
                                          _showAllUnivIds.contains(univ.id);
                                      return _UniversityAccordionCard(
                                        palette: widget.palette,
                                        univ: univ,
                                        majors: majors,
                                        expanded: expanded,
                                        showAllMajors: showAll,
                                        currentMajorId: widget.current?.majorId,
                                        onToggle: () {
                                          setState(() {
                                            _expandedUnivId =
                                                _expandedUnivId == univ.id
                                                    ? null
                                                    : univ.id;
                                          });
                                        },
                                        onShowAll: () {
                                          setState(() {
                                            _showAllUnivIds.add(univ.id);
                                          });
                                        },
                                        onSelectMajor: (mj) {
                                          Navigator.of(context).pop(
                                            PtnTarget(
                                              univId: univ.id,
                                              univName: univ.name,
                                              majorId: mj.id,
                                              majorName: mj.name,
                                              targetScore: mj.targetScore,
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UniversityAccordionCard extends StatelessWidget {
  final StrivePalette palette;
  final PtnUniversityItem univ;
  final List<PtnMajorItem> majors;
  final bool expanded;
  final bool showAllMajors;
  final String? currentMajorId;
  final VoidCallback onToggle;
  final VoidCallback onShowAll;
  final ValueChanged<PtnMajorItem> onSelectMajor;

  const _UniversityAccordionCard({
    required this.palette,
    required this.univ,
    required this.majors,
    required this.expanded,
    required this.showAllMajors,
    required this.currentMajorId,
    required this.onToggle,
    required this.onShowAll,
    required this.onSelectMajor,
  });

  String _typeBadgeTone(String type) {
    if (type == 'PTKIN') return 'green';
    if (type == 'Politeknik Negeri') return 'amber';
    if (type == 'PTS Unggulan') return 'slate';
    return 'blue';
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = expanded ? palette.brand400 : StriveColors.line;
    final visibleMajors =
        (!showAllMajors && majors.length > 24) ? majors.take(24).toList() : majors;
    final hiddenCount = majors.length - visibleMajors.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: expanded ? 1.5 : 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: expanded ? 0.06 : 0.03),
            blurRadius: expanded ? 14 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: palette.brand50,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: palette.brand100,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        univ.type == 'Politeknik Negeri'
                            ? Icons.precision_manufacturing_rounded
                            : univ.type == 'PTKIN'
                                ? Icons.auto_stories_rounded
                                : Icons.account_balance_rounded,
                        size: 20,
                        color: palette.brand600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          univ.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: StriveColors.ink,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StriveStatusPill(
                              label: univ.type,
                              tone: _typeBadgeTone(univ.type),
                              palette: palette,
                            ),
                            if (univ.province.isNotEmpty)
                              Text(
                                univ.province,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: StriveColors.inkMuted,
                                ),
                              ),
                            Text(
                              '· ${majors.length} prodi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: palette.brand700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: expanded ? 0.25 : 0.0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: expanded ? palette.brand600 : StriveColors.inkLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, thickness: 1, color: StriveColors.well),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                children: [
                  ...visibleMajors.map((mj) {
                    final selected = currentMajorId == mj.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        onTap: () => onSelectMajor(mj),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.brand50
                                : StriveColors.cardSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? palette.brand500
                                  : StriveColors.line,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mj.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? palette.brand700
                                            : StriveColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: [
                                        StriveStatusPill(
                                          label: mj.degree,
                                          tone: 'slate',
                                          palette: palette,
                                        ),
                                        StriveStatusPill(
                                          label: mj.category,
                                          tone: 'blue',
                                          palette: palette,
                                        ),
                                        StriveStatusPill(
                                          label: mj.tier,
                                          tone: _tierTone(mj.tier),
                                          palette: palette,
                                        ),
                                        StriveStatusPill(
                                          label: 'Akred. ${mj.accreditation}',
                                          tone: 'green',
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
                                    '${mj.targetScore}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: palette.brand700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const Text(
                                    'Skor Aman',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (hiddenCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: StriveBouncyTap(
                        onTap: onShowAll,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: palette.brand50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.brand200,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Tampilkan semua ${majors.length} program studi (+$hiddenCount lainnya)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.brand700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Searchable Sekolah Kedinasan & PTKL picker bottom sheet covering 115+ institutions
/// and 650+ study programs across DIKDIN BKN, Kemenhub, TNI/Polri, PTKL Kementerian,
/// and 38 Poltekkes Kemenkes RI.
Future<KedinasanTarget?> showKedinasanPickerSheet(
  BuildContext context,
  StrivePalette palette,
  KedinasanTarget? current,
) {
  return showModalBottomSheet<KedinasanTarget>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _KedinasanPickerSheetBody(
      palette: palette,
      current: current,
    ),
  );
}

class _KedinasanPickerSheetBody extends StatefulWidget {
  final StrivePalette palette;
  final KedinasanTarget? current;

  const _KedinasanPickerSheetBody({
    required this.palette,
    required this.current,
  });

  @override
  State<_KedinasanPickerSheetBody> createState() =>
      _KedinasanPickerSheetBodyState();
}

class _KedinasanPickerSheetBodyState extends State<_KedinasanPickerSheetBody> {
  static const List<String> _kGroups = [
    'Semua',
    'Ikatan Dinas',
    'Kemenhub',
    'TNI & Polri',
    'PTKL Kementerian',
    'Kemenkes',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _cNameCtrl;
  late final TextEditingController _cSkdCtrl;
  late final TextEditingController _cSamCtrl;

  List<KedinasanItem> _allItems = StriveDatasets.kedinasanList;
  bool _loading = true;
  String _query = '';
  String _group = 'Semua';
  String? _expandedId;
  bool _customMode = false;

  @override
  void initState() {
    super.initState();
    _cNameCtrl = TextEditingController(text: widget.current?.name ?? '');
    _cSkdCtrl = TextEditingController(
      text: (widget.current?.skdTarget ?? 410).toString(),
    );
    _cSamCtrl = TextEditingController(
      text: (widget.current?.samaptaMin ?? 65).toString(),
    );
    _expandedId = widget.current?.id;
    _loadData();
  }

  Future<void> _loadData() async {
    final loaded = await StriveDatasets.loadKedinasan();
    if (!mounted) return;
    setState(() {
      _allItems = loaded;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _cNameCtrl.dispose();
    _cSkdCtrl.dispose();
    _cSamCtrl.dispose();
    super.dispose();
  }

  List<(KedinasanItem, List<KedinasanMajorItem>)> _filteredList() {
    final rawQ = _query.trim().toLowerCase();
    final tokens = rawQ.isEmpty
        ? const <String>[]
        : rawQ.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final out = <(KedinasanItem, List<KedinasanMajorItem>)>[];
    for (final k in _allItems) {
      if (_group != 'Semua' && k.group != _group) continue;
      if (tokens.isEmpty) {
        out.add((k, k.majors));
        continue;
      }

      final search = k.effectiveSearch;
      final remaining = <String>[];
      for (final tok in tokens) {
        if (!search.contains(tok)) {
          remaining.add(tok);
        }
      }

      if (remaining.isEmpty) {
        out.add((k, k.majors));
      } else {
        final matchedMajors = <KedinasanMajorItem>[];
        for (final m in k.majors) {
          var ok = true;
          for (final tok in remaining) {
            if (!m.searchText.contains(tok)) {
              ok = false;
              break;
            }
          }
          if (ok) matchedMajors.add(m);
        }
        if (matchedMajors.isNotEmpty) {
          out.add((k, matchedMajors));
        }
      }
    }
    return out;
  }

  void _saveCustom() {
    final name = _cNameCtrl.text.trim();
    if (name.isEmpty) return;
    final skd = (int.tryParse(_cSkdCtrl.text.trim()) ?? 400).clamp(311, 550);
    final sam = (int.tryParse(_cSamCtrl.text.trim()) ?? 65).clamp(50, 100);
    Navigator.of(context).pop(
      KedinasanTarget(
        id: 'custom',
        name: name,
        skdTarget: skd,
        samaptaMin: sam,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.90;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final filtered = _filteredList();
    final totalMajors = filtered.fold<int>(0, (acc, e) => acc + e.$2.length);
    final hasQuery = _query.trim().isNotEmpty;
    final autoExpand = hasQuery && filtered.length <= 3;

    final subtitle = _customMode
        ? 'Atur target SKD dan batas fisik secara manual'
        : _loading
            ? 'Memuat data sekolah kedinasan & PTKL...'
            : '${_formatCount(filtered.length)} instansi · ${_formatCount(totalMajors)} prodi & formasi';

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: _customMode ? null : maxH,
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(
          color: StriveColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: StriveColors.line, width: 1),
            left: BorderSide(color: StriveColors.line, width: 1),
            right: BorderSide(color: StriveColors.line, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: _customMode ? MainAxisSize.min : MainAxisSize.max,
            children: [
              _SheetHeader(
                title: _customMode
                    ? 'Input Instansi Kedinasan'
                    : 'Pilih Sekolah Kedinasan & PTKL',
                subtitle: subtitle,
                onClose: () => Navigator.of(context).pop(),
              ),
              const Divider(height: 1, thickness: 1, color: StriveColors.line),
              if (_customMode)
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Nama Sekolah / Instansi',
                          placeholder: 'Contoh: Politeknik Perkeretaapian',
                          controller: _cNameCtrl,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Target Total SKD (311-550)',
                          placeholder: '410',
                          controller: _cSkdCtrl,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 14),
                        StriveInputField(
                          palette: widget.palette,
                          label: 'Target Minimal Samapta (50-100)',
                          placeholder: '65',
                          controller: _cSamCtrl,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: StriveButton(
                                palette: widget.palette,
                                variant: StriveButtonVariant.outline,
                                fullWidth: true,
                                onPressed: () =>
                                    setState(() => _customMode = false),
                                child: const Text('Kembali'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StriveButton(
                                palette: widget.palette,
                                variant: StriveButtonVariant.primary,
                                fullWidth: true,
                                onPressed: _cNameCtrl.text.trim().isEmpty
                                    ? null
                                    : _saveCustom,
                                child: const Text('Simpan Target'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Column(
                          children: [
                            StriveInputField(
                              palette: widget.palette,
                              controller: _searchCtrl,
                              placeholder: 'Cari STAN, STIS, Kemenhub, Poltekkes, Unhan, Siber...',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: StriveColors.inkMuted,
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: StriveColors.inkMuted,
                                      ),
                                    )
                                  : null,
                              onChanged: (v) => setState(() => _query = v),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 32,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _kGroups.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 7),
                                itemBuilder: (_, i) {
                                  final g = _kGroups[i];
                                  final active = _group == g;
                                  final label = g == 'Semua'
                                      ? 'Semua Instansi'
                                      : g == 'Kemenkes'
                                          ? 'Poltekkes (Kemenkes)'
                                          : g;
                                  return StriveBouncyTap(
                                    onTap: () => setState(() => _group = g),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? widget.palette.brand500
                                            : StriveColors.cardSoft,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: active
                                              ? widget.palette.brand500
                                              : StriveColors.line,
                                          width: 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: active
                                                ? Colors.white
                                                : StriveColors.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                            _DashedActionBanner(
                              label: 'Instansi Lainnya? Input Manual',
                              borderColor: StriveColors.orange,
                              bgColor: StriveColors.orangeSoft,
                              fgColor: StriveColors.orangeInk,
                              onTap: () => setState(() => _customMode = true),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: StriveColors.line),
                      Expanded(
                        child: filtered.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(20),
                                child: StriveEmptyState(
                                  palette: widget.palette,
                                  icon: 'shield',
                                  tone: 'amber',
                                  title: 'Instansi Tidak Ditemukan',
                                  desc:
                                      'Coba kata kunci lain (misal kota, kementerian, atau prodi) atau masukkan secara manual.',
                                  actionLabel: 'Input Manual',
                                  onAction: () =>
                                      setState(() => _customMode = true),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final (k, majors) = filtered[index];
                                  final isSelected = widget.current?.id == k.id ||
                                      majors.any((m) => m.id == widget.current?.id);
                                  final expanded =
                                      autoExpand || _expandedId == k.id;
                                  return _KedinasanAccordionCard(
                                    palette: widget.palette,
                                    item: k,
                                    majors: majors,
                                    isSelected: isSelected,
                                    expanded: expanded,
                                    currentId: widget.current?.id,
                                    onToggle: () {
                                      setState(() {
                                        _expandedId =
                                            _expandedId == k.id ? null : k.id;
                                      });
                                    },
                                    onSelectInstitution: () {
                                      Navigator.of(context).pop(
                                        KedinasanTarget(
                                          id: k.id,
                                          name: k.short,
                                          skdTarget: k.skdTarget,
                                          samaptaMin: k.samaptaMin,
                                        ),
                                      );
                                    },
                                    onSelectMajor: (m) {
                                      Navigator.of(context).pop(
                                        KedinasanTarget(
                                          id: m.id,
                                          name: '${k.short} - ${m.name}',
                                          skdTarget: m.skdTarget,
                                          samaptaMin: m.samaptaMin,
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KedinasanAccordionCard extends StatelessWidget {
  final StrivePalette palette;
  final KedinasanItem item;
  final List<KedinasanMajorItem> majors;
  final bool isSelected;
  final bool expanded;
  final String? currentId;
  final VoidCallback onToggle;
  final VoidCallback onSelectInstitution;
  final ValueChanged<KedinasanMajorItem> onSelectMajor;

  const _KedinasanAccordionCard({
    required this.palette,
    required this.item,
    required this.majors,
    required this.isSelected,
    required this.expanded,
    required this.currentId,
    required this.onToggle,
    required this.onSelectInstitution,
    required this.onSelectMajor,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        (isSelected || expanded) ? palette.brand400 : StriveColors.line;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: (isSelected || expanded) ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: expanded ? 0.06 : 0.03),
            blurRadius: expanded ? 14 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: majors.isEmpty ? onSelectInstitution : onToggle,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: StriveColors.goldSoft,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xFFFDE68A),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          size: 20,
                          color: Color(0xFFB47A00),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.short,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: StriveColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SKD >= ${item.skdTarget}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: palette.brand700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: StriveColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.city} · ${majors.length} prodi tersedia',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: palette.brand600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: expanded ? 0.25 : 0.0,
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 21,
                          color: expanded
                              ? palette.brand600
                              : StriveColors.inkLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StriveStatusPill(
                        label: item.ministry,
                        tone: 'slate',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: item.group,
                        tone: 'blue',
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: item.tier,
                        tone: _tierTone(item.tier),
                        palette: palette,
                      ),
                      StriveStatusPill(
                        label: 'Samapta >= ${item.samaptaMin}',
                        tone: 'green',
                        palette: palette,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, thickness: 1, color: StriveColors.well),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item.stages.isNotEmpty) ...[
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: item.stages.map((st) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: StriveColors.well,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            st,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: StriveColors.inkMuted,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (item.note.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: StriveColors.cardSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: StriveColors.line),
                      ),
                      child: Text(
                        item.note,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: StriveColors.inkMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  // Quick pick general institution button
                  StriveBouncyTap(
                    onTap: onSelectInstitution,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: palette.ctaDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'Pilih Instansi Umum (${item.short})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (majors.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Atau pilih program studi / formasi spesifik:',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StriveColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...majors.map((m) {
                      final mSelected = currentId == m.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          onTap: () => onSelectMajor(m),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: mSelected
                                  ? palette.brand50
                                  : StriveColors.cardSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: mSelected
                                    ? palette.brand500
                                    : StriveColors.line,
                                width: mSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.brand50,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: palette.brand200,
                                    ),
                                  ),
                                  child: Text(
                                    m.degree,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: palette.brand700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    m.name,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: mSelected
                                          ? palette.brand700
                                          : StriveColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'SKD ${m.skdTarget}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: palette.brand700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'Fisik ${m.samaptaMin}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: StriveColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onClose;

  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: StriveColors.ink,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: StriveColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StriveBouncyTap(
            onTap: onClose,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: StriveColors.cardSoft,
                shape: BoxShape.circle,
                border: Border.all(color: StriveColors.line, width: 1),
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
    );
  }
}

class _DashedActionBanner extends StatelessWidget {
  final String label;
  final Color borderColor;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _DashedActionBanner({
    required this.label,
    required this.borderColor,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline_rounded, size: 16, color: fgColor),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
