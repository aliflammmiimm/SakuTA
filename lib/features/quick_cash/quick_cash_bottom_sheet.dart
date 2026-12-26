import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/wavy_divider.dart';
import '../../../core/utils/formatters.dart';
import '../home/models/sample_transaction.dart';
import '../settings/presets_screen.dart';
import 'widgets/custom_numpad.dart';

/// Data hasil pencatatan cepat (Pengeluaran/Pemasukan atau Preset 1-Tap).
class QuickCashEntry {
  const QuickCashEntry({
    required this.amount,
    required this.title,
    required this.categoryName,
    required this.icon,
    this.iconText,
    this.isPreset = false,
    this.isExpense = true,
    this.walletName,
  });

  final int amount;
  final String title;
  final String categoryName;
  final IconData icon;
  final String? iconText;
  final bool isPreset;
  final bool isExpense;
  final String? walletName;
}

class _QuickCategoryItem {
  const _QuickCategoryItem({
    required this.shortLabel,
    required this.fullName,
    required this.icon,
  });

  final String shortLabel;
  final String fullName;
  final IconData icon;
}

const List<_QuickCategoryItem> _defaultQuickExpenseCategories =
    <_QuickCategoryItem>[
  _QuickCategoryItem(
    shortLabel: 'Makan',
    fullName: 'Makan & Minum',
    icon: Icons.restaurant_rounded,
  ),
  _QuickCategoryItem(
    shortLabel: 'Transport',
    fullName: 'Transport',
    icon: Icons.directions_bike_rounded,
  ),
  _QuickCategoryItem(
    shortLabel: 'Akademik',
    fullName: 'Akademik',
    icon: Icons.menu_book_rounded,
  ),
  _QuickCategoryItem(
    shortLabel: 'Jajan',
    fullName: 'Jajan & Kopi',
    icon: Icons.local_cafe_outlined,
  ),
  _QuickCategoryItem(
    shortLabel: 'Lainnya',
    fullName: 'Lainnya',
    icon: Icons.category_outlined,
  ),
];

const List<_QuickCategoryItem> _defaultQuickIncomeCategories =
    <_QuickCategoryItem>[
  _QuickCategoryItem(
    shortLabel: 'Bulanan',
    fullName: 'Uang Bulanan',
    icon: Icons.payments_outlined,
  ),
  _QuickCategoryItem(
    shortLabel: 'Beasiswa',
    fullName: 'Beasiswa',
    icon: Icons.school_outlined,
  ),
  _QuickCategoryItem(
    shortLabel: 'Freelance',
    fullName: 'Freelance',
    icon: Icons.laptop_mac_outlined,
  ),
  _QuickCategoryItem(
    shortLabel: 'Lainnya',
    fullName: 'Lainnya',
    icon: Icons.category_outlined,
  ),
];

/// Menampilkan *modal bottom sheet* **Catat Tunai Cepat** saat tombol `+` ditekan.
Future<QuickCashEntry?> showQuickCashBottomSheet({
  required BuildContext context,
  List<QuickPresetItem>? presets,
  List<QuickCategoryOption>? expenseCategories,
  List<QuickCategoryOption>? incomeCategories,
  List<String>? walletNames,
}) {
  return showModalBottomSheet<QuickCashEntry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.42),
    builder: (context) => _QuickCashBottomSheet(
      presets: presets ?? buildDefaultQuickPresets(),
      expenseCategories: expenseCategories,
      incomeCategories: incomeCategories,
      walletNames: walletNames,
    ),
  );
}

class _QuickCashBottomSheet extends StatefulWidget {
  const _QuickCashBottomSheet({
    required this.presets,
    this.expenseCategories,
    this.incomeCategories,
    this.walletNames,
  });

  final List<QuickPresetItem> presets;
  final List<QuickCategoryOption>? expenseCategories;
  final List<QuickCategoryOption>? incomeCategories;
  final List<String>? walletNames;

  @override
  State<_QuickCashBottomSheet> createState() => _QuickCashBottomSheetState();
}

class _QuickCashBottomSheetState extends State<_QuickCashBottomSheet> {
  final TextEditingController _noteController = TextEditingController();
  String _digits = '';
  bool _isExpense = true;
  int _selectedCategoryIndex = 0;
  late String _selectedWallet;

  List<String> get _wallets =>
      widget.walletNames != null && widget.walletNames!.isNotEmpty
          ? widget.walletNames!
          : const <String>['Tunai'];

  List<_QuickCategoryItem> get _activeCategories {
    final source =
        _isExpense ? widget.expenseCategories : widget.incomeCategories;
    if (source != null && source.isNotEmpty) {
      return source
          .map(
            (c) => _QuickCategoryItem(
              shortLabel: c.name.split(' ').first,
              fullName: c.name,
              icon: c.icon,
            ),
          )
          .toList(growable: false);
    }
    return _isExpense
        ? _defaultQuickExpenseCategories
        : _defaultQuickIncomeCategories;
  }

  @override
  void initState() {
    super.initState();
    _selectedWallet = _wallets.contains('Tunai') ? 'Tunai' : _wallets.first;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_digits) ?? 0;

  void _switchType(bool isExpense) {
    if (_isExpense == isExpense) return;
    setState(() {
      _isExpense = isExpense;
      _selectedCategoryIndex = 0;
    });
  }

  void _cycleWallet() {
    final list = _wallets;
    if (list.length <= 1) return;
    final idx = list.indexOf(_selectedWallet);
    setState(() {
      _selectedWallet = list[(idx + 1) % list.length];
    });
  }

  void _appendDigits(String value) {
    setState(() {
      if (_digits.isEmpty && (value == '0' || value == '000')) return;
      final next = '$_digits$value';
      if (next.length <= 10) {
        _digits = next;
      }
    });
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() {
      _digits = _digits.substring(0, _digits.length - 1);
    });
  }

  void _clearAll() {
    if (_digits.isEmpty) return;
    setState(() => _digits = '');
  }

  void _selectPreset(QuickPresetItem preset) {
    Navigator.of(context).pop(
      QuickCashEntry(
        amount: preset.amount,
        title: preset.title,
        categoryName: preset.categoryName,
        icon: preset.icon,
        iconText: preset.iconText,
        isPreset: true,
        isExpense: true,
        walletName: preset.walletName,
      ),
    );
  }

  void _saveManual() {
    final amount = _amount;
    if (amount <= 0) return;

    final cats = _activeCategories;
    final safeIdx = _selectedCategoryIndex.clamp(0, cats.length - 1);
    final category = cats[safeIdx];
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      QuickCashEntry(
        amount: amount,
        title: note.isNotEmpty ? note : category.fullName,
        categoryName: category.fullName,
        icon: category.icon,
        isExpense: _isExpense,
        walletName: _selectedWallet,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final amountValue = _amount;
    final canSave = amountValue > 0;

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
          padding: EdgeInsets.only(bottom: viewInsets + (bottomPad > 0 ? bottomPad : 20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              // Drag handle minimalis.
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.waveBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),

              // Judul bottom sheet + garis pemisah gelombang halus.
              const Text(
                'Catat Tunai Cepat',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: WavyDivider(
                  height: 10,
                  amplitude: 1.8,
                  cycles: 5.0,
                  strokeWidth: 1.2,
                  color: AppColors.waveBorder,
                ),
              ),
              const SizedBox(height: 12),

              // Baris horizontal chip Preset 1-Tap (sekali tap langsung simpan).
              if (widget.presets.isNotEmpty)
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: widget.presets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final preset = widget.presets[index];
                      return Material(
                        color: AppColors.inputFill,
                        shape: const StadiumBorder(
                          side: BorderSide(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _selectPreset(preset),
                          splashColor:
                              AppColors.primaryTint.withValues(alpha: 0.45),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 15),
                            child: Center(
                              child: Text(
                                preset.chipLabel,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),

              // Toggle ringkas Pengeluaran / Pemasukan.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.cashBadgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.waveBorder, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _switchType(true),
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: _isExpense
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              border: _isExpense
                                  ? Border.all(
                                      color: AppColors.primaryBorder,
                                      width: 0.8,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                'Pengeluaran',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _isExpense
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _isExpense
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _switchType(false),
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: !_isExpense
                                  ? AppColors.safeGreenTint
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              border: !_isExpense
                                  ? Border.all(
                                      color: AppColors.safeGreenBorder,
                                      width: 0.8,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                'Pemasukan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: !_isExpense
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: !_isExpense
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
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
              const SizedBox(height: 10),

              // Tampilan nominal besar.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Rp ${formatThousands(amountValue)}',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: amountValue > 0
                          ? AppColors.textPrimary
                          : const Color(0xFF9A978F),
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Input catatan opsional + pemilih dompet ringkas.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: TextField(
                          controller: _noteController,
                          textAlign: TextAlign.left,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                          cursorColor: AppColors.primary,
                          decoration: InputDecoration(
                            hintText: 'Tambah catatan (opsional)',
                            hintStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF8E8C86),
                            ),
                            filled: true,
                            fillColor: AppColors.inputFill,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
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
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.infoCardBlue,
                      shape: const StadiumBorder(
                        side: BorderSide(
                          color: AppColors.infoCardBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _wallets.length > 1 ? _cycleWallet : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 14,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 84),
                                child: Text(
                                  _selectedWallet,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (_wallets.length > 1) ...[
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Baris ikon kategori dinamis (bisa di-scroll jika > 5).
              Builder(
                builder: (context) {
                  final cats = _activeCategories;
                  if (cats.length <= 5) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(cats.length, (index) {
                          final cat = cats[index];
                          final isSelected = index == _selectedCategoryIndex;
                          return Expanded(
                            child: _QuickCatChip(
                              cat: cat,
                              selected: isSelected,
                              isExpense: _isExpense,
                              onTap: () => setState(
                                () => _selectedCategoryIndex = index,
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  }
                  return SizedBox(
                    height: 74,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: cats.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final cat = cats[index];
                        final isSelected = index == _selectedCategoryIndex;
                        return SizedBox(
                          width: 64,
                          child: _QuickCatChip(
                            cat: cat,
                            selected: isSelected,
                            isExpense: _isExpense,
                            onTap: () => setState(
                              () => _selectedCategoryIndex = index,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Custom Numeric Keypad.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: CustomNumpad(
                  onDigit: _appendDigits,
                  onBackspace: _backspace,
                  onClearAll: _clearAll,
                ),
              ),
              const SizedBox(height: 12),

              // Tombol Simpan Pengeluaran.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: canSave ? 1.0 : 0.55,
                    child: Material(
                      color: _isExpense
                          ? AppColors.primary
                          : AppColors.safeGreen,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: _isExpense
                              ? AppColors.primaryBorder
                              : AppColors.safeGreenBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: canSave ? _saveManual : null,
                        splashColor:
                            AppColors.primaryTint.withValues(alpha: 0.45),
                        child: Center(
                          child: Text(
                            _isExpense
                                ? 'Simpan Pengeluaran'
                                : 'Simpan Pemasukan',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: _isExpense
                                  ? AppColors.textPrimary
                                  : Colors.white,
                              letterSpacing: 0.1,
                            ),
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

class _QuickCatChip extends StatelessWidget {
  const _QuickCatChip({
    required this.cat,
    required this.selected,
    required this.isExpense,
    required this.onTap,
  });

  final _QuickCategoryItem cat;
  final bool selected;
  final bool isExpense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: selected
                  ? (isExpense ? AppColors.primary : AppColors.safeGreenTint)
                  : AppColors.inputFill,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? (isExpense
                        ? AppColors.primaryBorder
                        : AppColors.safeGreenBorder)
                    : AppColors.waveBorder,
                width: 1,
              ),
            ),
            child: Icon(
              cat.icon,
              size: 21,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            cat.shortLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
