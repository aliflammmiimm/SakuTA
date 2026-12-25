import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/saku_toggle_switch.dart';
import 'auto_capture_status_screen.dart';
import 'categories_screen.dart';
import 'presets_screen.dart';
import 'widget_config_screen.dart';
import 'widgets/edit_profile_sheet.dart';

/// Halaman Pengaturan SakuTA.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.profile,
    this.onProfileUpdated,
    this.presets,
    this.onPresetsChanged,
    this.categories,
    this.onCategoriesChanged,
    this.onSimulateQrisCapture,
    this.onExportCsv,
    this.onRequestNotificationAccess,
    this.onInstallWidget,
    this.initialNotifAccessGranted = true,
    this.liveRemainingToday = 35000,
    this.liveDailyAllowance = 77000,
    this.liveWidgetShowCash = true,
    this.liveWidgetShowMascot = true,
    this.onWidgetOptionsChanged,
    this.initialDailyReminderEnabled = true,
    this.onDailyReminderChanged,
  });

  final ProfileBudgetData profile;
  final ValueChanged<ProfileBudgetData>? onProfileUpdated;
  final List<QuickPresetItem>? presets;
  final ValueChanged<List<QuickPresetItem>>? onPresetsChanged;
  final List<CategoryItem>? categories;
  final ValueChanged<List<CategoryItem>>? onCategoriesChanged;
  final VoidCallback? onSimulateQrisCapture;
  final Future<void> Function()? onExportCsv;
  final Future<bool> Function()? onRequestNotificationAccess;
  final Future<bool> Function()? onInstallWidget;
  final bool initialNotifAccessGranted;
  final int liveRemainingToday;
  final int liveDailyAllowance;
  final bool liveWidgetShowCash;
  final bool liveWidgetShowMascot;
  final void Function({bool? showCashButton, bool? showMascot})?
      onWidgetOptionsChanged;
  final bool initialDailyReminderEnabled;
  final ValueChanged<bool>? onDailyReminderChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _dailyReminderEnabled;

  @override
  void initState() {
    super.initState();
    _dailyReminderEnabled = widget.initialDailyReminderEnabled;
  }

  void _showSoonMessage(String title) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
          backgroundColor: AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            'Halaman "$title" segera ditambahkan.',
            style: const TextStyle(
              color: AppColors.background,
              fontSize: 13,
            ),
          ),
        ),
      );
  }

  void _openAutoCaptureStatus() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AutoCaptureStatusScreen(
          initialNotifAccessGranted: widget.initialNotifAccessGranted,
          onRequestNotificationAccess: widget.onRequestNotificationAccess,
          onSimulateQrisCapture: widget.onSimulateQrisCapture,
        ),
      ),
    );
  }

  void _openWidgetConfig() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WidgetConfigScreen(
          remainingToday: widget.liveRemainingToday,
          dailyAllowance: widget.liveDailyAllowance,
          initialShowCashButton: widget.liveWidgetShowCash,
          initialShowMascot: widget.liveWidgetShowMascot,
          onOptionsChanged: widget.onWidgetOptionsChanged,
          onInstallWidget: widget.onInstallWidget,
        ),
      ),
    );
  }

  Future<void> _handleExportCsv() async {
    if (widget.onExportCsv != null) {
      await widget.onExportCsv!();
      return;
    }
    _showSoonMessage('Ekspor Data (CSV / Excel)');
  }

  void _openCategories() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoriesScreen(
          initialCategories: widget.categories,
          onCategoriesChanged: widget.onCategoriesChanged,
        ),
      ),
    );
  }

  void _openPresets() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PresetsScreen(
          initialPresets: widget.presets ?? buildDefaultQuickPresets(),
          onPresetsChanged: widget.onPresetsChanged,
        ),
      ),
    );
  }

  String _presetsSubtitle() {
    final list = widget.presets ?? buildDefaultQuickPresets();
    if (list.isEmpty) return 'Belum ada preset tersimpan';
    final preview = list.take(3).map((p) => p.chipLabel).join(', ');
    return list.length > 3 ? '$preview...' : preview;
  }

  Future<void> _openEditProfile() async {
    final updated = await showEditProfileSheet(
      context: context,
      initialData: widget.profile,
    );
    if (updated == null || !mounted) return;

    widget.onProfileUpdated?.call(updated);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
          backgroundColor: AppColors.safeGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text(
            'Profil & budget berhasil diperbarui.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final cycleText =
        'Siklus: ${formatShortIndoDate(profile.startDate)} — ${formatShortIndoDate(profile.endDate)} • Rp${formatThousands(profile.totalBudget)}';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header tetap: Pengaturan + WavyDivider.
              const Padding(
                padding: EdgeInsets.only(top: 10, bottom: 10),
                child: Text(
                  'Pengaturan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const WavyDivider(
                height: 12,
                amplitude: 2.0,
                cycles: 4.5,
                strokeWidth: 1.3,
                color: AppColors.waveBorder,
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 112),
                  children: [
                    // Kartu Profil & Budget.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.infoCardBlue,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.infoCardBorder,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.textPrimary,
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: OverflowBox(
                                minWidth: 0,
                                minHeight: 0,
                                maxWidth: 44 * 1.06,
                                maxHeight:
                                    (44 * 1.06) / MascotWidget.aspectRatio,
                                alignment: const Alignment(0, 0.42),
                                child: MascotWidget(
                                  width: 44 * 1.06,
                                  mood: MascotMood.happy,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.nickname,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  cycleText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary
                                        .withValues(alpha: 0.85),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            height: 28,
                            child: Material(
                              color: AppColors.background,
                              shape: const StadiumBorder(
                                side: BorderSide(
                                  color: AppColors.waveBorder,
                                  width: 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: _openEditProfile,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 15),
                                  child: Center(
                                    child: Text(
                                      'Ubah',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Section Pengaturan Cepat.
                    const Text(
                      'Pengaturan Cepat',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _GroupedMenuCard(
                      children: [
                        _SettingsMenuTile(
                          title: 'Kelola Preset 1-Tap',
                          subtitle: _presetsSubtitle(),
                          onTap: _openPresets,
                        ),
                        _SettingsMenuTile(
                          title: 'Kategori Transaksi',
                          subtitle: 'Atur ikon & warna kategori',
                          onTap: _openCategories,
                        ),
                        _SettingsMenuTile(
                          title: 'Widget Layar Utama',
                          subtitle: 'Tampilkan sisa jatah di Home Screen',
                          onTap: _openWidgetConfig,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Section Sistem & Privasi.
                    const Text(
                      'Sistem & Privasi',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _GroupedMenuCard(
                      children: [
                        _SettingsMenuTile(
                          title: 'Panduan Anti-Mati Latar Belakang',
                          subtitle: 'Agar Auto-Capture QRIS selalu aktif',
                          onTap: _openAutoCaptureStatus,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Pengingat Catat Harian',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              SakuToggleSwitch(
                                value: _dailyReminderEnabled,
                                onChanged: (val) {
                                  setState(() => _dailyReminderEnabled = val);
                                  widget.onDailyReminderChanged?.call(val);
                                },
                                width: 44,
                                height: 26,
                                activeColor: AppColors.primary,
                                activeBorderColor: AppColors.primaryBorder,
                              ),
                            ],
                          ),
                        ),
                        _SettingsMenuTile(
                          title: 'Ekspor Data (CSV / Excel)',
                          trailing: const Icon(
                            Icons.file_download_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onTap: _handleExportCsv,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Footer privasi lokal.
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '100% Data Tersimpan Lokal di HP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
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

class _GroupedMenuCard extends StatelessWidget {
  const _GroupedMenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: List.generate(children.length, (index) {
          final isLast = index == children.length - 1;
          return Column(
            children: [
              children[index],
              if (!isLast)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _SettingsMenuTile extends StatelessWidget {
  const _SettingsMenuTile({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashColor: AppColors.primaryTint.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
          ],
        ),
      ),
    );
  }
}
