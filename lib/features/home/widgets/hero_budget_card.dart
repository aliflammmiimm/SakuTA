import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mascot_widget.dart';
import '../../../core/utils/formatters.dart';

/// Hero Card biru pastel yang menampilkan sisa jatah jajan harian,
/// progress bar pemakaian, dan maskot SakuTA yang hidup & interaktif.
class HeroBudgetCard extends StatelessWidget {
  const HeroBudgetCard({
    super.key,
    required this.dailyAllowance,
    required this.spentToday,
    this.remainingDays,
  });

  final int dailyAllowance;
  final int spentToday;
  final int? remainingDays;

  @override
  Widget build(BuildContext context) {
    final remaining = dailyAllowance - spentToday;
    final ratio = dailyAllowance > 0
        ? (spentToday / dailyAllowance).clamp(0.0, 1.0)
        : 1.0;
    final isLow = remaining < 0 || (dailyAllowance > 0 && remaining / dailyAllowance < 0.2);

    final remainingLabel = remaining < 0
        ? '-Rp${formatThousands(remaining.abs())}'
        : 'Rp${formatThousands(remaining)}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.infoCardBlue,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.infoCardBorder,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Informasi nominal & progress bar di sisi kiri.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sisa Jatah Hari Ini',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    remainingLabel,
                    style: TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w700,
                      color: remaining < 0
                          ? AppColors.alertCoral
                          : AppColors.textPrimary,
                      letterSpacing: -0.6,
                      height: 1.12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Progress bar tipis flat minimalist.
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Container(
                      height: 8,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.waveBorder.withValues(alpha: 0.7),
                          width: 0.6,
                        ),
                      ),
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        width: constraints.maxWidth * ratio,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: isLow
                              ? AppColors.alertCoral
                              : AppColors.safeGreen,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),

                Text(
                  remainingDays != null
                      ? 'Terpakai Rp${formatThousands(spentToday)} dari Rp${formatThousands(dailyAllowance)} • $remainingDays hari lagi'
                      : 'Terpakai Rp${formatThousands(spentToday)} dari Rp${formatThousands(dailyAllowance)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),

          // Maskot bulat hidup di sisi kanan (bernapas, berkedip, ikut kursor/jari).
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.textPrimary,
                width: 1.6,
              ),
            ),
            child: ClipOval(
              child: OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: 66 * 1.06,
                maxHeight: (66 * 1.06) / MascotWidget.aspectRatio,
                alignment: const Alignment(0, 0.42),
                child: MascotWidget(
                  width: 66 * 1.06,
                  mood: isLow ? MascotMood.worried : MascotMood.happy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
