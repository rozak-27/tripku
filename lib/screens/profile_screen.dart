import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/trip.dart';
import '../services/auth_service.dart';
import '../services/theme_controller.dart';
import '../services/trip_repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/flat_icons.dart';
import '../widgets/glass_tokens.dart';
import '../widgets/stitch_ui.dart';
import '../widgets/travel_mascots.dart';
import 'statistics_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Stream<List<Trip>> _trips;

  @override
  void initState() {
    super.initState();
    _trips = context.repo.watchTrips();
  }

  Future<void> _editName(String current) async {
    final controller = TextEditingController(text: current);
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ubah nama'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Nama lengkap'),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                child: const Text('Simpan')),
          ],
        ),
      );
      if (name != null && name.trim().isNotEmpty && mounted) {
        await context.read<AuthService>().updateName(name);
      }
    } finally {
      controller.dispose();
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus akun permanen?',
      message:
          'Seluruh perjalanan, itinerary, pengeluaran, dokumen, dan akun kamu akan dihapus permanen dan tidak bisa dipulihkan.',
      confirmText: 'Hapus akun',
    );
    if (!ok || !mounted) return;

    final auth = context.read<AuthService>();
    final repo = context.repo;

    try {
      await auth.deleteAccount(onDeleteUserData: repo.deleteAllUserData);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'requires-recent-login') {
        final passCtrl = TextEditingController();
        try {
          final pass = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Konfirmasi kata sandi'),
              content: TextField(
                controller: passCtrl,
                obscureText: true,
                autofocus: true,
                decoration:
                    const InputDecoration(hintText: 'Masukkan kata sandi'),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal')),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, passCtrl.text),
                  child: const Text('Lanjutkan'),
                ),
              ],
            ),
          );
          if (pass != null && pass.isNotEmpty && mounted) {
            await auth.deleteAccount(
              passwordForReauth: pass,
              onDeleteUserData: repo.deleteAllUserData,
            );
          }
        } on FirebaseAuthException catch (reauthErr) {
          if (mounted) showSnack(context, AuthService.messageFor(reauthErr));
        } finally {
          passCtrl.dispose();
        }
      } else {
        showSnack(context, AuthService.messageFor(e));
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menghapus akun: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = theme.extension<StitchSemanticColors>()!;
    final isDark = scheme.brightness == Brightness.dark;
    final themeCtrl = context.watch<ThemeController>();
    final auth = context.watch<AuthService>();
    final name = auth.safeDisplayName;

    return StitchMainPageShell(
      title: 'Profil',
      children: [
        GlassContainer(
          borderRadius: BorderRadius.circular(24),
          backgroundColor: semantic.pastelBlue,
          showShadow: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => _editName(name),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      shape: BoxShape.circle,
                    ),
                    child: const TravelMascot(
                      TravelMascotRole.photographer,
                      size: 50,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                            )),
                        Text(
                          auth.user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_outlined,
                            size: 16, color: scheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Ubah',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        const StitchSectionHeader(title: 'Preferensi'),
        const SizedBox(height: 10),
        _PrefSwitchRow(
          iconType: FlatIconType.moon,
          tone: FlatIconTone.purple,
          label: 'Tema gelap',
          value: themeCtrl.isDark,
          onChanged: themeCtrl.setDark,
        ),
        const SizedBox(height: 10),
        _PrefSwitchRow(
          iconType: FlatIconType.bell,
          tone: FlatIconTone.amber,
          label: 'Pengingat jadwal',
          value: themeCtrl.reminderEnabled,
          onChanged: themeCtrl.setReminder,
        ),
        const SizedBox(height: 24),

        const StitchSectionHeader(title: 'Akun dan data'),
        const SizedBox(height: 10),
        StreamBuilder<List<Trip>>(
          stream: _trips,
          builder: (context, snap) {
            final trips = snap.data ?? const <Trip>[];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ToonProfileCardRow(
                  iconType: FlatIconType.cloud,
                  tone: FlatIconTone.blue,
                  label: 'Sinkronisasi data',
                  valueText: 'Aktif',
                  showChevron: false,
                  onTap: () => showSnack(
                    context,
                    'Sinkronisasi cloud & cache offline aktif.',
                  ),
                ),
                const SizedBox(height: 10),
                _ToonProfileCardRow(
                  iconType: FlatIconType.chart,
                  tone: FlatIconTone.green,
                  label: 'Statistik perjalanan',
                  valueText: '${trips.length} trip',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const StatisticsScreen()),
                  ),
                ),
                const SizedBox(height: 10),
                _ToonProfileCardRow(
                  iconType: FlatIconType.logout,
                  tone: FlatIconTone.orange,
                  label: 'Keluar',
                  valueText: '',
                  showChevron: false,
                  onTap: () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Keluar',
                      message: 'Yakin ingin keluar dari akun?',
                      confirmText: 'Keluar',
                    );
                    if (ok && context.mounted) {
                      await context.read<AuthService>().signOut();
                    }
                  },
                ),
                const SizedBox(height: 24),
                const StitchSectionHeader(title: 'Zona berbahaya'),
                const SizedBox(height: 10),
                _ToonProfileCardRow(
                  iconType: FlatIconType.trash,
                  tone: FlatIconTone.red,
                  label: 'Hapus akun',
                  labelColor: isDark ? scheme.error : scheme.onErrorContainer,
                  valueText: '',
                  showChevron: false,
                  onTap: _confirmAndDeleteAccount,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ToonProfileCardRow extends StatelessWidget {
  const _ToonProfileCardRow({
    required this.iconType,
    this.tone = FlatIconTone.blue,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.showChevron = true,
    this.labelColor,
  });

  final FlatIconType iconType;
  final FlatIconTone tone;
  final String label;
  final String valueText;
  final VoidCallback onTap;
  final bool showChevron;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GlassContainer(
      borderRadius: BorderRadius.circular(20),
      showShadow: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                FlatIconBadge(
                  iconType,
                  boxSize: 42,
                  iconSize: 22,
                  tone: tone,
                  radius: 13,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: labelColor ?? scheme.onSurface),
                  ),
                ),
                if (valueText.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      valueText,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                if (showChevron) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded,
                      size: 22, color: scheme.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrefSwitchRow extends StatelessWidget {
  const _PrefSwitchRow({
    required this.iconType,
    this.tone = FlatIconTone.blue,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final FlatIconType iconType;
  final FlatIconTone tone;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      toggled: value,
      button: true,
      label: label,
      child: GlassContainer(
        borderRadius: BorderRadius.circular(20),
        showShadow: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  FlatIconBadge(
                    iconType,
                    tone: tone,
                    boxSize: 42,
                    iconSize: 22,
                    radius: 13,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelLarge),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    width: 48,
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment:
                        value ? Alignment.centerRight : Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: value
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: value
                            ? scheme.onPrimary
                            : scheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
