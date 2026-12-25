import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';

/// Sumber input transaksi untuk menampilkan badge `QRIS` atau `Cash`.
enum TransactionSource {
  qris,
  cash,
}

/// Kartu transaksi minimalis yang digunakan di Beranda dan halaman riwayat.
class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.merchantName,
    required this.source,
    required this.timeLabel,
    required this.amount,
    this.isExpense = true,
    this.needsReview = false,
    this.icon,
    this.iconBackgroundColor,
    this.iconText,
    this.onTap,
  });

  final String merchantName;
  final TransactionSource source;
  final String timeLabel;
  final int amount;
  final bool isExpense;
  final bool needsReview;
  final IconData? icon;
  final Color? iconBackgroundColor;
  final String? iconText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isQris = source == TransactionSource.qris;
    final prefix = isExpense ? '-' : '+';
    final amountText = '${prefix}Rp${formatThousands(amount)}';

    return Material(
      color: AppColors.inputFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primaryTint.withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              // Lingkaran ikon kategori.
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBackgroundColor ?? AppColors.cashBadgeBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: iconText != null
                      ? Text(
                          iconText!,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1,
                          ),
                        )
                      : Icon(
                          icon ?? Icons.receipt_long_outlined,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Nama merchant + badge sumber + jam.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      merchantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isQris
                                ? AppColors.infoCardBlue
                                : AppColors.cashBadgeBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isQris
                                  ? AppColors.infoCardBorder
                                  : AppColors.waveBorder,
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            isQris ? 'QRIS' : 'Cash',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isQris
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '• $timeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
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
              const SizedBox(width: 10),

              // Nominal transaksi.
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: isExpense
                      ? AppColors.textPrimary
                      : AppColors.safeGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
