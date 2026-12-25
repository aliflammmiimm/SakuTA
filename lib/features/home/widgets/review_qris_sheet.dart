import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/wavy_divider.dart';
import '../../../core/utils/formatters.dart';
import '../models/sample_transaction.dart';

/// Modal Bottom Sheet 1-tap untuk mengatur kategori transaksi QRIS yang baru masuk.
Future<void> showReviewQrisSheet({
  required BuildContext context,
  required List<SampleTransaction> pendingTransactions,
  required void Function(String txId, QuickCategoryOption category) onAssign,
  List<QuickCategoryOption>? categories,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) => _ReviewQrisSheet(
      pendingTransactions: pendingTransactions,
      onAssign: onAssign,
      categories: categories,
    ),
  );
}

class _ReviewQrisSheet extends StatefulWidget {
  const _ReviewQrisSheet({
    required this.pendingTransactions,
    required this.onAssign,
    this.categories,
  });

  final List<SampleTransaction> pendingTransactions;
  final void Function(String txId, QuickCategoryOption category) onAssign;
  final List<QuickCategoryOption>? categories;

  @override
  State<_ReviewQrisSheet> createState() => _ReviewQrisSheetState();
}

class _ReviewQrisSheetState extends State<_ReviewQrisSheet> {
  late List<SampleTransaction> _queue;

  @override
  void initState() {
    super.initState();
    _queue = List<SampleTransaction>.from(widget.pendingTransactions);
  }

  void _pickCategory(QuickCategoryOption category) {
    if (_queue.isEmpty) return;
    final current = _queue.first;
    widget.onAssign(current.id, category);

    setState(() {
      _queue.removeAt(0);
    });

    if (_queue.isEmpty) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final current = _queue.isNotEmpty ? _queue.first : null;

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
        padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.waveBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Atur Kategori QRIS',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (current != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.alertPillBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.waveBorder,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '${_queue.length} tersisa',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            const WavyDivider(
              height: 10,
              amplitude: 1.8,
              cycles: 5.0,
              strokeWidth: 1.2,
              color: AppColors.waveBorder,
            ),
            const SizedBox(height: 14),

            if (current != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.waveBorder, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.infoCardBlue,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.infoCardBorder,
                          width: 1,
                        ),
                      ),
                      child: const Text(
                        'QRIS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.merchantName,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Pukul ${current.timeLabel}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '-Rp${formatThousands(current.amount)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Pilih kategori (1-tap):',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (widget.categories != null &&
                            widget.categories!.isNotEmpty
                        ? widget.categories!
                        : defaultExpenseCategories)
                    .map(
                      (cat) => Material(
                        color: cat.tintColor,
                        shape: const StadiumBorder(
                          side: BorderSide(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _pickCategory(cat),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cat.icon,
                                  size: 16,
                                  color: AppColors.textPrimary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  cat.name,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pilihanmu akan otomatis diingat untuk transaksi berikutnya di merchant yang sama.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
