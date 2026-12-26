import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/transaction_card.dart';
import 'models/sample_transaction.dart';
import 'widgets/edit_transaction_sheet.dart';
import 'widgets/hero_budget_card.dart';
import 'widgets/review_qris_sheet.dart';

/// Halaman Beranda (Home) SakuTA.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.nickname = 'Ali',
    this.dailyAllowance = 77000,
    this.remainingMonthPercent = 65,
    this.remainingDays,
    this.spentTodayOverride,
    this.transactions,
    this.expenseCategories,
    this.incomeCategories,
    this.walletNames,
    this.walletNameForTx,
    this.onAssignCategory,
    this.onEditTransaction,
    this.onDeleteTransaction,
  });

  final String nickname;
  final int dailyAllowance;
  final int remainingMonthPercent;
  final int? remainingDays;

  /// Nilai pemakaian hari ini dari `BudgetCalculator` (jika terhubung SQLite).
  final int? spentTodayOverride;

  /// Jika diisi dari `MainShell`, transaksi baru dari tombol `+` langsung tampil.
  final List<SampleTransaction>? transactions;

  /// Daftar kategori pengeluaran/pemasukan dinamis dari SQLite.
  final List<QuickCategoryOption>? expenseCategories;
  final List<QuickCategoryOption>? incomeCategories;
  final List<String>? walletNames;
  final String? Function(String txId)? walletNameForTx;
  final void Function(String txId, QuickCategoryOption category)?
      onAssignCategory;
  final void Function(String txId, EditTransactionResult updated)?
      onEditTransaction;
  final void Function(String txId)? onDeleteTransaction;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final List<DateTime> _weekDates;
  late DateTime _anchorToday;
  late int _selectedDayIndex;
  late List<SampleTransaction> _localTransactions;

  List<SampleTransaction> get _transactions =>
      widget.transactions ?? _localTransactions;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _anchorToday = DateTime(now.year, now.month, now.day);
    final monday =
        _anchorToday.subtract(Duration(days: _anchorToday.weekday - 1));
    _weekDates = List<DateTime>.generate(
      7,
      (index) => monday.add(Duration(days: index)),
      growable: false,
    );
    _selectedDayIndex = _anchorToday.weekday - 1;
    _localTransactions = buildInitialSampleTransactions();
  }

  DateTime get _selectedDate => _weekDates[_selectedDayIndex];

  int get _selectedDayOffset => _selectedDate.difference(_anchorToday).inDays;

  List<SampleTransaction> get _filteredTransactions {
    return _transactions
        .where((tx) => tx.dayOffset == _selectedDayOffset)
        .toList(growable: false);
  }

  List<SampleTransaction> get _needsReviewTransactions {
    return _transactions
        .where((tx) => tx.isNeedsReview)
        .toList(growable: false);
  }

  int get _spentToday {
    if (widget.spentTodayOverride != null) return widget.spentTodayOverride!;
    return _transactions
        .where((tx) => tx.dayOffset == 0 && tx.isExpense)
        .fold(0, (sum, tx) => sum + tx.amount);
  }

  String get _sectionTitle {
    final diff = _selectedDayOffset;
    if (diff == 0) return 'Transaksi Hari Ini';
    if (diff == -1) return 'Transaksi Kemarin';
    return 'Transaksi ${formatShortIndoDate(_selectedDate)}';
  }

  Future<void> _openEditSheet(SampleTransaction tx) async {
    final expCats = widget.expenseCategories != null &&
            widget.expenseCategories!.isNotEmpty
        ? widget.expenseCategories!
        : defaultExpenseCategories;
    final incCats = widget.incomeCategories != null &&
            widget.incomeCategories!.isNotEmpty
        ? widget.incomeCategories!
        : const <QuickCategoryOption>[
            QuickCategoryOption(
              name: 'Uang Bulanan',
              icon: Icons.payments_outlined,
              tintColor: Color(0xFFDEE9DB),
            ),
            QuickCategoryOption(
              name: 'Beasiswa',
              icon: Icons.school_outlined,
              tintColor: Color(0xFFC8DDF0),
            ),
            QuickCategoryOption(
              name: 'Freelance',
              icon: Icons.laptop_mac_outlined,
              tintColor: Color(0xFFFEF3C7),
            ),
            QuickCategoryOption(
              name: 'Lainnya',
              icon: Icons.category_outlined,
              tintColor: Color(0xFFEAE6D7),
            ),
          ];
    final wallets = widget.walletNames != null && widget.walletNames!.isNotEmpty
        ? widget.walletNames!
        : const <String>['Tunai'];

    final result = await showEditTransactionSheet(
      context: context,
      transaction: tx,
      expenseCategories: expCats,
      incomeCategories: incCats,
      walletNames: wallets,
      initialWalletName: widget.walletNameForTx?.call(tx.id),
    );
    if (result == null || !mounted) return;

    if (result.deleted) {
      if (widget.onDeleteTransaction != null) {
        widget.onDeleteTransaction!(tx.id);
      } else {
        setState(() {
          _localTransactions = _localTransactions
              .where((item) => item.id != tx.id)
              .toList(growable: false);
        });
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
            backgroundColor: AppColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Text(
              'Transaksi "${tx.merchantName}" dihapus.',
              style: const TextStyle(color: AppColors.background, fontSize: 13),
            ),
          ),
        );
      return;
    }

    if (widget.onEditTransaction != null) {
      widget.onEditTransaction!(tx.id, result);
    } else {
      setState(() {
        _localTransactions = _localTransactions
            .map(
              (item) => item.id == tx.id
                  ? SampleTransaction(
                      id: item.id,
                      merchantName: result.merchantName ?? item.merchantName,
                      source: item.source,
                      timeLabel: item.timeLabel,
                      amount: result.amount ?? item.amount,
                      dayOffset: item.dayOffset,
                      isExpense: result.isExpense ?? item.isExpense,
                      isNeedsReview: false,
                      categoryName: result.categoryName ?? item.categoryName,
                      categoryColor: result.categoryColor ?? item.categoryColor,
                      icon: result.categoryIcon ?? item.icon,
                      iconText: item.iconText,
                    )
                  : item,
            )
            .toList(growable: false);
      });
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
          backgroundColor: AppColors.safeGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text(
            'Perubahan transaksi disimpan.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  void _openReviewSheet() {
    final pending = _needsReviewTransactions;
    if (pending.isEmpty) return;

    showReviewQrisSheet(
      context: context,
      pendingTransactions: pending,
      categories: widget.expenseCategories,
      onAssign: (txId, category) {
        if (widget.onAssignCategory != null) {
          widget.onAssignCategory!(txId, category);
        } else {
          setState(() {
            _localTransactions = _localTransactions
                .map(
                  (tx) => tx.id == txId
                      ? tx.copyWith(
                          isNeedsReview: false,
                          categoryName: category.name,
                          categoryColor: category.tintColor,
                          icon: category.icon,
                        )
                      : tx,
                )
                .toList(growable: false);
          });
        }

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
              backgroundColor: AppColors.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              content: Text(
                'Kategori disimpan ke "${category.name}".',
                style: const TextStyle(
                  color: AppColors.background,
                  fontSize: 13,
                ),
              ),
            ),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _needsReviewTransactions;
    final items = _filteredTransactions;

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
              // Header tetap: SakuTA + WavyDivider.
              const Padding(
                padding: EdgeInsets.only(top: 10, bottom: 10),
                child: Text(
                  'SakuTA',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const WavyDivider(
                height: 12,
                amplitude: 2.0,
                cycles: 4.5,
                strokeWidth: 1.3,
                color: AppColors.waveBorder,
              ),

              // Konten utama yang bisa di-scroll.
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 112),
                  children: [
                    // Sapaan & badge persentase sisa bulan.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Halo, ${widget.nickname}!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const Text(
                          'Sisa budget',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.infoCardBlue,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.infoCardBorder,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.remainingMonthPercent}%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Strip tanggal 7 hari horizontal (Sen–Min).
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (index) {
                        final date = _weekDates[index];
                        final isSelected = index == _selectedDayIndex;
                        final weekdayLabel = shortIndoWeekdays[date.weekday - 1];

                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                setState(() => _selectedDayIndex = index),
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 45,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.infoCardBlue
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                  border: isSelected
                                      ? Border.all(
                                          color: AppColors.infoCardBorder,
                                          width: 1,
                                        )
                                      : null,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${date.day}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                        height: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      weekdayLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),

                    // Hero Card Sisa Jatah Hari Ini + Maskot hidup.
                    HeroBudgetCard(
                      dailyAllowance: widget.dailyAllowance,
                      spentToday: _spentToday,
                      remainingDays: widget.remainingDays,
                    ),

                    // Alert Pill kondisional untuk transaksi QRIS baru.
                    if (pending.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _ReviewAlertPill(
                        count: pending.length,
                        onTap: _openReviewSheet,
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Judul daftar transaksi.
                    Text(
                      _sectionTitle,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Daftar transaksi harian atau empty state lembut.
                    if (items.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 28,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum ada transaksi di hari ini',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Tap tombol + untuk catat pengeluaran tunai cepat',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...items.map(
                        (tx) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TransactionCard(
                            merchantName: tx.merchantName,
                            source: tx.source,
                            timeLabel: tx.timeLabel,
                            amount: tx.amount,
                            isExpense: tx.isExpense,
                            needsReview: tx.isNeedsReview,
                            icon: tx.icon,
                            iconBackgroundColor: tx.categoryColor,
                            iconText: tx.iconText,
                            onTap: tx.isNeedsReview
                                ? _openReviewSheet
                                : () => _openEditSheet(tx),
                          ),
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

class _ReviewAlertPill extends StatelessWidget {
  const _ReviewAlertPill({
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.alertPillBg,
      shape: const StadiumBorder(
        side: BorderSide(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primaryTint.withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.alertCoral,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$count transaksi QRIS baru butuh kategori • Tap untuk atur',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
