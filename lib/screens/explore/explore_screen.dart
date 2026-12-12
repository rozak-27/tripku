import 'package:flutter/material.dart';

import '../../data/destinations.dart';
import '../../models/trip_items.dart';
import '../../services/trip_repository.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import 'destination_detail_screen.dart';

Future<void> showWishlistTargetSheet(
  BuildContext context, {
  required Destination destination,
  WishlistItem? current,
}) async {
  await showStitchBottomSheet<void>(
    context: context,
    builder: (_) => _WishlistFormSheet(destination: destination, item: current),
  );
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.standalone = false});

  /// Jika `true`, dibuka sebagai halaman penuh dari tautan "Lihat semua" di Beranda.
  final bool standalone;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _wishlistFilter = 'Wishlist';

  late final Stream<Map<String, WishlistItem>> _wishlist;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _category = 'Semua';

  @override
  void initState() {
    super.initState();
    _wishlist = context.repo.watchWishlist();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilter() {
    setState(() {
      _searchCtrl.clear();
      _query = '';
      _category = 'Semua';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<Map<String, WishlistItem>>(
      stream: _wishlist,
      builder: (context, snap) {
        final wishMap = snap.data ?? const <String, WishlistItem>{};
        final trimmedQuery = _query.trim();
        final results = destinations.where((d) {
          final okCategory = _category == _wishlistFilter
              ? wishMap.containsKey(d.id)
              : d.hasCategory(_category);
          return okCategory &&
              (trimmedQuery.isEmpty || d.matches(trimmedQuery));
        }).toList();

        final isWishlistEmpty =
            _category == _wishlistFilter && wishMap.isEmpty && trimmedQuery.isEmpty;

        final content = StitchMainPageShell(
          title: 'Jelajah',
          showBackButton: widget.standalone,
          headerExtra: GlassContainer(
            borderRadius: BorderRadius.circular(999),
            dense: true,
            enableBlur: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded,
                        size: 24, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        style: theme.textTheme.bodyLarge,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: 'Cari kota atau destinasi',
                          hintStyle: theme.textTheme.bodyLarge
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final c in [
                    ...destinationCategories,
                    _wishlistFilter,
                  ]) ...[
                    StitchFilterChip(
                      label: c == _wishlistFilter && wishMap.isNotEmpty
                          ? '$c (${wishMap.length})'
                          : c,
                      selected: _category == c,
                      onTap: () => setState(() => _category = c),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (results.isEmpty)
              EmptyState(
                icon: isWishlistEmpty
                    ? Icons.favorite_border_rounded
                    : Icons.search_off_rounded,
                title: isWishlistEmpty
                    ? 'Belum ada destinasi di wishlist'
                    : 'Destinasi tidak ditemukan',
                message: isWishlistEmpty
                    ? 'Ketuk ikon hati pada halaman destinasi untuk menyimpan target liburanmu.'
                    : null,
                action: FilledButton(
                  onPressed: _resetFilter,
                  child: Text(
                      isWishlistEmpty ? 'Lihat semua destinasi' : 'Reset filter'),
                ),
              )
            else ...[
              StitchSectionHeader(
                title: _category == _wishlistFilter
                    ? 'Target wishlist'
                    : 'Destinasi populer',
                trailingText: '${results.length} destinasi',
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < results.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _StitchDestinationRow(
                  destination: results[i],
                  wishlist: wishMap[results[i].id],
                  showWishlistSubtitle: _category == _wishlistFilter,
                ),
              ],
            ],
          ],
        );

        if (widget.standalone) {
          return Scaffold(body: AmbientBackground(child: content));
        }
        return content;
      },
    );
  }
}

class _StitchDestinationRow extends StatelessWidget {
  const _StitchDestinationRow({
    required this.destination,
    required this.wishlist,
    required this.showWishlistSubtitle,
  });

  final Destination destination;
  final WishlistItem? wishlist;
  final bool showWishlistSubtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final iconData = resolveTripIconData(destination.iconKey);

    final subtitle = (showWishlistSubtitle &&
            wishlist != null &&
            wishlist!.targetBudget > 0)
        ? '${rupiah(wishlist!.savedAmount)} dari ${rupiah(wishlist!.targetBudget)} · ${(wishlist!.progress * 100).round()}%'
        : destination.stitchSubtitle;

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DestinationDetailScreen(destination: destination),
        ),
      );
    }

    return GlassContainer(
      borderRadius: BorderRadius.circular(20),
      showShadow: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: openDetail,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: scheme.primaryContainer),
                      if (destination.imageUrl.isNotEmpty)
                        Image.network(
                          destination.imageUrl,
                          fit: BoxFit.cover,
                          cacheWidth: 240,
                          errorBuilder: (_, _, _) => Icon(
                            iconData,
                            size: 28,
                            color: scheme.primary,
                          ),
                        )
                      else
                        Icon(iconData, size: 28, color: scheme.primary),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mulai ${rupiah(destination.dailyCost)}/hari',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.statusWarning,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: wishlist != null
                    ? 'Hapus dari wishlist'
                    : 'Simpan ke wishlist',
                constraints:
                    const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () =>
                    context.repo.setFavorite(destination.id, wishlist == null),
                icon: Icon(
                  wishlist != null
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: wishlist != null
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WishlistFormSheet extends StatefulWidget {
  const _WishlistFormSheet({required this.destination, this.item});
  final Destination destination;
  final WishlistItem? item;

  @override
  State<_WishlistFormSheet> createState() => _WishlistFormSheetState();
}

class _WishlistFormSheetState extends State<_WishlistFormSheet> {
  late final TextEditingController _target;
  late final TextEditingController _saved;
  late final TextEditingController _note;
  DateTime? _targetDate;
  bool _saving = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    final defaultTarget = (widget.destination.dailyCost * 3).round();
    _target = TextEditingController(
      text: (i != null && i.targetBudget > 0)
          ? formatThousands(i.targetBudget)
          : formatThousands(defaultTarget),
    );
    _saved = TextEditingController(
      text: (i != null && i.savedAmount > 0)
          ? formatThousands(i.savedAmount)
          : '',
    );
    _note = TextEditingController(text: i?.note ?? '');
    _targetDate = i?.targetDate;
  }

  @override
  void dispose() {
    _target.dispose();
    _saved.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final targetVal = parseRupiahInt(_target.text);
    final savedVal = parseRupiahInt(_saved.text);
    if (targetVal > 0 && savedVal > targetVal) {
      setState(() => _inlineError = 'Dana terkumpul tidak boleh melebihi target dana.');
      return;
    }
    setState(() {
      _saving = true;
      _inlineError = null;
    });
    await context.repo.saveWishlist(WishlistItem(
      destinationId: widget.destination.id,
      targetDate: _targetDate,
      targetBudget: targetVal.toDouble(),
      savedAmount: savedVal.toDouble(),
      note: _note.text.trim(),
    ));
    if (mounted) {
      showSnack(context, 'Target tabungan disimpan.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SheetScaffold(
      title: 'Wishlist ${widget.destination.name}',
      children: [
        StitchSegmentedList(
          children: [
            StitchModalFieldRow(
              label: 'Target waktu',
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _targetDate ?? now.add(const Duration(days: 60)),
                  firstDate: now,
                  lastDate: DateTime(now.year + 10),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
              child: Text(
                _targetDate == null ? 'Pilih tanggal' : fmtDate(_targetDate!),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: _targetDate == null ? scheme.outline : scheme.onSurface,
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Target dana',
              child: TextField(
                controller: _target,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: '0',
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Terkumpul',
              child: TextField(
                controller: _saved,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (_) {
                  if (_inlineError != null) setState(() => _inlineError = null);
                },
                style: theme.textTheme.bodyLarge,
                decoration: const InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: '0',
                ),
              ),
            ),
            StitchModalFieldRow(
              label: 'Catatan',
              child: TextField(
                controller: _note,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: 'Opsional',
                  hintStyle:
                      theme.textTheme.bodyLarge?.copyWith(color: scheme.outline),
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
            if (widget.item != null)
              TextButton(
                onPressed: _saving
                    ? null
                    : () async {
                        await context.repo
                            .setFavorite(widget.destination.id, false);
                        if (context.mounted) {
                          showSnack(context, 'Dihapus dari wishlist.');
                          Navigator.pop(context);
                        }
                      },
                child: Text(
                  'Hapus',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: scheme.error),
                ),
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
