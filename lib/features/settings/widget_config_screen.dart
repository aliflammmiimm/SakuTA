import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/saku_toggle_switch.dart';

/// Sub-halaman **Widget Layar Utama** dari menu Pengaturan.
class WidgetConfigScreen extends StatefulWidget {
  const WidgetConfigScreen({
    super.key,
    this.remainingToday = 35000,
    this.dailyAllowance = 77000,
    this.initialShowCashButton = true,
    this.initialShowMascot = true,
    this.onOptionsChanged,
    this.onInstallWidget,
  });

  final int remainingToday;
  final int dailyAllowance;
  final bool initialShowCashButton;
  final bool initialShowMascot;
  final void Function({bool? showCashButton, bool? showMascot})?
      onOptionsChanged;
  final Future<bool> Function()? onInstallWidget;

  @override
  State<WidgetConfigScreen> createState() => _WidgetConfigScreenState();
}

class _WidgetConfigScreenState extends State<WidgetConfigScreen> {
  late bool _showQuickCashButton;
  late bool _showMascotExpression;

  @override
  void initState() {
    super.initState();
    _showQuickCashButton = widget.initialShowCashButton;
    _showMascotExpression = widget.initialShowMascot;
  }

  Future<void> _handleInstall() async {
    var pinned = false;
    if (widget.onInstallWidget != null) {
      pinned = await widget.onInstallWidget!();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              pinned ? AppColors.safeGreen : AppColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            pinned
                ? 'Permintaan pasang widget SakuTA dikirim.'
                : 'Tahan layar utama HP > Widget > SakuTA untuk memasang.',
            style: const TextStyle(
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
    final spentRatio = widget.dailyAllowance > 0
        ? ((widget.dailyAllowance - widget.remainingToday) /
                widget.dailyAllowance)
            .clamp(0.0, 1.0)
        : 0.5;
    final isLow = widget.dailyAllowance > 0 &&
        widget.remainingToday / widget.dailyAllowance < 0.2;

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
                        'Widget Layar Utama',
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
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    // Area pratinjau widget dengan border putus-putus.
                    CustomPaint(
                      painter: _DashedRoundedBorderPainter(
                        color: AppColors.waveBorder,
                        strokeWidth: 1.5,
                        radius: 24,
                        dashLength: 7,
                        gapLength: 5,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F3E9).withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pratinjau Widget',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  '4×2',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Kartu pratinjau widget 4x2.
                            Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.fromLTRB(18, 16, 18, 18),
                              decoration: BoxDecoration(
                                color: AppColors.infoCardBlue,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: AppColors.infoCardBorder,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Sisa Jatah Hari Ini',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      AnimatedOpacity(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        opacity:
                                            _showQuickCashButton ? 1.0 : 0.0,
                                        child: AnimatedScale(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          scale:
                                              _showQuickCashButton ? 1.0 : 0.85,
                                          child: Container(
                                            height: 28,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.background,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.waveBorder,
                                                width: 1,
                                              ),
                                            ),
                                            child: const Center(
                                              child: Text(
                                                '+ Cash',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                'Rp${formatThousands(widget.remainingToday)}',
                                                style: const TextStyle(
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                  letterSpacing: -0.6,
                                                  height: 1.12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            LayoutBuilder(
                                              builder: (context, constraints) {
                                                return Container(
                                                  height: 8,
                                                  width: double.infinity,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.background,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    border: Border.all(
                                                      color: AppColors
                                                          .waveBorder
                                                          .withValues(
                                                        alpha: 0.7,
                                                      ),
                                                      width: 0.6,
                                                    ),
                                                  ),
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Container(
                                                    width:
                                                        constraints.maxWidth *
                                                            spentRatio,
                                                    height: double.infinity,
                                                    decoration: BoxDecoration(
                                                      color: isLow
                                                          ? AppColors.alertCoral
                                                          : AppColors.safeGreen,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                      AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        child: _showMascotExpression
                                            ? Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 16,
                                                ),
                                                child: Container(
                                                  width: 54,
                                                  height: 54,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.background,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color:
                                                          AppColors.textPrimary,
                                                      width: 1.6,
                                                    ),
                                                  ),
                                                  child: ClipOval(
                                                    child: OverflowBox(
                                                      minWidth: 0,
                                                      minHeight: 0,
                                                      maxWidth: 54 * 1.06,
                                                      maxHeight: (54 * 1.06) /
                                                          MascotWidget
                                                              .aspectRatio,
                                                      alignment:
                                                          const Alignment(
                                                        0,
                                                        0.42,
                                                      ),
                                                      child: MascotWidget(
                                                        width: 54 * 1.06,
                                                        mood: isLow
                                                            ? MascotMood.worried
                                                            : MascotMood.happy,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : const SizedBox.shrink(),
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
                    const SizedBox(height: 24),

                    // Opsi Tampilan Widget.
                    const Text(
                      'Tampilan Widget',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Container(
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
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Tampilkan Tombol + Cash',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                SakuToggleSwitch(
                                  value: _showQuickCashButton,
                                  onChanged: (val) {
                                    setState(() => _showQuickCashButton = val);
                                    widget.onOptionsChanged
                                        ?.call(showCashButton: val);
                                  },
                                  width: 44,
                                  height: 26,
                                ),
                              ],
                            ),
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Tampilkan Ekspresi Maskot',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                SakuToggleSwitch(
                                  value: _showMascotExpression,
                                  onChanged: (val) {
                                    setState(
                                      () => _showMascotExpression = val,
                                    );
                                    widget.onOptionsChanged
                                        ?.call(showMascot: val);
                                  },
                                  width: 44,
                                  height: 26,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol bawah & petunjuk manual (menggunakan nama SakuTA).
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  bottomPad > 0 ? bottomPad + 12 : 22,
                ),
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
                          onTap: _handleInstall,
                          splashColor:
                              AppColors.primaryTint.withValues(alpha: 0.45),
                          child: const Center(
                            child: Text(
                              'Pasang ke Layar Utama',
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
                      'Atau tahan layar utama HP > Widget > SakuTA',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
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

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    required this.dashLength,
    required this.gapLength,
  });

  final Color color;
  final double strokeWidth;
  final double radius;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}
