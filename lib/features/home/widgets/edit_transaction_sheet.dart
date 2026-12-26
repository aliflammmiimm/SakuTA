import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/wavy_divider.dart';
import '../../../core/utils/formatters.dart';
import '../models/sample_transaction.dart';

/// Hasil aksi dari Modal Bottom Sheet **Edit Transaksi**.
class EditTransactionResult {
  const EditTransactionResult({
    this.deleted = false,
    this.amount,
    this.merchantName,
    this.isExpense,
    this.categoryName,
    this.categoryColor,
    this.categoryIcon,
    this.walletName,
  });

  final bool deleted;
  final int? amount;
  final String? merchantName;
  final bool? isExpense;
  final String? categoryName;
  final Color? categoryColor;
  final IconData? categoryIcon;
  final String? walletName;
}

/// Menampilkan Modal Bottom Sheet bergaya SakuTA untuk mengedit atau menghapus
/// transaksi yang sudah tercatat.
Future<EditTransactionResult?> showEditTransactionSheet({
  required BuildContext context,
  required SampleTransaction transaction,
  required List<QuickCategoryOption> expenseCategories,
  required List<QuickCategoryOption> incomeCategories,
  required List<String> walletNames,
  String? initialWalletName,
}) {
  return showModalBottomSheet<EditTransactionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) => _EditTransactionSheetContent(
      transaction: transaction,
      expenseCategories: expenseCategories,
      incomeCategories: incomeCategories,
      walletNames: walletNames,
      initialWalletName: initialWalletName,
    ),
  );
}

class _EditTransactionSheetContent extends StatefulWidget {
  const _EditTransactionSheetContent({
    required this.transaction,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.walletNames,
    this.initialWalletName,
  });

  final SampleTransaction transaction;
  final List<QuickCategoryOption> expenseCategories;
  final List<QuickCategoryOption> incomeCategories;
  final List<String> walletNames;
  final String? initialWalletName;

  @override
  State<_EditTransactionSheetContent> createState() =>
      _EditTransactionSheetContentState();
}

class _EditTransactionSheetContentState
    extends State<_EditTransactionSheetContent> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _merchantCtrl;
  late bool _isExpense;
  late String _categoryName;
  late String _walletName;

  List<QuickCategoryOption> get _activeCategories =>
      _isExpense ? widget.expenseCategories : widget.incomeCategories;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _isExpense = tx.isExpense;
    _amountCtrl = TextEditingController(
      text: 'Rp ${formatThousands(tx.amount)}',
    );
    _merchantCtrl = TextEditingController(text: tx.merchantName);
    _categoryName = tx.categoryName ??
        (_activeCategories.isNotEmpty ? _activeCategories.first.name : '');
    _walletName = widget.initialWalletName ??
        (widget.walletNames.isNotEmpty ? widget.walletNames.first : 'Tunai');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    super.dispose();
  }

  void _switchType(bool isExpense) {
    if (_isExpense == isExpense) return;
    setState(() {
      _isExpense = isExpense;
      final list = _activeCategories;
      if (list.isNotEmpty && !list.any((c) => c.name == _categoryName)) {
        _categoryName = list.first.name;
      }
    });
  }

  void _save() {
    final amount = parseRupiah(_amountCtrl.text);
    final merchant = _merchantCtrl.text.trim();
    if (amount == null || amount <= 0 || merchant.isEmpty) return;

    QuickCategoryOption? chosenCat;
    for (final c in _activeCategories) {
      if (c.name == _categoryName) {
        chosenCat = c;
        break;
      }
    }

    Navigator.of(context).pop(
      EditTransactionResult(
        amount: amount,
        merchantName: merchant,
        isExpense: _isExpense,
        categoryName: chosenCat?.name ?? _categoryName,
        categoryColor: chosenCat?.tintColor,
        categoryIcon: chosenCat?.icon,
        walletName: _walletName,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        title: const Text(
          'Hapus Transaksi?',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Transaksi "${widget.transaction.merchantName}" sebesar Rp${formatThousands(widget.transaction.amount)} akan dihapus dan jatah harian dihitung ulang.',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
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
              'Hapus',
              style: TextStyle(
                color: AppColors.alertCoral,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      Navigator.of(context).pop(const EditTransactionResult(deleted: true));
    }
  }

  InputDecoration _pillDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF9A978F),
      ),
      filled: true,
      fillColor: AppColors.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: AppColors.waveBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final bottomPad = MediaQuery.of(context).padding.bottom;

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
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            22,
            10,
            22,
            viewInsets + (bottomPad > 0 ? bottomPad : 20),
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
                      'Edit Transaksi',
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
                      onTap: () => Navigator.of(context).pop(),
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

              // Toggle Pengeluaran / Pemasukan.
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.cashBadgeBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.waveBorder, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypePill(
                        label: 'Pengeluaran',
                        selected: _isExpense,
                        onTap: () => _switchType(true),
                      ),
                    ),
                    Expanded(
                      child: _TypePill(
                        label: 'Pemasukan',
                        selected: !_isExpense,
                        onTap: () => _switchType(false),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              const Text(
                'Nominal',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 42,
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _pillDecoration('Contoh: Rp 15.000'),
                ),
              ),
              const SizedBox(height: 12),

              const Text(
                'Merchant / Catatan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 42,
                child: TextField(
                  controller: _merchantCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _pillDecoration('Contoh: Warkop Daeng'),
                ),
              ),
              const SizedBox(height: 12),

              if (_activeCategories.isNotEmpty) ...[
                const Text(
                  'Kategori',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: _activeCategories.map((cat) {
                    final selected = cat.name == _categoryName;
                    return Material(
                      color: selected ? cat.tintColor : AppColors.inputFill,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: selected
                              ? AppColors.textPrimary
                              : AppColors.waveBorder,
                          width: selected ? 1.4 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _categoryName = cat.name),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 14,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
              ],

              if (widget.walletNames.isNotEmpty) ...[
                const Text(
                  'Dompet',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: widget.walletNames.map((name) {
                    final selected = name == _walletName;
                    return Material(
                      color: selected
                          ? AppColors.infoCardBlue
                          : AppColors.inputFill,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: selected
                              ? AppColors.primaryBorder
                              : AppColors.waveBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _walletName = name),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 18),
              ],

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
                    onTap: _save,
                    child: const Center(
                      child: Text(
                        'Simpan Perubahan',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: _confirmDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: AppColors.alertCoral,
                  ),
                  label: const Text(
                    'Hapus Transaksi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.alertCoral,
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

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: selected
              ? Border.all(color: AppColors.primaryBorder, width: 0.8)
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
