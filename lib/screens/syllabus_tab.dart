import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/strive_datasets.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_illustrations.dart';
import '../widgets/strive_primitives.dart';

class SyllabusTab extends StatefulWidget {
  final StriveStore store;

  const SyllabusTab({super.key, required this.store});

  @override
  State<SyllabusTab> createState() => _SyllabusTabState();
}

class _SyllabusTabState extends State<SyllabusTab> {
  String _subTab = 'syllabus'; // syllabus | mistakes | vault
  String _filterTrack = 'utbk';
  String _vaultFilter = 'all';
  String _mistakeFilter = 'all'; // all | open | resolved
  final Map<String, bool> _openSections = {};
  String? _lastAutoOpenedTrack;

  @override
  void initState() {
    super.initState();
    _syncTrack();
  }

  @override
  void didUpdateWidget(covariant SyllabusTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTrack();
  }

  void _syncTrack() {
    final tracks = StriveDatasets.visibleTracks(widget.store.profile, widget.store.game.viewMode);
    if (tracks.isNotEmpty && !tracks.contains(_filterTrack)) {
      _filterTrack = tracks.first;
    }
  }

  String _trackShort(String id) {
    if (id == 'psikotes') return 'Psiko';
    return StriveDatasets.tracks[id]?['short'] ?? id.toUpperCase();
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    try {
      final uri = Uri.parse(rawUrl);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        widget.store.emitToast('Tidak dapat membuka tautan ini.');
      }
    } catch (_) {
      widget.store.emitToast('Format URL tidak valid.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final palette = store.palette;
    final tracks = StriveDatasets.visibleTracks(store.profile, store.game.viewMode);
    final safeTrack = tracks.contains(_filterTrack) ? _filterTrack : (tracks.isNotEmpty ? tracks.first : 'utbk');

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 108),
      children: [
        const Text(
          'Materi',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: StriveColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        StriveSegmentTabs(
          items: const [
            ('syllabus', 'Silabus'),
            ('mistakes', 'Salah'),
            ('vault', 'Brankas'),
          ],
          value: _subTab,
          onChange: (v) => setState(() => _subTab = v),
          palette: palette,
        ),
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
            key: ValueKey(_subTab),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _subTab == 'syllabus'
                ? _buildSyllabusView(tracks, safeTrack, palette)
                : (_subTab == 'mistakes'
                      ? _buildMistakesView(tracks, palette)
                      : _buildVaultView(tracks, palette)),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSyllabusView(List<String> tracks, String activeTrack, StrivePalette palette) {
    final store = widget.store;
    final groups = StriveDatasets.buildSyllabus(store.profile, [activeTrack]);
    final activeGroup = groups.isNotEmpty ? groups.first : null;

    if (activeGroup != null && activeGroup.sections.isNotEmpty && _lastAutoOpenedTrack != activeGroup.track) {
      _lastAutoOpenedTrack = activeGroup.track;
      _openSections[activeGroup.sections.first.id] = true;
    }

    var green = 0;
    var total = 0;
    if (activeGroup != null) {
      for (final sec in activeGroup.sections) {
        for (final t in sec.topics) {
          total++;
          if (store.syllabus[t.id] == 'green') green++;
        }
      }
    }
    final pct = total > 0 ? (green / total) * 100.0 : 0.0;

    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tracks.map((tId) {
            final active = tId == activeTrack;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _filterTrack = tId),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? palette.brand50 : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: active ? palette.brand200 : StriveColors.line),
                  ),
                  child: Text(
                    _trackShort(tId),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? palette.brand700 : StriveColors.inkMuted,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 16),
      if (activeGroup != null) ...[
        StriveCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const StriveIllustration(type: StriveArtType.books, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            activeGroup.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$green/$total Siap',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.brand700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    StriveProgressBar(value: pct, color: 'brand', height: 7, palette: palette),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...activeGroup.sections.map((sec) {
          final isOpen = _openSections[sec.id] == true;
          final secGreen = sec.topics.where((t) => store.syllabus[t.id] == 'green').length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: StriveCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _openSections[sec.id] = !isOpen),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              sec.name,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: StriveColors.ink),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$secGreen/${sec.topics.length}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
                          ),
                          const SizedBox(width: 6),
                          AnimatedRotation(
                            turns: isOpen ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: StriveColors.inkLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: Column(
                      children: sec.topics.map((topic) {
                        final st = store.syllabus[topic.id] ?? 'red';
                        return Column(
                          children: [
                            const Divider(height: 1, color: StriveColors.line),
                            InkWell(
                              onTap: () => store.cycleSyllabus(topic.id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        topic.name,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          color: StriveColors.ink,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    _StatusPill(state: st, palette: palette),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                    crossFadeState: isOpen
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 220),
                    sizeCurve: Curves.easeOutCubic,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    ];
  }

  List<Widget> _buildMistakesView(List<String> tracks, StrivePalette palette) {
    final store = widget.store;
    final list = _mistakeFilter == 'open'
        ? store.mistakes.where((m) => !m.resolved).toList()
        : _mistakeFilter == 'resolved'
            ? store.mistakes.where((m) => m.resolved).toList()
            : store.mistakes;

    return [
      StriveButton(
        onPressed: () => _openAddMistakeSheet(tracks, palette),
        palette: palette,
        size: StriveButtonSize.lg,
        fullWidth: true,
        child: const Text('+ Catat Salah'),
      ),
      const SizedBox(height: 14),
      Row(
        children: const [
          ('all', 'Semua'),
          ('open', 'Belum'),
          ('resolved', 'Paham'),
        ].map((f) {
          final active = _mistakeFilter == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _mistakeFilter = f.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: active ? palette.brand50 : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: active ? palette.brand200 : StriveColors.line),
                ),
                child: Text(
                  f.$2,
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
      if (list.isEmpty)
        StriveEmptyState(
          icon: 'book',
          tone: 'brand',
          title: 'Belum ada catatan salah',
          desc: 'Simpan soal yang bikin keliru agar mudah diulang sebelum ujian.',
          palette: palette,
        )
      else
        StriveCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(list.length, (idx) {
              final item = list[idx];
              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => store.toggleMistakeResolved(item.id),
                          child: Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(top: 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: item.resolved ? palette.brand500 : Colors.white,
                              border: Border.all(
                                color: item.resolved ? palette.brand500 : const Color(0xFFD1D5DB),
                                width: 1.6,
                              ),
                            ),
                            child: item.resolved
                                ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.topic,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: item.resolved ? StriveColors.inkMuted : StriveColors.ink,
                                  decoration: item.resolved ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.subtest} · ${item.reason}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                              ),
                              if (item.note.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  item.note,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF4B5563),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => store.deleteMistake(item.id),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close_rounded, size: 17, color: StriveColors.inkLight),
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

  List<Widget> _buildVaultView(List<String> tracks, StrivePalette palette) {
    final store = widget.store;
    final list = _vaultFilter == 'all'
        ? store.vault
        : store.vault.where((v) => v.track == _vaultFilter).toList();

    return [
      StriveButton(
        onPressed: () => _openAddLinkSheet(tracks, palette),
        palette: palette,
        size: StriveButtonSize.lg,
        fullWidth: true,
        child: const Text('+ Tambah Link'),
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ('all', 'Semua'),
            ...tracks.map((tId) => (tId, _trackShort(tId))),
          ].map((f) {
            final active = _vaultFilter == f.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _vaultFilter = f.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? palette.brand50 : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: active ? palette.brand200 : StriveColors.line),
                  ),
                  child: Text(
                    f.$2,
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
      ),
      const SizedBox(height: 14),
      if (list.isEmpty)
        StriveEmptyState(
          icon: 'link',
          tone: 'brand',
          title: 'Brankas masih kosong',
          desc: 'Simpan link video pembahasan, PDF, atau bank soal favoritmu.',
          palette: palette,
        )
      else
        StriveCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(list.length, (idx) {
              final item = list[idx];
              final trackShort = _trackShort(item.track);
              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1, color: StriveColors.line),
                  InkWell(
                    onTap: () => _openExternalUrl(item.url),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          StriveSymbolBadge(icon: 'link', tone: 'brand', size: 'sm', palette: palette),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: StriveColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.note.isNotEmpty ? '$trackShort · ${item.note}' : '$trackShort · ${item.url}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: StriveColors.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.open_in_new_rounded, size: 16, color: palette.brand600),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => store.deleteVault(item.id),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close_rounded, size: 17, color: StriveColors.inkLight),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
    ];
  }

  void _openAddMistakeSheet(List<String> tracks, StrivePalette palette) {
    var mTrack = tracks.isNotEmpty ? tracks.first : 'utbk';
    var subs = StriveDatasets.subtestsFor(mTrack, widget.store.profile);
    var mSubtest = subs.isNotEmpty ? subs.first.id : 'Umum';
    var mReason = StriveDatasets.mistakeReasons.first;
    final topicCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showStriveSheet<void>(
      context: context,
      title: 'Catat Salah',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          subs = StriveDatasets.subtestsFor(mTrack, widget.store.profile);
          if (subs.isNotEmpty && !subs.any((s) => s.id == mSubtest)) {
            mSubtest = subs.first.id;
          }
          final canSave = topicCtrl.text.trim().isNotEmpty && noteCtrl.text.trim().isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tracks.map((tId) {
                  final active = tId == mTrack;
                  return GestureDetector(
                    onTap: () => setSheetState(() => mTrack = tId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? palette.brand50 : StriveColors.well,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _trackShort(tId),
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: subs.map((s) {
                  final active = s.id == mSubtest;
                  return GestureDetector(
                    onTap: () => setSheetState(() => mSubtest = s.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: active ? palette.brand50 : StriveColors.well,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        s.short,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? palette.brand700 : StriveColors.inkMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              StriveInputField(
                palette: palette,
                label: 'Topik',
                placeholder: 'Contoh: Peluang bersyarat',
                controller: topicCtrl,
                onChanged: (_) => setSheetState(() {}),
              ),
              const SizedBox(height: 12),
              const Text(
                'Penyebab',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: StriveColors.inkMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: StriveDatasets.mistakeReasons.map((r) {
                  final active = r == mReason;
                  return GestureDetector(
                    onTap: () => setSheetState(() => mReason = r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? palette.brand50 : StriveColors.well,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        r,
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
              const SizedBox(height: 12),
              StriveInputField(
                palette: palette,
                label: 'Cara Benar / Catatan',
                placeholder: 'Tulis inti rumus atau pengingat',
                controller: noteCtrl,
                maxLines: 3,
                onChanged: (_) => setSheetState(() {}),
              ),
              const SizedBox(height: 18),
              StriveButton(
                onPressed: canSave
                    ? () {
                        widget.store.addMistake(
                          track: mTrack,
                          subtest: mSubtest,
                          topic: topicCtrl.text.trim(),
                          reason: mReason,
                          note: noteCtrl.text.trim(),
                        );
                        Navigator.of(ctx).pop();
                      }
                    : null,
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan Catatan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openAddLinkSheet(List<String> tracks, StrivePalette palette) {
    var vTrack = tracks.isNotEmpty ? tracks.first : 'utbk';
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showStriveSheet<void>(
      context: context,
      title: 'Tambah Link',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final canSave = titleCtrl.text.trim().isNotEmpty && urlCtrl.text.trim().isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tracks.map((tId) {
                  final active = tId == vTrack;
                  return GestureDetector(
                    onTap: () => setSheetState(() => vTrack = tId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? palette.brand50 : StriveColors.well,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _trackShort(tId),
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
              const SizedBox(height: 14),
              StriveInputField(
                palette: palette,
                label: 'Judul',
                placeholder: 'Contoh: Bank Soal PM 2027',
                controller: titleCtrl,
                onChanged: (_) => setSheetState(() {}),
              ),
              const SizedBox(height: 12),
              StriveInputField(
                palette: palette,
                label: 'URL',
                placeholder: 'https://...',
                controller: urlCtrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => setSheetState(() {}),
              ),
              const SizedBox(height: 12),
              StriveInputField(
                palette: palette,
                label: 'Catatan (Opsional)',
                placeholder: 'Ringkasan singkat',
                controller: noteCtrl,
              ),
              const SizedBox(height: 18),
              StriveButton(
                onPressed: canSave
                    ? () {
                        widget.store.addVault(
                          track: vTrack,
                          title: titleCtrl.text.trim(),
                          url: urlCtrl.text.trim(),
                          note: noteCtrl.text.trim(),
                        );
                        Navigator.of(ctx).pop();
                      }
                    : null,
                palette: palette,
                size: StriveButtonSize.lg,
                fullWidth: true,
                child: const Text('Simpan Link'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String state;
  final StrivePalette palette;

  const _StatusPill({required this.state, required this.palette});

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;

    if (state == 'green') {
      label = 'Siap';
      bg = palette.brand50;
      fg = palette.brand700;
    } else if (state == 'yellow') {
      label = 'Proses';
      bg = StriveColors.goldSoft;
      fg = const Color(0xFF9C6D00);
    } else {
      label = 'Belum';
      bg = StriveColors.well;
      fg = StriveColors.inkMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
