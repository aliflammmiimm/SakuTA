import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/wavy_divider.dart';
import '../../../core/utils/formatters.dart';
import '../settings/presets_screen.dart';
import 'widgets/custom_numpad.dart';

/// Data hasil pencatatan pengeluaran tunai cepat (atau Preset 1-Tap).
class QuickCashEntry {
  const QuickCashEntry({
    required this.amount,
    required this.title,
    required this.categoryName,
    required this.icon,
    this.iconText,
    this.isPreset = false,
  });

  final int amount;
  final String title;
  final String categoryName;
  final IconData icon;
  final String? iconText;
  final bool isPreset;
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

const List<_QuickCategoryItem> _quickCategories = <_QuickCategoryItem>[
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

/// Menampilkan *modal bottom sheet* **Catat Tunai Cepat** saat tombol `+` ditekan.
Future<QuickCashEntry?> showQuickCashBottomSheet({
  required BuildContext context,
  List<QuickPresetItem>? presets,
}) {
  return showModalBottomSheet<QuickCashEntry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.42),
    builder: (context) => _QuickCashBottomSheet(
      presets: presets ?? buildDefaultQuickPresets(),
    ),
  );
}

class _QuickCashBottomSheet extends StatefulWidget {
  const _QuickCashBottomSheet({required this.presets});

  final List<QuickPresetItem> presets;

  @override
  State<_QuickCashBottomSheet> createState() => _QuickCashBottomSheetState();
}

class _QuickCashBottomSheetState extends State<_QuickCashBottomSheet> {
  final TextEditingController _noteController = TextEditingController();
  String _digits = '';
  int _selectedCategoryIndex = 0;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_digits) ?? 0;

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
      ),
    );
  }

  void _saveManual() {
    final amount = _amount;
    if (amount <= 0) return;

    final category = _quickCategories[_selectedCategoryIndex];
    final note = _noteController.text.trim();

    Navigator.of(context).pop(
      QuickCashEntry(
        amount: amount,
        title: note.isNotEmpty ? note : category.fullName,
        categoryName: category.fullName,
        icon: category.icon,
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
              const SizedBox(height: 12),

              // Input catatan opsional.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 42),
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _noteController,
                    textAlign: TextAlign.center,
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
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF8E8C86),
                      ),
                      filled: true,
                      fillColor: AppColors.inputFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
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
              const SizedBox(height: 20),

              // Baris 5 ikon kategori.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_quickCategories.length, (index) {
                    final cat = _quickCategories[index];
                    final isSelected = index == _selectedCategoryIndex;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            setState(() => _selectedCategoryIndex = index),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.inputFill,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryBorder
                                      : AppColors.waveBorder,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                cat.icon,
                                size: 22,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              cat.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 18),

              // Custom Numeric Keypad.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: CustomNumpad(
                  onDigit: _appendDigits,
                  onBackspace: _backspace,
                  onClearAll: _clearAll,
                ),
              ),
              const SizedBox(height: 16),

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
                      color: AppColors.primary,
                      shape: const StadiumBorder(
                        side: BorderSide(
                          color: AppColors.primaryBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: canSave ? _saveManual : null,
                        splashColor:
                            AppColors.primaryTint.withValues(alpha: 0.45),
                        child: const Center(
                          child: Text(
                            'Simpan Pengeluaran',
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
