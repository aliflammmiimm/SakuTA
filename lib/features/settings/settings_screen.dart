import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/saku_toggle_switch.dart';
import '../home/models/sample_transaction.dart';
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
    this.availableWalletNames,
    this.onSimulateQrisCapture,
    this.onExportCsv,
    this.onBackupJson,
    this.onRestoreJson,
    this.onRequestNotificationAccess,
    this.onOpenBatteryOptSettings,
    this.onOpenAutostartSettings,
    this.onRefreshAutoCaptureStatus,
    this.onInstallWidget,
    this.initialNotifAccessGranted = true,
    this.initialBatteryOptDisabled = false,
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
  final List<String>? availableWalletNames;
  final VoidCallback? onSimulateQrisCapture;
  final Future<void> Function()? onExportCsv;
  final Future<void> Function()? onBackupJson;
  final Future<int?> Function()? onRestoreJson;
  final Future<bool> Function()? onRequestNotificationAccess;
  final Future<bool> Function()? onOpenBatteryOptSettings;
  final Future<bool> Function()? onOpenAutostartSettings;
  final Future<({bool notifGranted, bool batteryDisabled})> Function()?
      onRefreshAutoCaptureStatus;
  final Future<bool> Function()? onInstallWidget;
  final bool initialNotifAccessGranted;
  final bool initialBatteryOptDisabled;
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
          initialBatteryOptDisabled: widget.initialBatteryOptDisabled,
          onRequestNotificationAccess: widget.onRequestNotificationAccess,
          onOpenBatteryOptSettings: widget.onOpenBatteryOptSettings,
          onOpenAutostartSettings: widget.onOpenAutostartSettings,
          onRefreshStatus: widget.onRefreshAutoCaptureStatus,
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

  Future<void> _openBackupRestoreSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (sheetCtx) {
        final bottomPad = MediaQuery.of(sheetCtx).padding.bottom;
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
                left: BorderSide(color: AppColors.border, width: 1),
                right: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              10,
              24,
              bottomPad > 0 ? bottomPad + 12 : 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.waveBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Backup & Restore Data',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Material(
                      color: AppColors.inputFill,
                      shape: const CircleBorder(
                        side: BorderSide(color: AppColors.border, width: 1),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(sheetCtx).pop(),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const WavyDivider(
                  height: 10,
                  amplitude: 1.8,
                  cycles: 5.0,
                  strokeWidth: 1.2,
                  color: AppColors.waveBorder,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cadangkan seluruh dompet, kategori, aturan merchant, preset, siklus budget, dan riwayat transaksi ke satu file JSON lokal (100% offline).',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Material(
                    color: AppColors.primary,
                    shape: const StadiumBorder(
                      side: BorderSide(
                        color: AppColors.primaryBorder,
                        width: 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () async {
                        Navigator.of(sheetCtx).pop();
                        if (widget.onBackupJson != null) {
                          try {
                            await widget.onBackupJson!();
                          } catch (_) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  margin:
                                      const EdgeInsets.fromLTRB(24, 0, 24, 96),
                                  backgroundColor: AppColors.alertCoral,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  content: const Text(
                                    'Gagal membuat file backup JSON.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              );
                          }
                        } else {
                          _showSoonMessage('Backup JSON');
                        }
                      },
                      child: const Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Buat & Bagikan Backup (JSON)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Material(
                    color: AppColors.inputFill,
                    shape: const StadiumBorder(
                      side: BorderSide(color: AppColors.waveBorder, width: 1.1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () async {
                        Navigator.of(sheetCtx).pop();
                        await _confirmAndRestore();
                      },
                      child: const Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restore_rounded,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Pulihkan dari Backup (JSON)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmAndRestore() async {
    if (widget.onRestoreJson == null) {
      _showSoonMessage('Restore JSON');
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        title: const Text(
          'Pulihkan Data Backup?',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Seluruh data di HP saat ini akan diganti dengan isi file backup JSON yang kamu pilih.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text(
              'Pilih File',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      final restoredCount = await widget.onRestoreJson!();
      if (restoredCount == null || !mounted) return;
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
            content: Text(
              'Backup berhasil dipulihkan ($restoredCount transaksi).',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
            backgroundColor: AppColors.alertCoral,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Text(
              e.message,
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
            backgroundColor: AppColors.alertCoral,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: const Text(
              'Gagal memulihkan file backup JSON.',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        );
    }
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
    final expCats = widget.categories
        ?.where((c) => c.type == CategoryType.expense)
        .map(
          (c) => QuickCategoryOption(
            name: c.name,
            icon: c.icon,
            tintColor: c.tintColor,
          ),
        )
        .toList(growable: false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PresetsScreen(
          initialPresets: widget.presets ?? buildDefaultQuickPresets(),
          availableCategories: expCats,
          availableWallets: widget.availableWalletNames,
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
                        _SettingsMenuTile(
                          title: 'Backup & Restore (JSON)',
                          subtitle: 'Cadangkan & pulihkan seluruh data lokal',
                          trailing: const Icon(
                            Icons.sync_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onTap: _openBackupRestoreSheet,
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
