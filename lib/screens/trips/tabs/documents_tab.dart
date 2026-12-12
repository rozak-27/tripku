import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/trip.dart';
import '../../../models/trip_items.dart';
import '../../../services/trip_repository.dart';
import '../../../utils/attachment_helper.dart';
import '../../../utils/categories.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import '../../../widgets/glass_tokens.dart';
import '../../../widgets/stitch_ui.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Dokumen dan tiket'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StitchGlassIconButton(
              icon: Icons.add_rounded,
              size: 40,
              onTap: () => showStitchBottomSheet<void>(
                context: context,
                builder: (_) => DocumentFormSheet(trip: trip),
              ),
            ),
          ),
        ],
      ),
      body: AmbientBackground(
        child: MobileFrame(child: DocumentsTab(trip: trip)),
      ),
    );
  }
}

class DocumentsTab extends StatefulWidget {
  const DocumentsTab({super.key, required this.trip});
  final Trip trip;

  @override
  State<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<DocumentsTab> {
  late final Stream<List<TripDocument>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.repo.watchDocuments(widget.trip.id);
  }

  void _openForm([TripDocument? doc]) {
    showStitchBottomSheet<void>(
      context: context,
      builder: (_) => DocumentFormSheet(trip: widget.trip, document: doc),
    );
  }

  Future<void> _previewAttachment(TripDocument doc) async {
    if (!doc.hasAttachment) return;
    final bytes = base64Decode(doc.fileBase64);
    if (doc.isImage) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(doc.title),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      await Printing.layoutPdf(
        name: doc.fileName.isNotEmpty ? doc.fileName : '${doc.title}.pdf',
        onLayout: (_) async => bytes,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<List<TripDocument>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return LoadingOrError(snapshot: snap);
        final docs = snap.data!;
        if (docs.isEmpty) {
          return EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: 'Belum ada dokumen atau tiket',
            action: FilledButton(
              onPressed: _openForm,
              child: const Text('Tambah dokumen'),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            StitchSectionHeader(
              title: 'Tersimpan offline',
              trailingText: '${docs.length} dokumen',
            ),
            const SizedBox(height: 8),
            StitchSegmentedList(
              children: [
                for (final doc in docs)
                  InkWell(
                    onTap: () => _openForm(doc),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            categoryOf(documentCategories, doc.category).icon,
                            size: 24,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(doc.title,
                                    style: theme.textTheme.labelLarge),
                                Text(
                                  [
                                    categoryOf(documentCategories, doc.category)
                                        .label,
                                    if (doc.bookingCode.isNotEmpty)
                                      'Kode ${doc.bookingCode}',
                                    if (doc.date != null)
                                      fmtShortDate(doc.date!),
                                  ].join(' · '),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          if (doc.bookingCode.isNotEmpty)
                            IconButton(
                              tooltip: 'Salin kode booking',
                              onPressed: () {
                                Clipboard.setData(
                                    ClipboardData(text: doc.bookingCode));
                                showSnack(context, 'Kode booking disalin');
                              },
                              icon: Icon(Icons.copy_rounded,
                                  size: 20, color: scheme.onSurfaceVariant),
                            ),
                          if (doc.hasAttachment)
                            IconButton(
                              tooltip: 'Buka lampiran',
                              onPressed: () => _previewAttachment(doc),
                              icon: Icon(
                                doc.isImage
                                    ? Icons.image_outlined
                                    : Icons.picture_as_pdf_outlined,
                                color: scheme.primary,
                              ),
                            )
                          else if (doc.externalUrl.isNotEmpty)
                            IconButton(
                              tooltip: 'Buka tautan',
                              onPressed: () async {
                                final uri = Uri.tryParse(doc.externalUrl.trim());
                                if (uri == null ||
                                    (uri.scheme != 'https' &&
                                        uri.scheme != 'http')) {
                                  showSnack(context,
                                      'Tautan tidak dapat dibuka. Pastikan diawali https://.');
                                  return;
                                }
                                try {
                                  final ok = await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                  if (!ok && context.mounted) {
                                    showSnack(context,
                                        'Tautan tidak dapat dibuka. Pastikan diawali https://.');
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    showSnack(context,
                                        'Tautan tidak dapat dibuka. Pastikan diawali https://.');
                                  }
                                }
                              },
                              icon: Icon(Icons.open_in_new_rounded,
                                  color: scheme.primary),
                            )
                          else
                            Icon(Icons.chevron_right_rounded,
                                color: scheme.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class DocumentFormSheet extends StatefulWidget {
  const DocumentFormSheet({super.key, required this.trip, this.document});
  final Trip trip;
  final TripDocument? document;

  @override
  State<DocumentFormSheet> createState() => _DocumentFormSheetState();
}

class _DocumentFormSheetState extends State<DocumentFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _code;
  late final TextEditingController _url;
  late String _category;
  DateTime? _date;
  String _fileName = '';
  String _fileMime = '';
  String _fileBase64 = '';
  bool _saving = false;
  String? _inlineError;

  bool get _isEdit => widget.document != null;

  @override
  void initState() {
    super.initState();
    final d = widget.document;
    _title = TextEditingController(text: d?.title ?? '');
    _code = TextEditingController(text: d?.bookingCode ?? '');
    _url = TextEditingController(text: d?.externalUrl ?? '');
    _category = d?.category ?? 'flight';
    _date = d?.date ?? widget.trip.startDate;
    _fileName = d?.fileName ?? '';
    _fileMime = d?.fileMime ?? '';
    _fileBase64 = d?.fileBase64 ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final picked = await AttachmentHelper.pickDocumentOrImage();
      if (picked == null || !mounted) return;
      setState(() {
        _fileName = picked.name;
        _fileMime = picked.mime;
        _fileBase64 = picked.base64Data;
      });
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _inlineError = 'Nama dokumen wajib diisi.');
      return;
    }
    final cleanUrl = _url.text.trim();
    if (cleanUrl.isNotEmpty) {
      final uri = Uri.tryParse(cleanUrl);
      if (uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          uri.host.isEmpty) {
        setState(() => _inlineError =
            'Format tautan tidak valid. Pastikan diawali https://.');
        return;
      }
    }
    setState(() {
      _saving = true;
      _inlineError = null;
    });
    try {
      await context.repo.saveDocument(
        widget.trip.id,
        TripDocument(
          id: widget.document?.id ?? '',
          title: _title.text.trim(),
          category: _category,
          bookingCode: _code.text.trim(),
          date: _date,
          externalUrl: cleanUrl,
          fileName: _fileName,
          fileMime: _fileMime,
          fileBase64: _fileBase64,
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
      title: _isEdit ? 'Edit dokumen' : 'Tambah dokumen',
      children: [
        Text(
          'Jenis dokumen',
          style: theme.textTheme.labelMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in documentCategories) ...[
                StitchFilterChip(
                  label: c.label,
                  icon: c.icon,
                  selected: _category == c.key,
                  onTap: () => setState(() => _category = c.key),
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
              label: 'Nama',
              child: TextField(
                controller: _title,
                textAlign: TextAlign.end,
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Contoh: Kereta Taksaka',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Kode booking',
              child: TextField(
                controller: _code,
                textAlign: TextAlign.end,
                textCapitalization: TextCapitalization.characters,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Opsional',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Lampiran',
              onTap: _pickFile,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      _fileBase64.isEmpty ? 'Pilih foto / PDF' : _fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: _fileBase64.isEmpty
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (_fileBase64.isNotEmpty)
                    IconButton(
                      tooltip: 'Lepas lampiran',
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() {
                        _fileName = '';
                        _fileMime = '';
                        _fileBase64 = '';
                      }),
                      icon: Icon(Icons.close_rounded,
                          size: 18, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            StitchModalFieldRow(
              label: 'Tautan',
              child: TextField(
                controller: _url,
                textAlign: TextAlign.end,
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'https://... (opsional)',
                  hintStyle: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.outline),
                ),
              ),
            ),
          ],
        ),
        if (_inlineError != null) ...[
          const SizedBox(height: 10),
          Text(
            _inlineError!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            if (_isEdit)
              IconButton(
                tooltip: 'Hapus dokumen',
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: 'Hapus dokumen ini?',
                    message: 'Dokumen dan lampirannya akan dihapus permanen.',
                  );
                  if (!ok || !context.mounted) return;
                  final repo = context.repo;
                  Navigator.pop(context);
                  await repo.deleteDocument(
                      widget.trip.id, widget.document!.id);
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
