import 'package:flutter_test/flutter_test.dart';
import 'package:sakuta/core/database/models.dart';
import 'package:sakuta/core/services/backup_service.dart';
import 'package:sakuta/core/services/export_service.dart';
import 'package:sakuta/core/services/notification_parser_service.dart';
import 'package:sakuta/core/utils/budget_calculator.dart';

void main() {
  group('BudgetCalculator', () {
    test('menghitung Dynamic Daily Budget & mengabaikan transfer ATM', () {
      final cycle = BudgetCycleRecord(
        id: 1,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 10),
        totalBudget: 1000000,
        isActive: true,
      );

      final txs = <TransactionRecord>[
        // Kemarin keluar 100.000 -> sisa sebelum hari ini 900.000.
        TransactionRecord(
          id: 1,
          walletId: 2,
          amount: 100000,
          type: 'expense',
          inputSource: 'auto_qris',
          merchantName: 'Warkop',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 1, 12),
          createdAt: DateTime(2026, 12, 1, 12),
        ),
        // Tarik tunai ATM 200.000 -> transfer (TIDAK boleh memotong budget).
        TransactionRecord(
          id: 2,
          walletId: 5,
          targetWalletId: 1,
          amount: 200000,
          type: 'transfer',
          inputSource: 'auto_transfer',
          merchantName: 'Tarik Tunai ATM',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2, 10),
          createdAt: DateTime(2026, 12, 2, 10),
        ),
        // Hari ini (2 Des) keluar 30.000.
        TransactionRecord(
          id: 3,
          walletId: 1,
          amount: 30000,
          type: 'expense',
          inputSource: 'manual_cash',
          merchantName: 'Makan Siang',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2, 12),
          createdAt: DateTime(2026, 12, 2, 12),
        ),
      ];

      final summary = BudgetCalculator.calculate(
        cycle: cycle,
        transactions: txs,
        today: DateTime(2026, 12, 2),
      );

      // Sisa hari 2..10 = 9 hari. 900.000 / 9 = 100.000 per hari.
      expect(summary.remainingDays, 9);
      expect(summary.dailyAllowance, 100000);
      expect(summary.spentToday, 30000);
      expect(summary.remainingToday, 70000);
      expect(summary.remainingCyclePercent, 87);
    });

    test('menghitung saldo dompet Tunai bertambah saat transfer Tarik Tunai', () {
      const cash = WalletRecord(
        id: 1,
        name: 'Tunai',
        type: 'cash',
        initialBalance: 50000,
        isActive: true,
      );
      const bank = WalletRecord(
        id: 5,
        name: 'BCA Mobile',
        type: 'bank',
        packageName: 'com.bca',
        initialBalance: 500000,
        isActive: true,
      );
      final txs = <TransactionRecord>[
        TransactionRecord(
          id: 1,
          walletId: 5,
          targetWalletId: 1,
          amount: 100000,
          type: 'transfer',
          inputSource: 'auto_transfer',
          merchantName: 'Tarik Tunai ATM',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
      ];

      expect(
        BudgetCalculator.calculateWalletBalance(wallet: cash, transactions: txs),
        150000,
      );
      expect(
        BudgetCalculator.calculateWalletBalance(wallet: bank, transactions: txs),
        400000,
      );
    });

    test('calculateWalletBreakdown menghitung initial + income - expense ± transfer & rekonsiliasi', () {
      const ewallet = WalletRecord(
        id: 2,
        name: 'DANA',
        type: 'ewallet',
        packageName: 'id.dana',
        initialBalance: 100000,
        isActive: true,
      );
      final txs = <TransactionRecord>[
        TransactionRecord(
          id: 1,
          walletId: 2,
          amount: 50000,
          type: 'income',
          inputSource: 'auto_qris',
          merchantName: 'Transfer Masuk',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
        TransactionRecord(
          id: 2,
          walletId: 2,
          amount: 30000,
          type: 'expense',
          inputSource: 'auto_qris',
          merchantName: 'Warkop',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
        TransactionRecord(
          id: 3,
          walletId: 5,
          targetWalletId: 2,
          amount: 20000,
          type: 'transfer',
          inputSource: 'auto_transfer',
          merchantName: 'Top Up',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
        TransactionRecord(
          id: 4,
          walletId: 2,
          targetWalletId: 1,
          amount: 10000,
          type: 'transfer',
          inputSource: 'auto_transfer',
          merchantName: 'Tarik Tunai',
          isNeedsReview: false,
          transactionDate: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
      ];

      final b = BudgetCalculator.calculateWalletBreakdown(
        wallet: ewallet,
        transactions: txs,
      );
      expect(b.initialBalance, 100000);
      expect(b.totalIncome, 50000);
      expect(b.totalExpense, 30000);
      expect(b.totalTransferIn, 20000);
      expect(b.totalTransferOut, 10000);
      expect(b.totalTransferNet, 10000);
      expect(b.netTransactions, 30000);
      expect(b.currentBalance, 130000);

      // Rekonsiliasi: jika saldo asli di aplikasi DANA adalah Rp150.000,
      // maka saldo awal disesuaikan menjadi 150.000 - 30.000 = 120.000.
      const targetActual = 150000;
      final reconciledInitial = targetActual - b.netTransactions;
      expect(reconciledInitial, 120000);
      final afterReconcile = BudgetCalculator.calculateWalletBalance(
        wallet: ewallet.copyWith(initialBalance: reconciledInitial),
        transactions: txs,
      );
      expect(afterReconcile, targetActual);
    });

    test('menggunakan tanggal mulai jika siklus dimulai setelah hari ini', () {
      final cycle = BudgetCycleRecord(
        id: 2,
        startDate: DateTime(2026, 12, 28),
        endDate: DateTime(2026, 12, 30),
        totalBudget: 150000,
        isActive: true,
      );
      final summary = BudgetCalculator.calculate(
        cycle: cycle,
        transactions: const <TransactionRecord>[],
        today: DateTime(2026, 12, 25),
      );
      // 28, 29, 30 Des = 3 hari (bukan 6 hari dari 25 Des).
      expect(summary.remainingDays, 3);
      expect(summary.dailyAllowance, 50000);
    });

    test('computeRolloverCycle mengembalikan null jika siklus masih aktif atau belum mulai', () {
      final active = BudgetCycleRecord(
        id: 1,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        totalBudget: 1500000,
        isActive: true,
      );
      expect(
        BudgetCalculator.computeRolloverCycle(
          cycle: active,
          today: DateTime(2026, 12, 25),
        ),
        isNull,
      );
      expect(
        BudgetCalculator.computeRolloverCycle(
          cycle: active,
          today: DateTime(2026, 12, 31),
        ),
        isNull,
      );
    });

    test('computeRolloverCycle rollover otomatis rentang kustom & lompat beberapa siklus', () {
      final weekly = BudgetCycleRecord(
        id: 2,
        startDate: DateTime(2026, 12, 21),
        endDate: DateTime(2026, 12, 27),
        totalBudget: 150000,
        isActive: true,
      );
      final next = BudgetCalculator.computeRolloverCycle(
        cycle: weekly,
        today: DateTime(2026, 12, 28),
      );
      expect(next, isNotNull);
      expect(next!.startDate, DateTime(2026, 12, 28));
      expect(next.endDate, DateTime(2027, 1, 3));
      expect(next.totalBudget, 150000);

      // Lompat 3 siklus: 1-7 Des -> 22-28 Des saat hari ini 25 Des.
      final oldWeekly = BudgetCycleRecord(
        id: 3,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 7),
        totalBudget: 200000,
        isActive: true,
      );
      final jumped = BudgetCalculator.computeRolloverCycle(
        cycle: oldWeekly,
        today: DateTime(2026, 12, 25),
      );
      expect(jumped, isNotNull);
      expect(jumped!.startDate, DateTime(2026, 12, 22));
      expect(jumped.endDate, DateTime(2026, 12, 28));
      expect(jumped.totalBudget, 200000);
    });

    test('computeRolloverCycle mengikuti bulan kalender penuh termasuk tahun kabisat', () {
      final dec = BudgetCycleRecord(
        id: 4,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        totalBudget: 1500000,
        isActive: true,
      );
      final jan = BudgetCalculator.computeRolloverCycle(
        cycle: dec,
        today: DateTime(2027, 1, 5),
      );
      expect(jan, isNotNull);
      expect(jan!.startDate, DateTime(2027, 1, 1));
      expect(jan.endDate, DateTime(2027, 1, 31));

      final feb2027 = BudgetCalculator.computeRolloverCycle(
        cycle: jan,
        today: DateTime(2027, 2, 10),
      );
      expect(feb2027, isNotNull);
      expect(feb2027!.startDate, DateTime(2027, 2, 1));
      expect(feb2027.endDate, DateTime(2027, 2, 28));

      final jan2028 = BudgetCycleRecord(
        id: 5,
        startDate: DateTime(2028, 1, 1),
        endDate: DateTime(2028, 1, 31),
        totalBudget: 1500000,
        isActive: true,
      );
      final febLeap = BudgetCalculator.computeRolloverCycle(
        cycle: jan2028,
        today: DateTime(2028, 2, 1),
      );
      expect(febLeap, isNotNull);
      expect(febLeap!.startDate, DateTime(2028, 2, 1));
      expect(febLeap.endDate, DateTime(2028, 2, 29));
    });
  });

  group('NotificationParserService', () {
    const parser = NotificationParserService();
    const wallets = <WalletRecord>[
      WalletRecord(
        id: 1,
        name: 'Tunai',
        type: 'cash',
        initialBalance: 100000,
        isActive: true,
      ),
      WalletRecord(
        id: 2,
        name: 'DANA',
        type: 'ewallet',
        packageName: 'id.dana',
        initialBalance: 200000,
        isActive: true,
      ),
      WalletRecord(
        id: 5,
        name: 'BCA Mobile',
        type: 'bank',
        packageName: 'com.bca',
        initialBalance: 500000,
        isActive: true,
      ),
      WalletRecord(
        id: 6,
        name: 'Bank Daerah',
        type: 'bank',
        packageName: 'id.co.bankdaerah.mobile',
        initialBalance: 300000,
        isActive: true,
      ),
      WalletRecord(
        id: 7,
        name: 'SeaBank',
        type: 'bank',
        packageName: 'id.co.bankbkemobile.digitalbank',
        initialBalance: 400000,
        isActive: true,
      ),
    ];
    final rules = <MerchantRuleRecord>[
      MerchantRuleRecord(
        id: 10,
        keyword: 'warkop daeng',
        categoryId: 1,
        matchCount: 5,
        updatedAt: DateTime(2026, 12, 1),
      ),
    ];

    test('mengabaikan notifikasi promo', () {
      final result = parser.parse(
        packageName: 'id.dana',
        title: 'Promo Akhir Tahun',
        body: 'Yuk pakai voucher diskon cashback Rp20.000 sekarang!',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNull);
    });

    test('mendeteksi tarik tunai ATM sebagai transfer ke dompet Tunai', () {
      final result = parser.parse(
        packageName: 'com.bca',
        title: 'm-BCA',
        body: 'Tarik tunai Rp100.000 berhasil di ATM',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNotNull);
      expect(result!.type, 'transfer');
      expect(result.inputSource, 'auto_transfer');
      expect(result.targetWalletId, 1);
      expect(result.amount, 100000);
      expect(result.isNeedsReview, isFalse);
    });

    test('mencocokkan merchant ke aturan yang sudah tersimpan', () {
      final result = parser.parse(
        packageName: 'id.dana',
        title: 'Pembayaran Berhasil',
        body: 'Bayar Rp18.000 di Warkop Daeng berhasil',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNotNull);
      expect(result!.type, 'expense');
      expect(result.amount, 18000);
      expect(result.categoryId, 1);
      expect(result.isNeedsReview, isFalse);
      expect(result.matchedRuleId, 10);
    });

    test('menandai isNeedsReview bila merchant belum dikenal (Tier 1 spesifik)', () {
      final result = parser.parse(
        packageName: 'id.dana',
        title: 'Pembayaran Berhasil',
        body: 'Pembayaran Rp15.000 di Warung Mba Yanti berhasil',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNotNull);
      expect(result!.parserTier, ParserTier.specific);
      expect(result.amount, 15000);
      expect(result.merchantName, 'Warung Mba Yanti');
      expect(result.isNeedsReview, isTrue);
      expect(result.categoryId, isNull);
    });

    test('Tier 1 menangkap pemasukan BCA / SeaBank dengan akurat', () {
      final result = parser.parse(
        packageName: 'id.co.bankbkemobile.digitalbank',
        title: 'SeaBank',
        body: 'Dana masuk sebesar Rp250.000 dari Budi Santoso',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNotNull);
      expect(result!.parserTier, ParserTier.specific);
      expect(result.type, 'income');
      expect(result.amount, 250000);
      expect(result.merchantName, 'Budi Santoso');
      expect(result.isNeedsReview, isFalse);
    });

    test('Tier 2 generik fallback menangani bank kustom dengan IDR & desimal .00', () {
      final result = parser.parse(
        packageName: 'id.co.bankdaerah.mobile',
        title: 'Payment Successful',
        body: 'Payment IDR 25,000.00 at Kopi Kampus completed',
        wallets: wallets,
        rules: rules,
      );
      expect(result, isNotNull);
      expect(result!.parserTier, ParserTier.generic);
      expect(result.type, 'expense');
      expect(result.amount, 25000);
      expect(result.merchantName, 'Kopi Kampus');
      expect(result.isNeedsReview, isTrue);
    });

    test('Tier 2 generik fallback menangani Rp desimal ,00 & pemasukan', () {
      final expense = parser.parse(
        packageName: 'id.co.bankdaerah.mobile',
        title: 'Notifikasi Transaksi',
        body: 'Debit Rp45.000,00 di Warkop Daeng berhasil',
        wallets: wallets,
        rules: rules,
      );
      expect(expense, isNotNull);
      expect(expense!.parserTier, ParserTier.generic);
      expect(expense.type, 'expense');
      expect(expense.amount, 45000);
      expect(expense.categoryId, 1);
      expect(expense.isNeedsReview, isFalse);

      final income = parser.parse(
        packageName: 'id.co.bankdaerah.mobile',
        title: 'Info Saldo',
        body: 'Dana masuk Rp500.000,00 ke rekening Anda',
        wallets: wallets,
        rules: rules,
      );
      expect(income, isNotNull);
      expect(income!.parserTier, ParserTier.generic);
      expect(income.type, 'income');
      expect(income.amount, 500000);
    });

    test('isDuplicateNotification mendeteksi duplikat dalam window 60 detik', () {
      final now = DateTime(2026, 12, 26, 14, 0, 30);
      const candidate = ParsedNotificationResult(
        walletId: 2,
        amount: 15000,
        type: 'expense',
        inputSource: 'auto_qris',
        merchantName: 'Warung Mba Yanti',
        rawNotification: 'Bayar Rp15.000 di Warung Mba Yanti',
        isNeedsReview: true,
      );

      final recentSame = TransactionRecord(
        id: 1,
        walletId: 2,
        amount: 15000,
        type: 'expense',
        inputSource: 'auto_qris',
        merchantName: 'warung mba yanti',
        isNeedsReview: true,
        transactionDate: DateTime(2026, 12, 26, 14, 0, 10),
        createdAt: DateTime(2026, 12, 26, 14, 0, 10),
      );
      final olderSame = recentSame.copyWith(
        createdAt: DateTime(2026, 12, 26, 13, 58, 0),
      );

      expect(
        NotificationParserService.isDuplicateNotification(
          candidate: candidate,
          recentTransactions: <TransactionRecord>[recentSame],
          now: now,
        ),
        isTrue,
      );
      expect(
        NotificationParserService.isDuplicateNotification(
          candidate: candidate,
          recentTransactions: <TransactionRecord>[olderSame],
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('ExportService', () {
    test('menghasilkan CSV valid dengan header Indonesia', () {
      const exportService = ExportService();
      final csvText = exportService.buildTransactionsCsv(
        transactions: <TransactionRecord>[
          TransactionRecord(
            id: 1,
            walletId: 2,
            categoryId: 1,
            amount: 18000,
            type: 'expense',
            inputSource: 'auto_qris',
            merchantName: 'Warkop Daeng',
            isNeedsReview: false,
            transactionDate: DateTime(2026, 12, 24, 12, 30),
            createdAt: DateTime(2026, 12, 24, 12, 30),
          ),
        ],
        wallets: const <WalletRecord>[
          WalletRecord(
            id: 2,
            name: 'DANA',
            type: 'ewallet',
            packageName: 'id.dana',
            initialBalance: 0,
            isActive: true,
          ),
        ],
        categories: const <CategoryRecord>[
          CategoryRecord(
            id: 1,
            name: 'Makan & Minum',
            type: 'expense',
            iconName: 'restaurant',
            colorHex: '#F7DAD6',
            isDefault: true,
          ),
        ],
      );

      expect(csvText, contains('Tanggal,Jam,Tipe,Sumber Input'));
      expect(csvText, contains('2026-12-24,12:30,expense,auto_qris'));
      expect(csvText, contains('DANA'));
      expect(csvText, contains('Makan & Minum'));
      expect(csvText, contains('Warkop Daeng,18000,Selesai'));
    });
  });

  group('BackupService', () {
    test('round-trip backup JSON & validasi error file tidak valid', () {
      const backupService = BackupService();
      final now = DateTime(2026, 12, 26, 14, 45);
      final jsonStr = backupService.buildBackupJson(
        nickname: 'Ali',
        autoCaptureEnabled: true,
        dailyReminderEnabled: true,
        widgetShowCashButton: true,
        widgetShowMascot: true,
        wallets: const <WalletRecord>[
          WalletRecord(
            id: 1,
            name: 'Tunai',
            type: 'cash',
            initialBalance: 100000,
            isActive: true,
          ),
        ],
        categories: const <CategoryRecord>[
          CategoryRecord(
            id: 1,
            name: 'Makan & Minum',
            type: 'expense',
            iconName: 'restaurant',
            colorHex: '#F7DAD6',
            isDefault: true,
          ),
        ],
        transactions: <TransactionRecord>[
          TransactionRecord(
            id: 1,
            walletId: 1,
            categoryId: 1,
            amount: 15000,
            type: 'expense',
            inputSource: 'manual_cash',
            merchantName: 'Nasi Goreng',
            isNeedsReview: false,
            transactionDate: now,
            createdAt: now,
          ),
        ],
        merchantRules: <MerchantRuleRecord>[
          MerchantRuleRecord(
            id: 1,
            keyword: 'warkop',
            categoryId: 1,
            matchCount: 3,
            updatedAt: now,
          ),
        ],
        quickPresets: const <QuickPresetRecord>[
          QuickPresetRecord(
            id: 1,
            label: 'Parkir Motor',
            amount: 2000,
            categoryId: 1,
            walletId: 1,
            sortOrder: 0,
          ),
        ],
        budgetCycles: <BudgetCycleRecord>[
          BudgetCycleRecord(
            id: 1,
            startDate: DateTime(2026, 12, 1),
            endDate: DateTime(2026, 12, 31),
            totalBudget: 1500000,
            isActive: true,
          ),
        ],
        exportedAt: now,
      );

      final parsed = backupService.parseBackupJson(jsonStr);
      expect(parsed.preferences['nickname'], 'Ali');
      expect(parsed.wallets.length, 1);
      expect(parsed.categories.first.colorHex, '#F7DAD6');
      expect(parsed.transactions.first.merchantName, 'Nasi Goreng');
      expect(parsed.merchantRules.first.keyword, 'warkop');
      expect(parsed.quickPresets.first.amount, 2000);
      expect(parsed.budgetCycles.first.totalBudget, 1500000);

      expect(
        () => backupService.parseBackupJson('{"app":"OtherApp"}'),
        throwsFormatException,
      );
      expect(
        () => backupService.parseBackupJson('not json'),
        throwsFormatException,
      );
    });
  });
}
