import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/trip_repository.dart';
import '../../../utils/attachment_helper.dart';
import '../../../utils/categories.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import '../../../widgets/glass_tokens.dart';
import '../../../widgets/stitch_ui.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Jurnal perjalanan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StitchGlassIconButton(
              icon: Icons.add_rounded,
              size: 40,
              onTap: () => showStitchBottomSheet<void>(
                context: context,
                builder: (_) => JournalFormSheet(trip: trip),
              ),
            ),
          ),
        ],
      ),
      body: AmbientBackground(
        child: MobileFrame(child: JournalTab(trip: trip)),
      ),
    );
  }
}

class JournalTab extends StatefulWidget {
  const JournalTab({super.key, required this.trip});
  final Trip trip;

  @override
  State<JournalTab> createState() => _JournalTabState();
}

class _JournalTabState extends State<JournalTab> {
  late final Stream<List<JournalEntry>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.repo.watchJournal(widget.trip.id);
  }

  void _openForm([JournalEntry? entry]) {
    showStitchBottomSheet<void>(
      context: context,
      builder: (_) => JournalFormSheet(trip: widget.trip, entry: entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<List<JournalEntry>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return LoadingOrError(snapshot: snap);
        final entries = snap.data!;
        if (entries.isEmpty) {
          return EmptyState(
            icon: Icons.book_outlined,
            title: 'Belum ada catatan jurnal',
            action: FilledButton(
              onPressed: _openForm,
              child: const Text('Tulis jurnal'),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final e = entries[i];
            return GlassContainer(
              borderRadius: BorderRadius.circular(28),
              enableBlur: i < 2,
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => _openForm(e),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (e.photoBase64.isNotEmpty)
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.memory(
                          base64Decode(e.photoBase64),
                          fit: BoxFit.cover,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(fmtDate(e.date),
                                  style: theme.textTheme.labelMedium),
                              Text(e.mood,
                                  style: const TextStyle(fontSize: 18)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(e.title, style: theme.textTheme.titleLarge),
                          const SizedBox(height: 6),
                          Text(
                            e.story,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class JournalFormSheet extends StatefulWidget {
  const JournalFormSheet({super.key, required this.trip, this.entry});
  final Trip trip;
  final JournalEntry? entry;

  @override
  State<JournalFormSheet> createState() => _JournalFormSheetState();
}

class _JournalFormSheetState extends State<JournalFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _story;
  late DateTime _date;
  late String _mood;
  String _photoBase64 = '';
  String _photoName = '';
  bool _saving = false;

  bool get _isEdit => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _title = TextEditingController(text: e?.title ?? '');
    _story = TextEditingController(text: e?.story ?? '');
    _date = dateOnly(e?.date ?? widget.trip.startDate);
    _mood = e?.mood ?? '😊';
    _photoBase64 = e?.photoBase64 ?? '';
    _photoName = e?.photoName ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _story.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked =
          await AttachmentHelper.pickDocumentOrImage(imagesOnly: true);
      if (picked == null || !mounted) return;
      setState(() {
        _photoBase64 = picked.base64Data;
        _photoName = picked.name;
      });
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _story.text.trim().isEmpty) {
      showSnack(context, 'Isi judul dan cerita jurnal.');
      return;
    }
    setState(() => _saving = true);
    try {
      await context.repo.saveJournal(
        widget.trip.id,
        JournalEntry(
          id: widget.entry?.id ?? '',
          date: _date,
          title: _title.text.trim(),
          story: _story.text.trim(),
          mood: _mood,
          photoBase64: _photoBase64,
          photoName: _photoName,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Gagal menyimpan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SheetScaffold(
      title: _isEdit ? 'Edit jurnal' : 'Tulis jurnal',
      children: [
        Text(
          'Bagaimana perasaanmu hari ini?',
          style: theme.textTheme.labelMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final m in journalMoods) ...[
                StitchFilterChip(
                  label: m,
                  selected: _mood == m,
                  onTap: () => setState(() => _mood = m),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Tanggal',
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _date = dateOnly(picked));
              },
              child: Text(fmtDate(_date),
                  textAlign: TextAlign.end, style: theme.textTheme.bodyLarge),
            ),
            StitchModalFieldRow(
              label: 'Judul',
              child: TextField(
                controller: _title,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Pagi di Dieng',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Foto',
              onTap: _pickPhoto,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_photoBase64.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        base64Decode(_photoBase64),
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      _photoBase64.isEmpty ? 'Pilih foto' : _photoName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: _photoBase64.isEmpty
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (_photoBase64.isNotEmpty)
                    IconButton(
                      tooltip: 'Hapus foto',
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() {
                        _photoBase64 = '';
                        _photoName = '';
                      }),
                      icon: Icon(Icons.close_rounded,
                          size: 18, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(28),
          dense: true,
          enableBlur: false,
          showShadow: false,
          child: TextField(
            controller: _story,
            maxLines: 4,
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              hintText: 'Tulis cerita perjalanan hari ini...',
              hintStyle: theme.textTheme.bodyLarge
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (_isEdit)
              IconButton(
                tooltip: 'Hapus catatan jurnal',
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: 'Hapus catatan jurnal ini?',
                    message: 'Cerita dan foto kenangan ini akan dihapus permanen.',
                  );
                  if (!ok || !context.mounted) return;
                  final repo = context.repo;
                  Navigator.pop(context);
                  await repo.deleteJournal(widget.trip.id, widget.entry!.id);
                },
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
            const Spacer(),
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}
