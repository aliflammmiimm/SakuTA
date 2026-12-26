import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';

/// Sub-halaman **Status Auto-Capture** (dari menu Panduan Anti-Mati Latar Belakang).
class AutoCaptureStatusScreen extends StatefulWidget {
  const AutoCaptureStatusScreen({
    super.key,
    this.initialNotifAccessGranted = true,
    this.initialBatteryOptDisabled = false,
    this.onRequestNotificationAccess,
    this.onOpenBatteryOptSettings,
    this.onOpenAutostartSettings,
    this.onRefreshStatus,
    this.onSimulateQrisCapture,
  });

  final bool initialNotifAccessGranted;
  final bool initialBatteryOptDisabled;
  final Future<bool> Function()? onRequestNotificationAccess;
  final Future<bool> Function()? onOpenBatteryOptSettings;
  final Future<bool> Function()? onOpenAutostartSettings;
  final Future<({bool notifGranted, bool batteryDisabled})> Function()?
      onRefreshStatus;

  /// Callback opsional saat tombol `"Tes Tangkap Notifikasi"` ditekan.
  final VoidCallback? onSimulateQrisCapture;

  @override
  State<AutoCaptureStatusScreen> createState() =>
      _AutoCaptureStatusScreenState();
}

class _AutoCaptureStatusScreenState extends State<AutoCaptureStatusScreen> {
  late bool _notifAccessGranted;
  late bool _batteryOptDisabled;
  bool _autostartEnabled = false;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _notifAccessGranted = widget.initialNotifAccessGranted;
    _batteryOptDisabled = widget.initialBatteryOptDisabled;
    _lifecycleListener = AppLifecycleListener(
      onResume: () => unawaited(_refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (widget.onRefreshStatus == null) return;
    final status = await widget.onRefreshStatus!();
    if (!mounted) return;
    setState(() {
      _notifAccessGranted = status.notifGranted;
      _batteryOptDisabled = status.batteryDisabled;
    });
  }

  Future<void> _handleNotifAccessTap() async {
    if (widget.onRequestNotificationAccess != null) {
      final granted = await widget.onRequestNotificationAccess!();
      if (!mounted) return;
      setState(() => _notifAccessGranted = granted);
      return;
    }
    _togglePermission(
      current: _notifAccessGranted,
      update: (v) => _notifAccessGranted = v,
      label: 'Akses Notifikasi',
    );
  }

  Future<void> _handleBatteryOptTap() async {
    if (widget.onOpenBatteryOptSettings != null) {
      await widget.onOpenBatteryOptSettings!();
      return;
    }
    _togglePermission(
      current: _batteryOptDisabled,
      update: (v) => _batteryOptDisabled = v,
      label: 'Optimasi Baterai',
    );
  }

  Future<void> _handleAutostartTap() async {
    if (widget.onOpenAutostartSettings != null) {
      await widget.onOpenAutostartSettings!();
      if (!mounted) return;
      setState(() => _autostartEnabled = true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: const Text(
              'Aktifkan Mulai Otomatis / Autostart untuk SakuTA di halaman pengaturan HP.',
              style: TextStyle(color: AppColors.background, fontSize: 12.5),
            ),
          ),
        );
      return;
    }
    _togglePermission(
      current: _autostartEnabled,
      update: (v) => _autostartEnabled = v,
      label: 'Mulai Otomatis',
    );
  }

  void _togglePermission({
    required bool current,
    required ValueChanged<bool> update,
    required String label,
  }) {
    final next = !current;
    setState(() => update(next));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            next
                ? '$label ditandai aktif (integrasi native Android menyusul).'
                : '$label dinonaktifkan.',
            style: const TextStyle(color: AppColors.background, fontSize: 13),
          ),
        ),
      );
  }

  void _handleTestCapture() {
    widget.onSimulateQrisCapture?.call();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.safeGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text(
            'Simulasi berhasil! Notifikasi QRIS Rp15.000 dikirim ke Beranda.',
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
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final allReady =
        _notifAccessGranted && _batteryOptDisabled && _autostartEnabled;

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
              // Header: tombol kembali bulat + judul tengah.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      height: 38,
                      child: Material(
                        color: AppColors.inputFill,
                        shape: const CircleBorder(
                          side: BorderSide(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Center(
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Status Auto-Capture',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 38),
                  ],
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
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                  children: [
                    // Info banner maskot biru pastel.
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
                                  mood: allReady
                                      ? MascotMood.happy
                                      : MascotMood.happy,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Pastikan 3 izin di bawah aktif agar notifikasi QRIS selalu terbaca meski aplikasi ditutup.',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Checklist 3 izin.
                    _PermissionCheckCard(
                      title: '1. Akses Notifikasi',
                      subtitle: 'Membaca bukti bayar QRIS secara lokal',
                      granted: _notifAccessGranted,
                      onTap: _handleNotifAccessTap,
                    ),
                    const SizedBox(height: 12),

                    _PermissionCheckCard(
                      title: '2. Matikan Optimasi Baterai',
                      subtitle: 'Agar sistem HP tidak mematikan SakuTA',
                      granted: _batteryOptDisabled,
                      onTap: _handleBatteryOptTap,
                    ),
                    const SizedBox(height: 12),

                    _PermissionCheckCard(
                      title: '3. Izinkan Mulai Otomatis (Autostart)',
                      subtitle: 'Khusus HP Xiaomi, Oppo, Vivo, Realme',
                      granted: _autostartEnabled,
                      onTap: _handleAutostartTap,
                    ),
                  ],
                ),
              ),

              // Tombol bawah Tes Tangkap Notifikasi.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  bottomPad > 0 ? bottomPad + 12 : 24,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: Material(
                    color: AppColors.inputFill,
                    shape: const StadiumBorder(
                      side: BorderSide(
                        color: AppColors.waveBorder,
                        width: 1.2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _handleTestCapture,
                      splashColor:
                          AppColors.primaryTint.withValues(alpha: 0.45),
                      child: const Center(
                        child: Text(
                          'Tes Tangkap Notifikasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.1,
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
      ),
    );
  }
}

class _PermissionCheckCard extends StatelessWidget {
  const _PermissionCheckCard({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            height: 30,
            child: Material(
              color: granted ? AppColors.safeGreenTint : AppColors.primary,
              shape: StadiumBorder(
                side: BorderSide(
                  color:
                      granted ? AppColors.safeGreen : AppColors.primaryBorder,
                  width: 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          granted ? 'Aktif' : 'Atur',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (granted) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: AppColors.textPrimary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
