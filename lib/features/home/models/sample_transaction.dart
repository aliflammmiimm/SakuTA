import 'package:flutter/material.dart';

import '../../../shared/widgets/transaction_card.dart';

/// Model ringan untuk pratinjau transaksi di tahap frontend sebelum integrasi Drift.
class SampleTransaction {
  const SampleTransaction({
    required this.id,
    required this.merchantName,
    required this.source,
    required this.timeLabel,
    required this.amount,
    required this.dayOffset,
    this.isExpense = true,
    this.isNeedsReview = false,
    this.categoryName,
    this.categoryColor,
    this.icon,
    this.iconText,
  });

  final String id;
  final String merchantName;
  final TransactionSource source;
  final String timeLabel;
  final int amount;

  /// Selisih hari dari hari terpilih awal (`0` = hari ini, `-1` = kemarin, dst.).
  final int dayOffset;
  final bool isExpense;
  final bool isNeedsReview;
  final String? categoryName;
  final Color? categoryColor;
  final IconData? icon;
  final String? iconText;

  SampleTransaction copyWith({
    bool? isNeedsReview,
    String? categoryName,
    Color? categoryColor,
    IconData? icon,
    String? iconText,
  }) {
    return SampleTransaction(
      id: id,
      merchantName: merchantName,
      source: source,
      timeLabel: timeLabel,
      amount: amount,
      dayOffset: dayOffset,
      isExpense: isExpense,
      isNeedsReview: isNeedsReview ?? this.isNeedsReview,
      categoryName: categoryName ?? this.categoryName,
      categoryColor: categoryColor ?? this.categoryColor,
      icon: icon ?? this.icon,
      iconText: iconText ?? this.iconText,
    );
  }
}

/// Pilihan kategori cepat 1-tap untuk `ReviewQrisSheet`.
class QuickCategoryOption {
  const QuickCategoryOption({
    required this.name,
    required this.icon,
    required this.tintColor,
  });

  final String name;
  final IconData icon;
  final Color tintColor;
}

const List<QuickCategoryOption> defaultExpenseCategories = <QuickCategoryOption>[
  QuickCategoryOption(
    name: 'Makan & Minum',
    icon: Icons.restaurant_rounded,
    tintColor: Color(0xFFF7DAD6),
  ),
  QuickCategoryOption(
    name: 'Transport',
    icon: Icons.directions_bike_rounded,
    tintColor: Color(0xFFC8DDF0),
  ),
  QuickCategoryOption(
    name: 'Akademik',
    icon: Icons.menu_book_rounded,
    tintColor: Color(0xFFFEF3C7),
  ),
  QuickCategoryOption(
    name: 'Kebutuhan Kos',
    icon: Icons.home_outlined,
    tintColor: Color(0xFFDEE9DB),
  ),
  QuickCategoryOption(
    name: 'Jajan & Kopi',
    icon: Icons.local_cafe_outlined,
    tintColor: Color(0xFFF3E8FF),
  ),
  QuickCategoryOption(
    name: 'Lainnya',
    icon: Icons.grid_view_rounded,
    tintColor: Color(0xFFEAE6D7),
  ),
];

/// Data awal realistis yang mencerminkan tampilan referensi Beranda.
List<SampleTransaction> buildInitialSampleTransactions() {
  return const <SampleTransaction>[
    SampleTransaction(
      id: 'tx-1',
      merchantName: 'Warkop Daeng',
      source: TransactionSource.qris,
      timeLabel: '12:30',
      amount: 18000,
      dayOffset: 0,
      isNeedsReview: true,
      icon: Icons.restaurant_rounded,
    ),
    SampleTransaction(
      id: 'tx-2',
      merchantName: 'Parkir Kampus',
      source: TransactionSource.cash,
      timeLabel: '11:15',
      amount: 2000,
      dayOffset: 0,
      categoryName: 'Transport',
      categoryColor: Color(0xFFC8DDF0),
      iconText: 'P',
    ),
    SampleTransaction(
      id: 'tx-3',
      merchantName: 'Kopi Kenangan',
      source: TransactionSource.qris,
      timeLabel: '09:40',
      amount: 22000,
      dayOffset: 0,
      categoryName: 'Jajan & Kopi',
      categoryColor: Color(0xFFF3E8FF),
      icon: Icons.local_cafe_outlined,
    ),
    SampleTransaction(
      id: 'tx-4',
      merchantName: 'Fotokopi Kampus',
      source: TransactionSource.cash,
      timeLabel: '14:10',
      amount: 6000,
      dayOffset: -1,
      categoryName: 'Akademik',
      categoryColor: Color(0xFFFEF3C7),
      icon: Icons.print_outlined,
    ),
    SampleTransaction(
      id: 'tx-5',
      merchantName: 'Mie Ayam Pak Eko',
      source: TransactionSource.qris,
      timeLabel: '18:25',
      amount: 15000,
      dayOffset: -1,
      categoryName: 'Makan & Minum',
      categoryColor: Color(0xFFF7DAD6),
      icon: Icons.restaurant_rounded,
    ),
    SampleTransaction(
      id: 'tx-6',
      merchantName: 'Air Galon Kos',
      source: TransactionSource.cash,
      timeLabel: '08:45',
      amount: 6000,
      dayOffset: -2,
      categoryName: 'Kebutuhan Kos',
      categoryColor: Color(0xFFDEE9DB),
      icon: Icons.water_drop_outlined,
    ),
  ];
}
