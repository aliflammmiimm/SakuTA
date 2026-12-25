import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/saku_date_picker_sheet.dart';

/// Data hasil pengisian halaman Setup Awal.
class SetupAwalData {
  const SetupAwalData({
    required this.nickname,
    required this.totalBudget,
    required this.startDate,
    required this.endDate,
    required this.autoCaptureEnabled,
  });

  final String nickname;
  final int totalBudget;
  final DateTime startDate;
  final DateTime endDate;
  final bool autoCaptureEnabled;
}

/// Halaman Setup Awal (Onboarding 2) SakuTA.
///
/// Muncul setelah pengguna menekan tombol `"Mulai Sekarang"` pada Welcome Screen.
class SetupAwalScreen extends StatefulWidget {
  const SetupAwalScreen({
    super.key,
    this.onRequestNotificationPermission,
    this.onComplete,
  });

  final Future<bool> Function()? onRequestNotificationPermission;
  final ValueChanged<SetupAwalData>? onComplete;

  @override
  State<SetupAwalScreen> createState() => _SetupAwalScreenState();
}

class _SetupAwalScreenState extends State<SetupAwalScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  DateTime? _startDate;
  DateTime? _endDate;
  bool _autoCaptureEnabled = false;

  @override
  void initState() {
    super.initState();
    _budgetController.addListener(_onBudgetChanged);
  }

  void _onBudgetChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _budgetController.removeListener(_onBudgetChanged);
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Widget? _buildDailyPreview() {
    final budget = parseRupiah(_budgetController.text);
    final start = _startDate;
    final end = _endDate;
    if (budget == null || budget <= 0 || start == null || end == null) {
      return null;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final effectiveStart = today.isBefore(s) ? s : today;
    final remainingDays = math.max(1, e.difference(effectiveStart).inDays + 1);
    final daily = (budget / remainingDays).floor();

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.infoCardBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calculate_outlined,
            size: 16,
            color: AppColors.textPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Jatah harian: Rp${formatThousands(daily)}/hari ($remainingDays hari)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final initial = isStart
        ? (_startDate ?? DateTime(now.year, now.month, 1))
        : (_endDate ??
            (_startDate != null
                ? _startDate!.add(const Duration(days: 29))
                : DateTime(now.year, now.month + 1, 0)));

    final firstDate = isStart
        ? DateTime(now.year - 2)
        : (_startDate ?? DateTime(now.year - 2));
    final lastDate = DateTime(now.year + 5);

    final safeInitial = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);

    final picked = await showSakuDatePickerSheet(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      title: isStart ? 'Pilih Tanggal Mulai' : 'Pilih Tanggal Selesai',
      rangeStart: isStart ? null : _startDate,
      rangeEnd: isStart ? _endDate : null,
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _handlePermissionTap() async {
    if (widget.onRequestNotificationPermission != null) {
      final granted = await widget.onRequestNotificationPermission!();
      if (!mounted) return;
      setState(() => _autoCaptureEnabled = granted);
      return;
    }

    // Simulasi UI saat integrasi native Android belum dipasang.
    setState(() => _autoCaptureEnabled = !_autoCaptureEnabled);
  }

  void _handleSubmit() {
    FocusScope.of(context).unfocus();

    final nickname = _nameController.text.trim();
    final budget = parseRupiah(_budgetController.text);

    if (nickname.isEmpty ||
        budget == null ||
        budget <= 0 ||
        _startDate == null ||
        _endDate == null) {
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
              'Lengkapi nama, budget, dan periode siklus dulu ya.',
              style: TextStyle(color: AppColors.background, fontSize: 13),
            ),
          ),
        );
      return;
    }

    final data = SetupAwalData(
      nickname: nickname,
      totalBudget: budget,
      startDate: _startDate!,
      endDate: _endDate!,
      autoCaptureEnabled: _autoCaptureEnabled,
    );

    if (widget.onComplete != null) {
      widget.onComplete!(data);
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.safeGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Text(
              'Halo ${data.nickname}! Setup tersimpan.',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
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
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),

                      // Avatar maskot bulat kecil di atas judul (tetap hidup & melirik).
                      const Center(child: _MascotAvatarBadge(size: 44)),
                      const SizedBox(height: 16),

                      // Judul & subjudul.
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Atur Saku Kamu',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.2,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 36),
                        child: Text(
                          'Biar jatah jajan harianmu bisa langsung\ndihitung otomatis',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Garis pemisah gelombang tipis berulang.
                      const WavyDivider(
                        height: 14,
                        amplitude: 2.2,
                        cycles: 4.5,
                        strokeWidth: 1.3,
                        color: AppColors.waveBorder,
                      ),
                      const SizedBox(height: 20),

                      // Form input utama.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel('Nama Panggilan'),
                            const SizedBox(height: 7),
                            _PillTextField(
                              controller: _nameController,
                              hintText: 'Contoh: Ali',
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 16),

                            const _FieldLabel('Total Budget Siklus'),
                            const SizedBox(height: 7),
                            _PillTextField(
                              controller: _budgetController,
                              hintText: 'Contoh: Rp 1.500.000',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              inputFormatters: const [RupiahInputFormatter()],
                              textStyle: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),

                            const _FieldLabel('Periode Siklus'),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Expanded(
                                  child: _DatePickerPill(
                                    label: _startDate != null
                                        ? formatShortIndoDate(_startDate!)
                                        : 'Tanggal mulai',
                                    isPlaceholder: _startDate == null,
                                    onTap: () => _pickDate(isStart: true),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: _DatePickerPill(
                                    label: _endDate != null
                                        ? formatShortIndoDate(_endDate!)
                                        : 'Tanggal akhir',
                                    isPlaceholder: _endDate == null,
                                    onTap: () => _pickDate(isStart: false),
                                  ),
                                ),
                              ],
                            ),
                            if (_buildDailyPreview() != null)
                              _buildDailyPreview()!,
                            const SizedBox(height: 18),

                            // Kartu izin Auto-Capture QRIS.
                            _AutoCaptureCard(
                              enabled: _autoCaptureEnabled,
                              onTapPermission: _handlePermissionTap,
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),
                      const SizedBox(height: 28),

                      // Tombol utama & keterangan bawah.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 54,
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
                                  onTap: _handleSubmit,
                                  splashColor: AppColors.primaryTint
                                      .withValues(alpha: 0.45),
                                  highlightColor: AppColors.primaryBorder
                                      .withValues(alpha: 0.2),
                                  child: const Center(
                                    child: Text(
                                      'Masuk ke Dashboard',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Semua data bisa diubah kapan saja di Pengaturan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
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

class _MascotAvatarBadge extends StatelessWidget {
  const _MascotAvatarBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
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
          maxWidth: size * 1.06,
          maxHeight: (size * 1.06) / MascotWidget.aspectRatio,
          alignment: const Alignment(0, 0.42),
          child: MascotWidget(
            width: size * 1.06,
            mood: MascotMood.happy,
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _PillTextField extends StatelessWidget {
  const _PillTextField({
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.textStyle,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        style: textStyle ??
            const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            color: Color(0xFF9A978F),
          ),
          filled: true,
          fillColor: AppColors.inputFill,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 11,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(
              color: AppColors.waveBorder,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePickerPill extends StatelessWidget {
  const _DatePickerPill({
    required this.label,
    required this.isPlaceholder,
    required this.onTap,
  });

  final String label;
  final bool isPlaceholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Material(
        color: AppColors.inputFill,
        shape: const StadiumBorder(
          side: BorderSide(
            color: AppColors.waveBorder,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.primaryTint.withValues(alpha: 0.4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight:
                          isPlaceholder ? FontWeight.w400 : FontWeight.w500,
                      color: isPlaceholder
                          ? const Color(0xFF9A978F)
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AutoCaptureCard extends StatelessWidget {
  const _AutoCaptureCard({
    required this.enabled,
    required this.onTapPermission,
  });

  final bool enabled;
  final VoidCallback onTapPermission;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.infoCardBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.infoCardBorder,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Bagian ikon lonceng + teks.
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.waveBorder.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Aktifkan Auto-Capture QRIS',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Catat transaksi otomatis dari notifikasi. 100% offline & aman.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary.withValues(alpha: 0.85),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Tombol pill Izinkan / Aktif.
          SizedBox(
            height: 28,
            child: Material(
              color: enabled ? AppColors.safeGreen : AppColors.primary,
              shape: StadiumBorder(
                side: BorderSide(
                  color: enabled
                      ? const Color(0xFF6A9A73)
                      : AppColors.primaryBorder,
                  width: 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTapPermission,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (enabled) ...[
                        const Icon(
                          Icons.check,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        enabled ? 'Aktif' : 'Izinkan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: enabled ? Colors.white : AppColors.textPrimary,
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
    );
  }
}
