import 'dart:math' as math;

import '../database/models.dart';

/// Hasil kalkulasi **Dynamic Daily Budget** untuk tanggal berjalan.
class DailyBudgetSummary {
  const DailyBudgetSummary({
    required this.dailyAllowance,
    required this.spentToday,
    required this.remainingToday,
    required this.remainingCyclePercent,
    required this.remainingDays,
  });

  final int dailyAllowance;
  final int spentToday;
  final int remainingToday;
  final int remainingCyclePercent;
  final int remainingDays;
}

/// Rincian kalkulasi saldo sebuah dompet.
class WalletBalanceBreakdown {
  const WalletBalanceBreakdown({
    required this.initialBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.totalTransferIn,
    required this.totalTransferOut,
  });

  final int initialBalance;
  final int totalIncome;
  final int totalExpense;
  final int totalTransferIn;
  final int totalTransferOut;

  int get totalTransferNet => totalTransferIn - totalTransferOut;

  int get netTransactions =>
      totalIncome - totalExpense + totalTransferIn - totalTransferOut;

  int get currentBalance => initialBalance + netTransactions;
}

/// Kalkulator inti **Dynamic Daily Budget** dan saldo dompet.
abstract final class BudgetCalculator {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Menghitung siklus baru otomatis jika `today > cycle.endDate`.
  /// Mengembalikan `null` apabila siklus saat ini masih berjalan atau belum dimulai.
  ///
  /// - Jika siklus merupakan **1 bulan kalender penuh** (tanggal 1 s/d hari
  ///   terakhir bulan tersebut), rollover maju per bulan kalender (mis.
  ///   `1–31 Des` → `1–31 Jan` → `1–28/29 Feb`).
  /// - Untuk rentang kustom (mingguan/2 mingguan/bebas), rollover mempertahankan
  ///   **durasi hari yang sama persis** (mis. `21–27 Des` → `28 Des–3 Jan`).
  static BudgetCycleRecord? computeRolloverCycle({
    required BudgetCycleRecord cycle,
    required DateTime today,
  }) {
    final start = dateOnly(cycle.startDate);
    final end = dateOnly(cycle.endDate);
    final nowDay = dateOnly(today);

    if (!nowDay.isAfter(end)) return null;

    DateTime newStart;
    DateTime newEnd;

    if (_isFullCalendarMonth(start, end)) {
      newStart = DateTime(start.year, start.month, 1);
      newEnd = DateTime(start.year, start.month + 1, 0);
      while (nowDay.isAfter(newEnd)) {
        newStart = DateTime(newStart.year, newStart.month + 1, 1);
        newEnd = DateTime(newStart.year, newStart.month + 1, 0);
      }
    } else {
      final durationDays = math.max(1, end.difference(start).inDays + 1);
      final daysPastEnd = nowDay.difference(end).inDays;
      final periodsElapsed = ((daysPastEnd - 1) ~/ durationDays) + 1;
      newStart = start.add(Duration(days: periodsElapsed * durationDays));
      newEnd = newStart.add(Duration(days: durationDays - 1));
    }

    return BudgetCycleRecord(
      startDate: newStart,
      endDate: newEnd,
      totalBudget: cycle.totalBudget,
      isActive: true,
    );
  }

  static bool _isFullCalendarMonth(DateTime start, DateTime end) {
    if (start.day != 1) return false;
    final lastDay = DateTime(start.year, start.month + 1, 0);
    return end.year == lastDay.year &&
        end.month == lastDay.month &&
        end.day == lastDay.day;
  }

  /// Menghitung jatah harian dinamis berdasarkan rumus blueprint SakuTA:
  /// ```dart
  /// remainingBeforeToday = cycle.totalBudget - spentBeforeToday
  /// remainingDays = max(1, cycle.endDate.difference(today).inDays + 1)
  /// dailyAllowance = (remainingBeforeToday / remainingDays).floor()
  /// remainingToday = dailyAllowance - spentToday
  /// ```
  static DailyBudgetSummary calculate({
    required BudgetCycleRecord cycle,
    required List<TransactionRecord> transactions,
    required DateTime today,
  }) {
    final start = dateOnly(cycle.startDate);
    final end = dateOnly(cycle.endDate);
    final nowDay = dateOnly(today);

    var spentBeforeToday = 0;
    var spentToday = 0;

    for (final tx in transactions) {
      // Abaikan `transfer` (Anti-Double Counting tarik tunai / ATM).
      if (tx.type != 'expense') continue;
      final txDay = dateOnly(tx.transactionDate);
      if (txDay.isBefore(start) || txDay.isAfter(end)) continue;

      if (txDay.isBefore(nowDay)) {
        spentBeforeToday += tx.amount;
      } else if (txDay.isAtSameMomentAs(nowDay)) {
        spentToday += tx.amount;
      }
    }

    final remainingBeforeToday = cycle.totalBudget - spentBeforeToday;
    final effectiveStart = nowDay.isBefore(start) ? start : nowDay;
    final remainingDays =
        math.max(1, end.difference(effectiveStart).inDays + 1);
    final dailyAllowance =
        math.max(0, (remainingBeforeToday / remainingDays).floor());
    final remainingToday = dailyAllowance - spentToday;

    final totalSpent = spentBeforeToday + spentToday;
    final remainingCyclePercent = cycle.totalBudget > 0
        ? (((cycle.totalBudget - totalSpent) / cycle.totalBudget) * 100)
            .round()
            .clamp(0, 100)
        : 0;

    return DailyBudgetSummary(
      dailyAllowance: dailyAllowance,
      spentToday: spentToday,
      remainingToday: remainingToday,
      remainingCyclePercent: remainingCyclePercent,
      remainingDays: remainingDays,
    );
  }

  /// Menghitung rincian saldo dompet:
  /// `initial_balance + total_income - total_expense ± total_transfer`.
  static WalletBalanceBreakdown calculateWalletBreakdown({
    required WalletRecord wallet,
    required List<TransactionRecord> transactions,
  }) {
    var totalIncome = 0;
    var totalExpense = 0;
    var totalTransferIn = 0;
    var totalTransferOut = 0;

    for (final tx in transactions) {
      if (tx.type == 'income' && tx.walletId == wallet.id) {
        totalIncome += tx.amount;
      } else if (tx.type == 'expense' && tx.walletId == wallet.id) {
        totalExpense += tx.amount;
      } else if (tx.type == 'transfer') {
        if (tx.walletId == wallet.id) {
          totalTransferOut += tx.amount;
        }
        if (tx.targetWalletId == wallet.id) {
          totalTransferIn += tx.amount;
        }
      }
    }

    return WalletBalanceBreakdown(
      initialBalance: wallet.initialBalance,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      totalTransferIn: totalTransferIn,
      totalTransferOut: totalTransferOut,
    );
  }

  /// Menghitung saldo aktual setiap dompet dari saldo awal + pemasukan + transfer masuk
  /// - pengeluaran - transfer keluar.
  static int calculateWalletBalance({
    required WalletRecord wallet,
    required List<TransactionRecord> transactions,
  }) {
    return calculateWalletBreakdown(
      wallet: wallet,
      transactions: transactions,
    ).currentBalance;
  }
}
