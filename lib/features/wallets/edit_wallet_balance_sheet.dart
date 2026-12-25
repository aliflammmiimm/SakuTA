import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/budget_calculator.dart';
import '../../core/utils/formatters.dart';
import '../quick_cash/widgets/custom_numpad.dart';

enum _BalanceEditMode {
  reconcile, // User memasukkan saldo asli saat ini -> initialBalance disesuaikan otomatis
  initial, // User mengisi initialBalance secara langsung
}

/// Modal bottom sheet bergaya SakuTA untuk **Ubah / Koreksi Saldo** dompet.
///
/// Mengembalikan nilai `initialBalance` baru yang harus disimpan ke SQLite.
Future<int?> showEditWalletBalanceSheet({
  required BuildContext context,
  required String walletName,
  required IconData walletIcon,
  required bool isCash,
  required WalletBalanceBreakdown breakdown,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) => _EditWalletBalanceSheetContent(
      walletName: walletName,
      walletIcon: walletIcon,
      isCash: isCash,
      breakdown: breakdown,
    ),
  );
}

class _EditWalletBalanceSheetContent extends StatefulWidget {
  const _EditWalletBalanceSheetContent({
    required this.walletName,
    required this.walletIcon,
    required this.isCash,
    required this.breakdown,
  });

  final String walletName;
  final IconData walletIcon;
  final bool isCash;
  final WalletBalanceBreakdown breakdown;

  @override
  State<_EditWalletBalanceSheetContent> createState() =>
      _EditWalletBalanceSheetContentState();
}

class _EditWalletBalanceSheetContentState
    extends State<_EditWalletBalanceSheetContent> {
  static const int _maxDigits = 10;

  late _BalanceEditMode _mode;
  late String _rawDigits;

  bool get _hasTransactions =>
      widget.breakdown.totalIncome != 0 ||
      widget.breakdown.totalExpense != 0 ||
      widget.breakdown.totalTransferIn != 0 ||
      widget.breakdown.totalTransferOut != 0;

  @override
  void initState() {
    super.initState();
    // Jika sudah ada transaksi, default ke mode Rekonsiliasi (Saldo Asli).
    _mode = _hasTransactions
        ? _BalanceEditMode.reconcile
        : _BalanceEditMode.initial;
    final seed = _mode == _BalanceEditMode.reconcile
        ? widget.breakdown.currentBalance
        : widget.breakdown.initialBalance;
    _rawDigits = seed > 0 ? seed.toString() : '';
  }

  int get _inputAmount => int.tryParse(_rawDigits) ?? 0;

  int get _computedInitialBalance {
    if (_mode == _BalanceEditMode.initial) return _inputAmount;
    return _inputAmount - widget.breakdown.netTransactions;
  }

  int get _computedFinalBalance {
    if (_mode == _BalanceEditMode.reconcile) return _inputAmount;
    return _inputAmount + widget.breakdown.netTransactions;
  }

  void _switchMode(_BalanceEditMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      final seed = mode == _BalanceEditMode.reconcile
          ? widget.breakdown.currentBalance
          : widget.breakdown.initialBalance;
      _rawDigits = seed > 0 ? seed.toString() : '';
    });
  }

  void _onDigit(String token) {
    setState(() {
      final candidate = '$_rawDigits$token';
      final cleaned = candidate.replaceFirst(RegExp(r'^0+'), '');
      if (cleaned.length > _maxDigits) return;
      _rawDigits = cleaned;
    });
  }

  void _onBackspace() {
    if (_rawDigits.isEmpty) return;
    setState(() {
      _rawDigits = _rawDigits.substring(0, _rawDigits.length - 1);
    });
  }

  void _onClearAll() {
    if (_rawDigits.isEmpty) return;
    setState(() => _rawDigits = '');
  }

  String _formatSignedRp(int value) {
    if (value == 0) return 'Rp0';
    final prefix = value > 0 ? '+Rp' : '-Rp';
    return '$prefix${formatThousands(value.abs())}';
  }

  String _formatRp(int value) {
    if (value < 0) return '-Rp${formatThousands(value.abs())}';
    return 'Rp${formatThousands(value)}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final b = widget.breakdown;
    final diff = _inputAmount - b.currentBalance;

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
          22,
          10,
          22,
          bottomPad > 0 ? bottomPad : 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle.
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.waveBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),

              // Header judul + tombol tutup X.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ubah / Koreksi Saldo',
                      style: const TextStyle(
                        fontSize: 17.5,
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
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.close_rounded,
                          size: 17,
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
              const SizedBox(height: 10),

              // Info dompet & saldo tercatat.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: widget.isCash
                            ? AppColors.cashBadgeBg
                            : AppColors.infoCardBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.isCash
                              ? AppColors.waveBorder
                              : AppColors.infoCardBorder,
                          width: 0.9,
                        ),
                      ),
                      child: Icon(
                        widget.walletIcon,
                        size: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.walletName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      'Tercatat: ${_formatRp(b.currentBalance)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Segmented Toggle: Saldo Asli (Rekonsiliasi) vs Saldo Awal.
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
                      child: _ModeTabButton(
                        label: 'Saldo Asli',
                        selected: _mode == _BalanceEditMode.reconcile,
                        onTap: () => _switchMode(_BalanceEditMode.reconcile),
                      ),
                    ),
                    Expanded(
                      child: _ModeTabButton(
                        label: 'Saldo Awal',
                        selected: _mode == _BalanceEditMode.initial,
                        onTap: () => _switchMode(_BalanceEditMode.initial),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Tampilan nominal Rupiah besar.
              Text(
                _mode == _BalanceEditMode.reconcile
                    ? 'Saldo asli saat ini'
                    : 'Saldo awal dompet',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Rp ${formatThousands(_inputAmount)}',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: _rawDigits.isEmpty
                        ? const Color(0xFF9A978F)
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Pratinjau rumus & hasil rekonsiliasi.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.infoCardBorder,
                    width: 0.9,
                  ),
                ),
                child: Column(
                  children: [
                    if (_hasTransactions) ...[
                      Text(
                        'Masuk ${_formatSignedRp(b.totalIncome)} • Keluar ${_formatSignedRp(-b.totalExpense)} • Transfer ${_formatSignedRp(b.totalTransferNet)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      _mode == _BalanceEditMode.reconcile
                          ? 'Selisih: ${_formatSignedRp(diff)} • Saldo awal disesuaikan ke ${_formatRp(_computedInitialBalance)}'
                          : 'Saldo tercatat menjadi ${_formatRp(_computedFinalBalance)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Custom Numpad 4x3 bergaya SakuTA.
              CustomNumpad(
                onDigit: _onDigit,
                onBackspace: _onBackspace,
                onClearAll: _onClearAll,
              ),
              const SizedBox(height: 14),

              // Tombol Simpan.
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
                    onTap: () =>
                        Navigator.of(context).pop(_computedInitialBalance),
                    splashColor: AppColors.primaryTint.withValues(alpha: 0.45),
                    child: const Center(
                      child: Text(
                        'Simpan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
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

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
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
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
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
