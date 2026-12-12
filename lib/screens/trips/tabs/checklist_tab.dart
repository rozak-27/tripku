import 'package:flutter/material.dart';

import '../../../data/destinations.dart';
import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/trip_repository.dart';
import '../../../utils/categories.dart';
import '../../../widgets/common.dart';
import '../../../widgets/stitch_ui.dart';
import 'documents_tab.dart';

Future<void> openChecklistAddSheet(
  BuildContext context, {
  required Trip trip,
}) {
  return showStitchBottomSheet<void>(
    context: context,
    builder: (_) => _ChecklistAddSheet(trip: trip),
  );
}

class ChecklistTab extends StatefulWidget {
  const ChecklistTab({
    super.key,
    required this.trip,
    required this.items,
  });

  final Trip trip;
  final List<ChecklistItem> items;

  @override
  State<ChecklistTab> createState() => _ChecklistTabState();
}

class _ChecklistTabState extends State<ChecklistTab> {
  bool _applyingTemplate = false;

  static bool _isDocItem(String title) {
    final l = title.toLowerCase();
    return l.contains('ktp') ||
        l.contains('identitas') ||
        l.contains('paspor') ||
        l.contains('tiket') ||
        l.contains('booking') ||
        l.contains('visa') ||
        l.contains('asuransi') ||
        l.contains('kartu') ||
        l.contains('dokumen');
  }

  Future<void> _applyTemplate(String key) async {
    if (_applyingTemplate) return;
    _applyingTemplate = true;
    try {
      final source = checklistTemplates[key] ?? defaultChecklist;
      final haveIds = widget.items.map((e) => e.id).toSet();
      final haveTitles =
          widget.items.map((e) => e.title.trim().toLowerCase()).toSet();

      final toAdd = source.where((t) {
        final slugId = TripRepository.slugifyTemplateId(t);
        return !haveIds.contains(slugId) &&
            !haveTitles.contains(t.trim().toLowerCase());
      }).toList();

      if (toAdd.isEmpty) {
        if (mounted) showSnack(context, 'Item template "$key" sudah lengkap.');
        return;
      }
      await context.repo.addChecklistItems(
        widget.trip.id,
        toAdd,
        deterministicIds: true,
      );
      if (mounted) {
        showSnack(context, '${toAdd.length} barang dari template $key ditambahkan.');
      }
    } finally {
      _applyingTemplate = false;
    }
  }

  Future<void> _deleteWithUndo(ChecklistItem item) async {
    final repo = context.repo;
    final tripId = widget.trip.id;
    await repo.deleteChecklist(tripId, item.id);
    if (!mounted) return;
    showUndoSnack(
      context,
      message: '"${item.title}" dihapus',
      onUndo: () => repo.saveChecklistItem(tripId, item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripId = widget.trip.id;
    final items = widget.items;
    final suggested =
        findDestinationByText(widget.trip.destination)?.checklistType;
    final doneCount = items.where((i) => i.done).length;

    final docItems = items.where((i) => _isDocItem(i.title)).toList();
    final gearItems = items.where((i) => !_isDocItem(i.title)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tambah cepat dari template:',
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final key in checklistTemplates.keys) ...[
                StitchFilterChip(
                  label: key == suggested ? '+ $key (Disarankan)' : '+ $key',
                  selected: false,
                  onTap: () => _applyTemplate(key),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DocumentsScreen(trip: widget.trip),
              ),
            ),
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: const Text('Buka lampiran tiket & dokumen'),
          ),
        ),
        const SizedBox(height: 20),

        if (items.isEmpty)
          EmptyState(
            icon: Icons.checklist_rounded,
            title: 'Belum ada checklist',
            action: FilledButton(
              onPressed: () =>
                  openChecklistAddSheet(context, trip: widget.trip),
              child: const Text('Tambah item'),
            ),
          )
        else ...[
          if (docItems.isNotEmpty) ...[
            StitchSectionHeader(
              title: 'Dokumen dan tiket',
              trailingText: '$doneCount dari ${items.length} siap',
            ),
            const SizedBox(height: 8),
            StitchSegmentedList(
              children: [
                for (final item in docItems)
                  _StitchCheckRow(
                    item: item,
                    onToggle: (v) =>
                        context.repo.toggleChecklist(tripId, item.id, v),
                    onDelete: () => _deleteWithUndo(item),
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],

          if (gearItems.isNotEmpty) ...[
            StitchSectionHeader(
              title: 'Perlengkapan',
              trailingText: docItems.isEmpty
                  ? '$doneCount dari ${items.length} siap'
                  : null,
            ),
            const SizedBox(height: 8),
            StitchSegmentedList(
              enableBlur: docItems.isEmpty,
              children: [
                for (final item in gearItems)
                  _StitchCheckRow(
                    item: item,
                    onToggle: (v) =>
                        context.repo.toggleChecklist(tripId, item.id, v),
                    onDelete: () => _deleteWithUndo(item),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _StitchCheckRow extends StatelessWidget {
  const _StitchCheckRow({
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  final ChecklistItem item;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: scheme.errorContainer,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Icon(Icons.delete_outline_rounded,
                color: scheme.onErrorContainer),
          ),
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: () => onToggle(!item.done),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: item.done,
                    activeColor: scheme.primary,
                    onChanged: (v) => onToggle(v ?? false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: item.done
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                      decoration:
                          item.done ? TextDecoration.lineThrough : null,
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
}

class _ChecklistAddSheet extends StatefulWidget {
  const _ChecklistAddSheet({required this.trip});
  final Trip trip;

  @override
  State<_ChecklistAddSheet> createState() => _ChecklistAddSheetState();
}

class _ChecklistAddSheetState extends State<_ChecklistAddSheet> {
  final _input = TextEditingController();
  bool _saving = false;
  String? _inlineError;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save({bool keepOpen = false}) async {
    if (_saving) return;
    final text = _input.text.trim();
    if (text.isEmpty) {
      setState(() => _inlineError = 'Masukkan nama barang.');
      return;
    }
    setState(() {
      _saving = true;
      _inlineError = null;
    });
    await context.repo.addChecklistItems(widget.trip.id, [text]);
    if (!mounted) return;
    if (keepOpen) {
      _input.clear();
      setState(() => _saving = false);
      showSnack(context, '"$text" ditambahkan.');
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SheetScaffold(
      title: 'Tambah item checklist',
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Barang',
              child: TextField(
                controller: _input,
                autofocus: true,
                textAlign: TextAlign.end,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                onSubmitted: (_) => _save(),
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Jaket gunung',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
          ],
        ),
        if (_inlineError != null) ...[
          const SizedBox(height: 8),
          Text(
            _inlineError!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text('Batal',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: scheme.primary)),
            ),
            OutlinedButton(
              onPressed: _saving ? null : () => _save(keepOpen: true),
              child: const Text('Simpan & tambah lagi'),
            ),
            FilledButton(
              onPressed: _saving ? null : () => _save(),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ],
    );
  }
}
