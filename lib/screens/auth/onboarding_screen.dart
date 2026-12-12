import 'package:flutter/material.dart';

import '../../widgets/chunky_button.dart';
import '../../widgets/flat_icons.dart';
import '../../widgets/travel_mascots.dart';

const _duoSky = Color(0xFF1CB0F6);
const _duoSkyDark = Color(0xFF1899D6);
const _duoGreen = Color(0xFF58CC02);

/// Header progres Duolingo bersama untuk 3 langkah onboarding traveler.
class _OnboardingProgressHeader extends StatelessWidget {
  const _OnboardingProgressHeader({
    required this.step,
    required this.totalSteps,
    required this.title,
    required this.onBack,
  });

  final int step;
  final int totalSteps;
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = step / totalSteps;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Kembali',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onBack,
                icon: Icon(Icons.arrow_back_rounded, color: scheme.onSurface),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 12,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: _duoGreen,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$step/$totalSteps',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              title,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Langkah 1: Berangkat dari mana? (pencarian kota + daftar kota besar di bawahnya).
class OnboardingOriginScreen extends StatefulWidget {
  const OnboardingOriginScreen({
    super.key,
    required this.initialOrigin,
    required this.onBack,
    required this.onSelectOrigin,
  });

  final String initialOrigin;
  final VoidCallback onBack;
  final ValueChanged<String> onSelectOrigin;

  @override
  State<OnboardingOriginScreen> createState() => _OnboardingOriginScreenState();
}

class _OnboardingOriginScreenState extends State<OnboardingOriginScreen> {
  static const _majorCities = <(String city, String area)>[
    ('Jakarta', 'DKI Jakarta · Bandara CGK / HLP'),
    ('Surabaya', 'Jawa Timur · Bandara SUB'),
    ('Bandung', 'Jawa Barat · Stasiun Bandung / Whoosh'),
    ('Medan', 'Sumatera Utara · Bandara KNO'),
    ('Yogyakarta', 'DI Yogyakarta · Bandara YIA'),
    ('Semarang', 'Jawa Tengah · Bandara SRG'),
    ('Makassar', 'Sulawesi Selatan · Bandara UPG'),
    ('Denpasar', 'Bali · Bandara DPS'),
    ('Palembang', 'Sumatera Selatan · Bandara PLM'),
    ('Balikpapan', 'Kalimantan Timur · Bandara BPN'),
  ];

  late final TextEditingController _searchCtrl;
  String _selectedCity = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.initialOrigin);
    _selectedCity = widget.initialOrigin;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final bg = isDark ? scheme.surface : Colors.white;
    final dividerColor = isDark ? scheme.outlineVariant : const Color(0xFFE5E5E5);
    final query = _searchCtrl.text.trim();
    final filtered = query.isEmpty
        ? _majorCities
        : _majorCities
            .where((c) =>
                c.$1.toLowerCase().contains(query.toLowerCase()) ||
                c.$2.toLowerCase().contains(query.toLowerCase()))
            .toList();
    final effectiveOrigin =
        _selectedCity.isNotEmpty ? _selectedCity : query;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OnboardingProgressHeader(
                  step: 1,
                  totalSteps: 3,
                  title: 'Berangkat dari mana?',
                  onBack: widget.onBack,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: Row(
                    children: [
                      const TravelMascot(TravelMascotRole.pilot, size: 58),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? scheme.surfaceContainer
                                : const Color(0xFFF7F9FC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: dividerColor, width: 1.5),
                          ),
                          child: Text(
                            'Dipakai untuk perkiraan tiket PP dan waktu tempuhmu.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainer
                          : const Color(0xFFF7F9FC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: dividerColor, width: 1.5),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        const CoreFlatIcon(
                          FlatIconType.pin,
                          size: 20,
                          tone: FlatIconTone.blue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (v) => setState(() {
                              _selectedCity = v.trim();
                            }),
                            style: theme.textTheme.bodyLarge,
                            decoration: InputDecoration(
                              filled: false,
                              border: InputBorder.none,
                              hintText: 'Cari kota asal, mis. Jakarta',
                              hintStyle: theme.textTheme.bodyLarge?.copyWith(
                                color: scheme.outline,
                              ),
                            ),
                          ),
                        ),
                        if (query.isNotEmpty)
                          IconButton(
                            tooltip: 'Hapus pencarian',
                            constraints: const BoxConstraints(
                                minWidth: 44, minHeight: 44),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _selectedCity = '');
                            },
                            icon: Icon(Icons.close_rounded,
                                size: 20, color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    children: [
                      if (filtered.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF15344D)
                                : const Color(0xFFDDF4FF),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _duoSky, width: 1.5),
                          ),
                          child: Text(
                            'Kota "$query" akan digunakan sebagai kota asalmu.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? const Color(0xFF7DD3FC)
                                  : _duoSkyDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color:
                                isDark ? scheme.surfaceContainer : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: dividerColor, width: 1.5),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: dividerColor,
                                  ),
                                _CityListRow(
                                  city: filtered[i].$1,
                                  area: filtered[i].$2,
                                  selected: _selectedCity.toLowerCase() ==
                                      filtered[i].$1.toLowerCase(),
                                  onTap: () =>
                                      widget.onSelectOrigin(filtered[i].$1),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: ChunkyButton(
                    label: 'LANJUT',
                    variant: ChunkyButtonVariant.primary,
                    onPressed: effectiveOrigin.isNotEmpty
                        ? () => widget.onSelectOrigin(effectiveOrigin)
                        : null,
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

class _CityListRow extends StatelessWidget {
  const _CityListRow({
    required this.city,
    required this.area,
    required this.selected,
    required this.onTap,
  });

  final String city;
  final String area;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final selectedBg = isDark ? const Color(0xFF15344D) : const Color(0xFFDDF4FF);
    final accent = isDark ? const Color(0xFF7DD3FC) : _duoSkyDark;

    return Material(
      color: selected ? selectedBg : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        city,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        area,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 22, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Langkah 2: Liburan seperti apa yang kamu suka? (pilih banyak).
class OnboardingInterestsScreen extends StatefulWidget {
  const OnboardingInterestsScreen({
    super.key,
    required this.initialInterests,
    required this.onBack,
    required this.onConfirm,
  });

  final Set<String> initialInterests;
  final VoidCallback onBack;
  final ValueChanged<Set<String>> onConfirm;

  @override
  State<OnboardingInterestsScreen> createState() =>
      _OnboardingInterestsScreenState();
}

class _OnboardingInterestsScreenState extends State<OnboardingInterestsScreen> {
  static const _options =
      <(String key, String subtitle, FlatIconType icon, FlatIconTone tone)>[
    ('Pantai', 'Pasir putih, sunset, dan snorkeling', FlatIconType.sun, FlatIconTone.amber),
    ('Gunung', 'Udara sejuk, kawah, dan pendakian', FlatIconType.map, FlatIconTone.green),
    ('Alam', 'Danau, air terjun, dan taman nasional', FlatIconType.compass, FlatIconTone.green),
    ('Budaya', 'Candi, museum, dan tradisi lokal', FlatIconType.landmark, FlatIconTone.purple),
    ('Kota', 'Belanja, kafe, dan ikon perkotaan', FlatIconType.bus, FlatIconTone.blue),
    ('Kuliner', 'Jajanan khas dan restoran legendaris', FlatIconType.note, FlatIconTone.orange),
  ];

  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initialInterests);
  }

  void _toggle(String key) {
    setState(() {
      if (_selected.contains(key)) {
        _selected.remove(key);
      } else {
        _selected.add(key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final bg = isDark ? scheme.surface : Colors.white;
    final dividerColor = isDark ? scheme.outlineVariant : const Color(0xFFE5E5E5);
    final selectedBg = isDark ? const Color(0xFF15344D) : const Color(0xFFDDF4FF);
    final accent = isDark ? const Color(0xFF7DD3FC) : _duoSkyDark;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OnboardingProgressHeader(
                  step: 2,
                  totalSteps: 3,
                  title: 'Liburan seperti apa yang kamu suka?',
                  onBack: widget.onBack,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: Row(
                    children: [
                      const TravelMascot(TravelMascotRole.explorer, size: 58),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? scheme.surfaceContainer
                                : const Color(0xFFF7F9FC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: dividerColor, width: 1.5),
                          ),
                          child: Text(
                            'Boleh pilih lebih dari satu untuk saran destinasi dan "Kejutkan aku".',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? scheme.surfaceContainer : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: dividerColor, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < _options.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: dividerColor,
                                ),
                              Builder(
                                builder: (_) {
                                  final item = _options[i];
                                  final isPicked = _selected.contains(item.$1);
                                  return Material(
                                    color: isPicked
                                        ? selectedBg
                                        : Colors.transparent,
                                    child: InkWell(
                                      onTap: () => _toggle(item.$1),
                                      child: ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(minHeight: 62),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 10),
                                          child: Row(
                                            children: [
                                              FlatIconBadge(
                                                item.$3,
                                                tone: item.$4,
                                                boxSize: 40,
                                                iconSize: 21,
                                                radius: 12,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.$1,
                                                      style: theme
                                                          .textTheme.labelLarge
                                                          ?.copyWith(
                                                        color: isPicked
                                                            ? accent
                                                            : scheme.onSurface,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    Text(
                                                      item.$2,
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                        color: scheme
                                                            .onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 24,
                                                height: 24,
                                                decoration: BoxDecoration(
                                                  color: isPicked
                                                      ? _duoSky
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(7),
                                                  border: Border.all(
                                                    color: isPicked
                                                        ? _duoSky
                                                        : scheme.outline,
                                                    width: 2,
                                                  ),
                                                ),
                                                child: isPicked
                                                    ? const Icon(
                                                        Icons.check_rounded,
                                                        size: 16,
                                                        color: Colors.white,
                                                      )
                                                    : null,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: ChunkyButton(
                    label: _selected.isEmpty
                        ? 'PILIH MINIMAL 1 MINAT'
                        : 'LANJUT (${_selected.length} DIPILIH)',
                    variant: ChunkyButtonVariant.primary,
                    onPressed: _selected.isNotEmpty
                        ? () => widget.onConfirm(_selected)
                        : null,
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

/// Langkah 3: Gaya perjalananmu (pilih satu: Santai, Seimbang, Padat).
class OnboardingStyleScreen extends StatefulWidget {
  const OnboardingStyleScreen({
    super.key,
    required this.originCity,
    required this.onBack,
    required this.onConfirm,
  });

  final String originCity;
  final VoidCallback onBack;
  final ValueChanged<String> onConfirm;

  @override
  State<OnboardingStyleScreen> createState() => _OnboardingStyleScreenState();
}

class _OnboardingStyleScreenState extends State<OnboardingStyleScreen> {
  String _selected = 'Seimbang';

  static const _goals = <(String key, String title, String pace)>[
    ('Santai', 'Santai', '3-4 kegiatan/hari'),
    ('Seimbang', 'Seimbang', '4-5 kegiatan/hari'),
    ('Padat', 'Padat', '5+ kegiatan/hari'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final bg = isDark ? scheme.surface : Colors.white;
    final dividerColor = isDark ? scheme.outlineVariant : const Color(0xFFE5E5E5);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OnboardingProgressHeader(
                  step: 3,
                  totalSteps: 3,
                  title: 'Gaya perjalananmu',
                  onBack: widget.onBack,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? scheme.surfaceContainer : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: dividerColor, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < _goals.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: dividerColor,
                                ),
                              _GoalRadioRow(
                                title: _goals[i].$2,
                                pace: _goals[i].$3,
                                selected: _selected == _goals[i].$1,
                                onTap: () =>
                                    setState(() => _selected = _goals[i].$1),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          TravelMascot(
                            switch (_selected) {
                              'Santai' => TravelMascotRole.beach,
                              'Padat' => TravelMascotRole.hiker,
                              _ => TravelMascotRole.explorer,
                            },
                            size: 82,
                          ),
                          const SizedBox(width: 14),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? scheme.surfaceContainer
                                    : const Color(0xFFF7F9FC),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: dividerColor,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                widget.originCity.isNotEmpty
                                    ? 'Siap berangkat dari ${widget.originCity}! Kepadatan jadwal AI ini bisa diubah kapan saja nanti.'
                                    : 'Dipakai untuk mengatur kepadatan jadwal AI. Bisa diubah kapan saja nanti.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurface,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: ChunkyButton(
                    label: 'ATUR GAYA & LANJUT',
                    variant: ChunkyButtonVariant.success,
                    onPressed: () => widget.onConfirm(_selected),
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

class _GoalRadioRow extends StatelessWidget {
  const _GoalRadioRow({
    required this.title,
    required this.pace,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String pace;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final selectedBg = isDark ? const Color(0xFF15344D) : const Color(0xFFDDF4FF);
    final accent = isDark ? const Color(0xFF7DD3FC) : _duoSkyDark;

    return Material(
      color: selected ? selectedBg : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? _duoSky : scheme.outline,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 11,
                          height: 11,
                          decoration: const BoxDecoration(
                            color: _duoSky,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? accent : scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    pace,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: selected ? accent : scheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
