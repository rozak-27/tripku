import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/destinations.dart';
import '../../models/trip.dart';
import '../../models/trip_items.dart';
import '../../services/pdf_export_service.dart';
import '../../services/trip_repository.dart';
import '../../services/weather_service.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/add_trip_sheet.dart';
import '../../widgets/ai_itinerary_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/flat_icons.dart';
import '../../widgets/glass_tokens.dart';
import '../../widgets/stitch_ui.dart';
import 'tabs/budget_tab.dart';
import 'tabs/checklist_tab.dart';
import 'tabs/itinerary_tab.dart';
import 'tabs/overview_tab.dart';

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({
    super.key,
    required this.tripId,
    this.initialTab = 0,
  });

  final String tripId;
  final int initialTab;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  // Seluruh stream dibuat satu kali di initState agar pindah tab tidak pernah
  // berlangganan ulang (hemat baca Firestore & bebas kedip).
  late final Stream<Trip?> _tripStream;
  late final Stream<List<ItineraryItem>> _itineraryStream;
  late final Stream<List<Expense>> _expensesStream;
  late final Stream<List<ChecklistItem>> _checklistStream;
  late final Stream<List<TripDocument>> _docsStream;
  late final Stream<List<JournalEntry>> _journalStream;

  final _scrollController = ScrollController();
  late int _tabIndex;
  bool _collapsed = false;
  Future<WeatherForecastResult?>? _weatherFuture;
  String _weatherKey = '';

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 3);
    final repo = context.repo;
    _tripStream = repo.watchTrip(widget.tripId);
    _itineraryStream = repo.watchItinerary(widget.tripId);
    _expensesStream = repo.watchExpenses(widget.tripId);
    _checklistStream = repo.watchChecklist(widget.tripId);
    _docsStream = repo.watchDocuments(widget.tripId);
    _journalStream = repo.watchJournal(widget.tripId);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 170;
    if (next != _collapsed) setState(() => _collapsed = next);
  }

  void _ensureWeather(Trip t) {
    final key =
        '${t.destination}|${t.startDate.toIso8601String()}|${t.endDate.toIso8601String()}';
    if (key == _weatherKey) return;
    _weatherKey = key;
    _weatherFuture = WeatherService.fetchTripWeather(
      destination: t.destination,
      startDate: t.startDate,
      endDate: t.endDate,
      lat: t.lat,
      lng: t.lng,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onTopRightAdd(Trip trip, int itineraryCount) async {
    switch (_tabIndex) {
      case 0:
        await showAddOrEditTripSheet(context, trip: trip);
      case 1:
        // Menu "+" di tab Itinerary: Tambah agenda manual atau Buat jadwal dengan AI
        final choice = await showStitchBottomSheet<String>(
          context: context,
          builder: (ctx) => SheetScaffold(
            title: 'Tambah jadwal',
            children: [
              StitchSegmentedList(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(ctx, 'manual'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.add_rounded,
                              color: Theme.of(ctx).colorScheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('Tambah agenda',
                                style: Theme.of(ctx).textTheme.labelLarge),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color:
                                  Theme.of(ctx).colorScheme.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx, 'ai'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const CoreFlatIcon(FlatIconType.compass, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('Buat jadwal dengan AI',
                                style: Theme.of(ctx).textTheme.labelLarge),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color:
                                  Theme.of(ctx).colorScheme.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        if (!mounted || choice == null) return;
        if (choice == 'manual') {
          await openItineraryFormSheet(
            context,
            trip: trip,
            initialDay: trip.startDate,
          );
        } else if (choice == 'ai') {
          await openAiItinerarySheet(
            context,
            trip: trip,
            existingCount: itineraryCount,
          );
        }
      case 2:
        await openExpenseFormSheet(context, trip: trip);
      case 3:
        await openChecklistAddSheet(context, trip: trip);
    }
  }

  Future<void> _exportPdf({
    required Trip trip,
    required List<ItineraryItem> itinerary,
    required List<Expense> expenses,
    required List<ChecklistItem> checklist,
  }) async {
    try {
      await PdfExportService.exportAndShareTrip(
        trip: trip,
        itinerary: itinerary,
        expenses: expenses,
        checklist: checklist,
      );
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal membuat PDF: $e');
    }
  }

  Future<void> _deleteTrip(Trip trip) async {
    final repo = context.repo;
    final ok = await confirmDialog(
      context,
      title: 'Hapus trip?',
      message: '"${trip.title}" beserta seluruh data di dalamnya akan dihapus.',
    );
    if (!ok || !mounted) return;
    Navigator.pop(context);
    await repo.deleteTrip(trip.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final topPad = padding.top;
    final bottomPad = padding.bottom;

    final statusBarStyle = !_collapsed
        ? SystemUiOverlayStyle.light
        : (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyle,
      child: StreamBuilder<Trip?>(
        stream: _tripStream,
        builder: (context, tripSnap) {
          if (tripSnap.connectionState == ConnectionState.waiting &&
              !tripSnap.hasData) {
            return Scaffold(
              body: AmbientBackground(
                child: LoadingOrError(snapshot: tripSnap),
              ),
            );
          }
          final trip = tripSnap.data;
          if (trip == null) {
            return Scaffold(
              appBar: AppBar(backgroundColor: Colors.transparent),
              body: const AmbientBackground(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Trip tidak ditemukan',
                ),
              ),
            );
          }

          _ensureWeather(trip);
          final coverUrl = trip.coverImageUrl.isNotEmpty
              ? trip.coverImageUrl
              : coverUrlForTrip(trip.destination);
          final topBarHeight = topPad + 60.0;

          final collapsedBg = GlassTokens.glassEnabled
              ? Colors.white.withValues(
                  alpha: isDark ? GlassTokens.fillDark : GlassTokens.fillLight,
                )
              : scheme.surfaceContainer;
          final collapsedBorder = GlassTokens.glassEnabled
              ? Colors.white.withValues(
                  alpha:
                      isDark ? GlassTokens.borderDark : GlassTokens.borderLight,
                )
              : scheme.outlineVariant.withValues(alpha: 0.45);

          return Scaffold(
            body: AmbientBackground(
              child: MobileFrame(
                child: StreamBuilder<List<ItineraryItem>>(
                  stream: _itineraryStream,
                  builder: (context, itinSnap) {
                    final itinerary = itinSnap.data ?? const <ItineraryItem>[];

                    // Header foto tetap memakai glass putih opacity 0.25 untuk tombol
                    Widget topBar = AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 8),
                      decoration: BoxDecoration(
                        color: _collapsed ? collapsedBg : Colors.transparent,
                        border: Border(
                          bottom: BorderSide(
                            color:
                                _collapsed ? collapsedBorder : Colors.transparent,
                            width: GlassTokens.borderWidth,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          StitchGlassIconButton(
                            icon: Icons.arrow_back_rounded,
                            size: 44,
                            overPhoto: !_collapsed,
                            enableBlur: !_collapsed,
                            tooltip: 'Kembali ke Trip Saya',
                            onTap: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 220),
                              opacity: _collapsed ? 1 : 0,
                              child: Text(
                                trip.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontSize: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StitchGlassIconButton(
                            icon: Icons.edit_outlined,
                            size: 44,
                            overPhoto: !_collapsed,
                            enableBlur: !_collapsed,
                            tooltip: 'Edit info trip',
                            onTap: () =>
                                showAddOrEditTripSheet(context, trip: trip),
                          ),
                        ],
                      ),
                    );

                    if (_collapsed && GlassTokens.glassEnabled) {
                      topBar = RepaintBoundary(
                        child: ClipRect(
                          child: BackdropFilter.grouped(
                            filter: ImageFilter.blur(
                              sigmaX: GlassTokens.blurSigma,
                              sigmaY: GlassTokens.blurSigma,
                            ),
                            child: topBar,
                          ),
                        ),
                      );
                    }

                    return StreamBuilder<List<Expense>>(
                      stream: _expensesStream,
                      builder: (context, expSnap) {
                        final expenses = expSnap.data ?? const <Expense>[];
                        return StreamBuilder<List<ChecklistItem>>(
                          stream: _checklistStream,
                          builder: (context, checkSnap) {
                            final checklist =
                                checkSnap.data ?? const <ChecklistItem>[];
                            return Stack(
                              children: [
                                CustomScrollView(
                                  controller: _scrollController,
                                  slivers: [
                                    SliverToBoxAdapter(
                                      child: SizedBox(
                                        height: 240 + topPad,
                                        width: double.infinity,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ColoredBox(
                                                color: scheme.primaryContainer),
                                            Image.network(
                                              coverUrl,
                                              fit: BoxFit.cover,
                                              cacheWidth: 960,
                                              errorBuilder: (_, _, _) => Center(
                                                child: Icon(
                                                  resolveTripIconData(
                                                      trip.emoji),
                                                  size: 64,
                                                  color: scheme.primary
                                                      .withValues(alpha: 0.35),
                                                ),
                                              ),
                                            ),
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  stops: [0.55, 1.0],
                                                  colors: [
                                                    Colors.transparent,
                                                    Color(0x8C000000),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 16,
                                              right: 16,
                                              bottom: 16,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    trip.title,
                                                    style: theme.textTheme
                                                        .headlineMedium
                                                        ?.copyWith(
                                                            color:
                                                                Colors.white),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${fmtRange(trip.startDate, trip.endDate)} · ${trip.durationDays} hari',
                                                    style: theme
                                                        .textTheme.bodyMedium
                                                        ?.copyWith(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.85),
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    SliverPersistentHeader(
                                      pinned: true,
                                      delegate: _StickyCapsuleTabsDelegate(
                                        topInset: _collapsed ? topBarHeight : 0,
                                        selectedIndex: _tabIndex,
                                        onSelect: (i) =>
                                            setState(() => _tabIndex = i),
                                      ),
                                    ),

                                    SliverPadding(
                                      padding: EdgeInsets.fromLTRB(
                                          16, 16, 16, 108 + bottomPad),
                                      sliver: SliverToBoxAdapter(
                                        child: switch (_tabIndex) {
                                          0 => OverviewTab(
                                              trip: trip,
                                              itinerary: itinerary,
                                              expenses: expenses,
                                              checklist: checklist,
                                              documentsStream: _docsStream,
                                              journalStream: _journalStream,
                                              weatherFuture: _weatherFuture,
                                              onSelectTab: (i) =>
                                                  setState(() => _tabIndex = i),
                                              onExportPdf: () => _exportPdf(
                                                trip: trip,
                                                itinerary: itinerary,
                                                expenses: expenses,
                                                checklist: checklist,
                                              ),
                                              onDeleteTrip: () =>
                                                  _deleteTrip(trip),
                                            ),
                                          1 => ItineraryTab(
                                              trip: trip,
                                              items: itinerary,
                                            ),
                                          2 => BudgetTab(
                                              trip: trip,
                                              expenses: expenses,
                                            ),
                                          _ => ChecklistTab(
                                              trip: trip,
                                              items: checklist,
                                            ),
                                        },
                                      ),
                                    ),
                                  ],
                                ),

                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: topBar,
                                ),
                                if (_tabIndex != 0)
                                  Positioned(
                                    right: 16,
                                    bottom: bottomPad + 16,
                                    child: FloatingActionButton.extended(
                                      heroTag: 'trip-detail-fab-$_tabIndex',
                                      backgroundColor: scheme.primary,
                                      foregroundColor: scheme.onPrimary,
                                      elevation: 3,
                                      onPressed: () =>
                                          _onTopRightAdd(trip, itinerary.length),
                                      icon: const Icon(Icons.add_rounded),
                                      label: Text(
                                        switch (_tabIndex) {
                                          1 => 'Agenda',
                                          2 => 'Pengeluaran',
                                          _ => 'Barang',
                                        },
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(color: scheme.onPrimary),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StickyCapsuleTabsDelegate extends SliverPersistentHeaderDelegate {
  _StickyCapsuleTabsDelegate({
    required this.topInset,
    required this.selectedIndex,
    required this.onSelect,
  });

  final double topInset;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _labels = ['Ringkasan', 'Jadwal', 'Biaya', 'Barang'];

  @override
  double get minExtent => 72 + topInset;

  @override
  double get maxExtent => 72 + topInset;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final scaledTwelve = MediaQuery.textScalerOf(context).scale(12);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 4),
      child: Align(
        alignment: Alignment.center,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useScrollable =
                scaledTwelve > 14.0 || constraints.maxWidth < 340;

            Widget buildPill(int i) {
              final active = selectedIndex == i;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(
                      horizontal: useScrollable ? 16 : 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? semantic.inkPill : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: active
                          ? semantic.onInkPill
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            }

            // Segmented tab Detail Perjalanan memakai GlassContainer standar
            return GlassContainer(
              borderRadius: BorderRadius.circular(999),
              enableBlur: true,
              padding: const EdgeInsets.all(4),
              child: useScrollable
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _labels.length; i++) buildPill(i),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        for (var i = 0; i < _labels.length; i++)
                          Expanded(child: buildPill(i)),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCapsuleTabsDelegate oldDelegate) {
    return oldDelegate.topInset != topInset ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
