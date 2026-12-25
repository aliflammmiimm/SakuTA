import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import 'widgets/category_donut_chart.dart';

enum _StatsPeriod {
  week,
  month,
}

class _StatsSnapshot {
  const _StatsSnapshot({
    required this.totalExpense,
    required this.qrisPercent,
    required this.categories,
    required this.insightMessage,
    required this.isEfficient,
  });

  final int totalExpense;
  final int qrisPercent;
  final List<CategoryChartSlice> categories;
  final String insightMessage;
  final bool isEfficient;

  int get cashPercent => 100 - qrisPercent;
}

const _StatsSnapshot _weeklyStats = _StatsSnapshot(
  totalExpense: 845000,
  qrisPercent: 75,
  categories: <CategoryChartSlice>[
    CategoryChartSlice(
      name: 'Makan & Minum',
      percent: 55,
      amount: 465000,
      color: Color(0xFFF7DAD6),
    ),
    CategoryChartSlice(
      name: 'Transport',
      percent: 20,
      amount: 169000,
      color: Color(0xFFC8DDF0),
    ),
    CategoryChartSlice(
      name: 'Akademik',
      percent: 15,
      amount: 126000,
      color: Color(0xFFFEF3C7),
    ),
    CategoryChartSlice(
      name: 'Lainnya',
      percent: 10,
      amount: 85000,
      color: Color(0xFFEAE6D7),
    ),
  ],
  insightMessage: 'Pengeluaranmu 12% lebih hemat dari minggu lalu!',
  isEfficient: true,
);

const _StatsSnapshot _monthlyStats = _StatsSnapshot(
  totalExpense: 2640000,
  qrisPercent: 68,
  categories: <CategoryChartSlice>[
    CategoryChartSlice(
      name: 'Makan & Minum',
      percent: 48,
      amount: 1267000,
      color: Color(0xFFF7DAD6),
    ),
    CategoryChartSlice(
      name: 'Transport',
      percent: 18,
      amount: 475000,
      color: Color(0xFFC8DDF0),
    ),
    CategoryChartSlice(
      name: 'Akademik',
      percent: 22,
      amount: 581000,
      color: Color(0xFFFEF3C7),
    ),
    CategoryChartSlice(
      name: 'Lainnya',
      percent: 12,
      amount: 317000,
      color: Color(0xFFEAE6D7),
    ),
  ],
  insightMessage: 'Pengeluaranmu 8% lebih hemat dari bulan lalu!',
  isEfficient: true,
);

/// Halaman Statistik SakuTA.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    this.liveTransactions,
    this.liveCategories,
  });

  /// Data live dari SQLite/Riverpod; jika `null`, tampilkan data pratinjau.
  final List<TransactionRecord>? liveTransactions;
  final List<CategoryRecord>? liveCategories;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  _StatsPeriod _period = _StatsPeriod.week;
  int? _selectedCategoryIndex;

  _StatsSnapshot get _data {
    final liveTxs = widget.liveTransactions;
    if (liveTxs == null) {
      return _period == _StatsPeriod.week ? _weeklyStats : _monthlyStats;
    }
    return _computeLiveSnapshot(
      transactions: liveTxs,
      categories: widget.liveCategories ?? const <CategoryRecord>[],
      isWeek: _period == _StatsPeriod.week,
    );
  }

  _StatsSnapshot _computeLiveSnapshot({
    required List<TransactionRecord> transactions,
    required List<CategoryRecord> categories,
    required bool isWeek,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentStart = isWeek
        ? today.subtract(Duration(days: today.weekday - 1))
        : DateTime(now.year, now.month, 1);
    final prevStart = isWeek
        ? currentStart.subtract(const Duration(days: 7))
        : DateTime(now.year, now.month - 1, 1);
    final prevEnd = currentStart.subtract(const Duration(days: 1));

    var total = 0;
    var qrisTotal = 0;
    var prevTotal = 0;
    final perCategory = <int, int>{};

    for (final tx in transactions) {
      if (tx.type != 'expense') continue;
      final d = DateTime(
        tx.transactionDate.year,
        tx.transactionDate.month,
        tx.transactionDate.day,
      );

      if (!d.isBefore(currentStart) && !d.isAfter(today)) {
        total += tx.amount;
        if (tx.inputSource == 'auto_qris') qrisTotal += tx.amount;
        final catKey = tx.categoryId ?? -1;
        perCategory[catKey] = (perCategory[catKey] ?? 0) + tx.amount;
      } else if (!d.isBefore(prevStart) && !d.isAfter(prevEnd)) {
        prevTotal += tx.amount;
      }
    }

    final catLookup = <int, CategoryRecord>{
      for (final c in categories)
        if (c.id != null) c.id!: c,
    };

    final sortedEntries = perCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final slices = <CategoryChartSlice>[];
    for (var i = 0; i < sortedEntries.length; i++) {
      final entry = sortedEntries[i];
      final cat = catLookup[entry.key];
      final pct = total > 0 ? ((entry.value / total) * 100).round() : 0;
      slices.add(
        CategoryChartSlice(
          name: cat?.name ?? 'Belum Kategori',
          percent: pct,
          amount: entry.value,
          // Gunakan warna kategori persis seperti di Pengaturan > Kategori Transaksi.
          color: cat?.color ?? AppColors.alertPillBg,
        ),
      );
    }

    final qrisPct = total > 0 ? ((qrisTotal / total) * 100).round() : 0;
    final periodWord = isWeek ? 'minggu lalu' : 'bulan lalu';
    String insight;
    var isEfficient = true;
    if (total == 0) {
      insight = 'Belum ada pengeluaran ${isWeek ? 'minggu ini' : 'bulan ini'}. Yuk mulai catat!';
    } else if (prevTotal == 0) {
      insight = 'Awal yang bagus! Terus pantau pengeluaranmu agar jatah harian aman.';
    } else {
      final diffPct = (((total - prevTotal) / prevTotal) * 100).round();
      if (diffPct <= 0) {
        insight = 'Pengeluaranmu ${diffPct.abs()}% lebih hemat dari $periodWord!';
        isEfficient = true;
      } else {
        insight = 'Pengeluaranmu $diffPct% lebih tinggi dari $periodWord.';
        isEfficient = false;
      }
    }

    return _StatsSnapshot(
      totalExpense: total,
      qrisPercent: qrisPct,
      categories: slices,
      insightMessage: insight,
      isEfficient: isEfficient,
    );
  }

  void _switchPeriod(_StatsPeriod period) {
    if (_period == period) return;
    setState(() {
      _period = period;
      _selectedCategoryIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = _data;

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
              // Header tetap: Statistik + WavyDivider.
              const Padding(
                padding: EdgeInsets.only(top: 10, bottom: 10),
                child: Text(
                  'Statistik',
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

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 112),
                  children: [
                    // Segmented toggle Minggu Ini | Bulan Ini.
                    _PeriodSegmentedToggle(
                      period: _period,
                      onChanged: _switchPeriod,
                    ),
                    const SizedBox(height: 16),

                    // Summary Card: Total Pengeluaran + stacked bar QRIS vs Cash.
                    _SummaryCard(stats: stats),
                    const SizedBox(height: 16),

                    // Breakdown Kategori: Donut chart + daftar persentase & nominal.
                    _CategoryBreakdownCard(
                      categories: stats.categories,
                      selectedIndex: _selectedCategoryIndex,
                      onSelect: (index) =>
                          setState(() => _selectedCategoryIndex = index),
                    ),
                    const SizedBox(height: 16),

                    // Mascot Insight Card.
                    _MascotInsightCard(
                      message: stats.insightMessage,
                      isEfficient: stats.isEfficient,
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

class _PeriodSegmentedToggle extends StatelessWidget {
  const _PeriodSegmentedToggle({
    required this.period,
    required this.onChanged,
  });

  final _StatsPeriod period;
  final ValueChanged<_StatsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final isWeek = period == _StatsPeriod.week;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: AppColors.cashBadgeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          // Pil aktif yang bergeser mulus.
          AnimatedAlign(
            alignment: isWeek ? Alignment.centerLeft : Alignment.centerRight,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primaryBorder,
                    width: 1,
                  ),
                ),
              ),
            ),
          ),

          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(_StatsPeriod.week),
                  child: Center(
                    child: Text(
                      'Minggu Ini',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isWeek ? FontWeight.w700 : FontWeight.w500,
                        color: isWeek
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(_StatsPeriod.month),
                  child: Center(
                    child: Text(
                      'Bulan Ini',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: !isWeek ? FontWeight.w700 : FontWeight.w500,
                        color: !isWeek
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});

  final _StatsSnapshot stats;

  @override
  Widget build(BuildContext context) {
    final qrisFraction = (stats.qrisPercent / 100).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Pengeluaran',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              'Rp${formatThousands(stats.totalExpense)}',
              key: ValueKey(stats.totalExpense),
              style: const TextStyle(
                fontSize: 31,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.6,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Horizontal stacked bar perbandingan QRIS vs Cash.
          LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                height: 13,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.alertPillBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.waveBorder,
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  width: constraints.maxWidth * qrisFraction,
                  height: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              _LegendDot(
                color: AppColors.primary,
                borderColor: AppColors.primaryBorder,
                label: 'QRIS ${stats.qrisPercent}%',
                bold: true,
              ),
              const Spacer(),
              _LegendDot(
                color: AppColors.alertPillBg,
                borderColor: AppColors.waveBorder,
                label: 'Cash ${stats.cashPercent}%',
                bold: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.borderColor,
    required this.label,
    required this.bold,
  });

  final Color color;
  final Color borderColor;
  final String label;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor, width: 0.8),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.categories,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<CategoryChartSlice> categories;
  final int? selectedIndex;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kategori Pengeluaran',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 18),

          Center(
            child: categories.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Belum ada pengeluaran untuk ditampilkan',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : CategoryDonutChart(
                    slices: categories,
                    size: 114,
                    strokeWidth: 22,
                    selectedIndex: selectedIndex,
                    onSelectSlice: onSelect,
                  ),
          ),
          const SizedBox(height: 20),

          ...List.generate(categories.length, (index) {
            final item = categories[index];
            final isSelected = selectedIndex == index;
            final isDimmed = selectedIndex != null && !isSelected;

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == categories.length - 1 ? 0 : 4,
              ),
              child: Material(
                color: isSelected
                    ? AppColors.primaryTint.withValues(alpha: 0.65)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelect(isSelected ? null : index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: isDimmed ? 0.48 : 1.0,
                      child: Row(
                        children: [
                          Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              color: item.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.waveBorder,
                                width: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${item.percent}% - Rp${formatThousands(item.amount)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MascotInsightCard extends StatelessWidget {
  const _MascotInsightCard({
    required this.message,
    required this.isEfficient,
  });

  final String message;
  final bool isEfficient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.infoCardBlue,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.infoCardBorder,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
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
                maxWidth: 44 * 1.06,
                maxHeight: (44 * 1.06) / MascotWidget.aspectRatio,
                alignment: const Alignment(0, 0.42),
                child: MascotWidget(
                  width: 44 * 1.06,
                  mood: isEfficient ? MascotMood.happy : MascotMood.worried,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Align(
                key: ValueKey(message),
                alignment: Alignment.centerLeft,
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                    height: 1.38,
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
