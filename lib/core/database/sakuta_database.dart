import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Database SQLite lokal 100% offline untuk SakuTA (6 tabel sesuai blueprint).
class SakutaDatabase {
  SakutaDatabase._();

  static final SakutaDatabase instance = SakutaDatabase._();
  static const String _dbName = 'sakuta.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedInitialData(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        package_name TEXT,
        initial_balance INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        wallet_id INTEGER NOT NULL,
        target_wallet_id INTEGER,
        category_id INTEGER,
        amount INTEGER NOT NULL,
        type TEXT NOT NULL,
        input_source TEXT NOT NULL,
        merchant_name TEXT NOT NULL,
        raw_notification TEXT,
        is_needs_review INTEGER NOT NULL DEFAULT 0,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (target_wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE merchant_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        keyword TEXT NOT NULL UNIQUE,
        category_id INTEGER NOT NULL,
        match_count INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quick_presets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        amount INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        wallet_id INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_cycles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        total_budget INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(transaction_date)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_review ON transactions(is_needs_review)',
    );
  }

  /// Seed data awal sesuai blueprint saat pertama kali aplikasi diinstal.
  Future<void> _seedInitialData(Database db) async {
    // 1. Wallet Tunai selalu tersedia; e-wallet/m-banking dideteksi otomatis
    //    via `installed_apps` atau ditambahkan manual oleh pengguna.
    final tunaiId = await db.insert('wallets', const {
      'name': 'Tunai',
      'type': 'cash',
      'package_name': null,
      'initial_balance': 0,
      'is_active': 1,
    });

    // 2. Categories (Expense)
    final makanId = await db.insert('categories', const {
      'name': 'Makan & Minum',
      'type': 'expense',
      'icon_name': 'restaurant',
      'color_hex': '#F7DAD6',
      'is_default': 1,
    });
    final transportId = await db.insert('categories', const {
      'name': 'Transport',
      'type': 'expense',
      'icon_name': 'transport',
      'color_hex': '#C8DDF0',
      'is_default': 1,
    });
    final akademikId = await db.insert('categories', const {
      'name': 'Akademik',
      'type': 'expense',
      'icon_name': 'book',
      'color_hex': '#FEF3C7',
      'is_default': 1,
    });
    final kosId = await db.insert('categories', const {
      'name': 'Kebutuhan Kos',
      'type': 'expense',
      'icon_name': 'home',
      'color_hex': '#DEE9DB',
      'is_default': 1,
    });
    await db.insert('categories', const {
      'name': 'Jajan & Kopi',
      'type': 'expense',
      'icon_name': 'cafe',
      'color_hex': '#F3E8FF',
      'is_default': 1,
    });
    await db.insert('categories', const {
      'name': 'Lainnya',
      'type': 'expense',
      'icon_name': 'category',
      'color_hex': '#EAE6D7',
      'is_default': 1,
    });

    // 3. Categories (Income)
    await db.insert('categories', const {
      'name': 'Uang Bulanan',
      'type': 'income',
      'icon_name': 'payments',
      'color_hex': '#DEE9DB',
      'is_default': 1,
    });
    await db.insert('categories', const {
      'name': 'Beasiswa',
      'type': 'income',
      'icon_name': 'school',
      'color_hex': '#C8DDF0',
      'is_default': 1,
    });
    await db.insert('categories', const {
      'name': 'Freelance',
      'type': 'income',
      'icon_name': 'laptop',
      'color_hex': '#FEF3C7',
      'is_default': 1,
    });
    await db.insert('categories', const {
      'name': 'Lainnya',
      'type': 'income',
      'icon_name': 'category',
      'color_hex': '#EAE6D7',
      'is_default': 1,
    });

    // 4. Quick Presets
    await db.insert('quick_presets', {
      'label': 'Parkir Motor',
      'amount': 2000,
      'category_id': transportId,
      'wallet_id': tunaiId,
      'sort_order': 0,
    });
    await db.insert('quick_presets', {
      'label': 'Air Galon',
      'amount': 6000,
      'category_id': kosId,
      'wallet_id': tunaiId,
      'sort_order': 1,
    });
    await db.insert('quick_presets', {
      'label': 'Print & Fotokopi',
      'amount': 3000,
      'category_id': akademikId,
      'wallet_id': tunaiId,
      'sort_order': 2,
    });
    await db.insert('quick_presets', {
      'label': 'Es Teh',
      'amount': 5000,
      'category_id': makanId,
      'wallet_id': tunaiId,
      'sort_order': 3,
    });
  }

  // -------------------- WALLETS --------------------

  Future<List<WalletRecord>> getWallets() async {
    final db = await database;
    final rows = await db.query('wallets', orderBy: 'id ASC');
    return rows.map(WalletRecord.fromMap).toList(growable: false);
  }

  Future<void> setWalletActive(int id, bool isActive) async {
    final db = await database;
    await db.update(
      'wallets',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateWalletInitialBalance(int id, int initialBalance) async {
    final db = await database;
    await db.update(
      'wallets',
      {'initial_balance': initialBalance},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int?> insertWalletIfMissing({
    required String name,
    required String type,
    required String packageName,
    int initialBalance = 0,
    bool isActive = true,
  }) async {
    final db = await database;
    final existing = await db.query(
      'wallets',
      where: 'LOWER(package_name) = ?',
      whereArgs: [packageName.toLowerCase()],
      limit: 1,
    );
    if (existing.isNotEmpty) return null;

    return db.insert('wallets', {
      'name': name,
      'type': type,
      'package_name': packageName,
      'initial_balance': initialBalance,
      'is_active': isActive ? 1 : 0,
    });
  }

  /// Menghapus aplikasi terpantau jika belum punya riwayat transaksi/preset.
  /// Jika masih direferensikan, otomatis dinonaktifkan (`is_active = 0`)
  /// agar riwayat keuangan tetap utuh dan tidak memicu FK error.
  /// Mengembalikan `true` jika terhapus permanen, `false` jika dinonaktifkan.
  Future<bool> deleteWallet(int id) async {
    final db = await database;
    final txRefs = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM transactions WHERE wallet_id = ? OR target_wallet_id = ?',
      [id, id],
    );
    final presetRefs = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM quick_presets WHERE wallet_id = ?',
      [id],
    );
    final txCount = (txRefs.first['cnt'] as num?)?.toInt() ?? 0;
    final presetCount = (presetRefs.first['cnt'] as num?)?.toInt() ?? 0;

    if (txCount > 0 || presetCount > 0) {
      await db.update(
        'wallets',
        {'is_active': 0},
        where: 'id = ? AND type != ?',
        whereArgs: [id, 'cash'],
      );
      return false;
    }

    await db.delete(
      'wallets',
      where: 'id = ? AND type != ?',
      whereArgs: [id, 'cash'],
    );
    return true;
  }

  // -------------------- CATEGORIES --------------------

  Future<List<CategoryRecord>> getCategories({String? type}) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'id ASC',
    );
    return rows.map(CategoryRecord.fromMap).toList(growable: false);
  }

  Future<int> insertCategory(CategoryRecord category) async {
    final db = await database;
    return db.insert('categories', category.toMap());
  }

  Future<void> updateCategory(CategoryRecord category) async {
    if (category.id == null) return;
    final db = await database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> deleteCategory(int id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- TRANSACTIONS --------------------

  Future<List<TransactionRecord>> getTransactions() async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      orderBy: 'transaction_date DESC, id DESC',
    );
    return rows.map(TransactionRecord.fromMap).toList(growable: false);
  }

  Future<int> insertTransaction(TransactionRecord tx) async {
    final db = await database;
    return db.insert('transactions', tx.toMap());
  }

  Future<void> updateTransaction(TransactionRecord tx) async {
    if (tx.id == null) return;
    final db = await database;
    await db.update(
      'transactions',
      tx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> assignTransactionCategory({
    required int txId,
    required int categoryId,
    required String merchantKeyword,
  }) async {
    final db = await database;
    final nowIso = DateTime.now().toIso8601String();
    final kw = merchantKeyword.trim().toLowerCase();

    await db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_id': categoryId, 'is_needs_review': 0},
        where: 'id = ?',
        whereArgs: [txId],
      );

      if (kw.isNotEmpty) {
        final existing = await txn.query(
          'merchant_rules',
          where: 'keyword = ?',
          whereArgs: [kw],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('merchant_rules', {
            'keyword': kw,
            'category_id': categoryId,
            'match_count': 1,
            'updated_at': nowIso,
          });
        } else {
          final currentCount = (existing.first['match_count'] as num).toInt();
          await txn.update(
            'merchant_rules',
            {
              'category_id': categoryId,
              'match_count': currentCount + 1,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: [existing.first['id']],
          );
        }
      }
    });
  }

  Future<void> incrementRuleMatch(int ruleId) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE merchant_rules SET match_count = match_count + 1, updated_at = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), ruleId],
    );
  }

  // -------------------- MERCHANT RULES --------------------

  Future<List<MerchantRuleRecord>> getMerchantRules() async {
    final db = await database;
    final rows = await db.query(
      'merchant_rules',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(MerchantRuleRecord.fromMap).toList(growable: false);
  }

  Future<int> upsertMerchantRule({
    required String keyword,
    required int categoryId,
  }) async {
    final db = await database;
    final kw = keyword.trim().toLowerCase();
    final nowIso = DateTime.now().toIso8601String();
    final existing = await db.query(
      'merchant_rules',
      where: 'keyword = ?',
      whereArgs: [kw],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final id = (existing.first['id'] as num).toInt();
      await db.update(
        'merchant_rules',
        {'category_id': categoryId, 'updated_at': nowIso},
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
    return db.insert('merchant_rules', {
      'keyword': kw,
      'category_id': categoryId,
      'match_count': 0,
      'updated_at': nowIso,
    });
  }

  Future<void> updateMerchantRule(MerchantRuleRecord rule) async {
    if (rule.id == null) return;
    final db = await database;
    await db.update(
      'merchant_rules',
      rule.toMap(),
      where: 'id = ?',
      whereArgs: [rule.id],
    );
  }

  Future<void> deleteMerchantRule(int id) async {
    final db = await database;
    await db.delete('merchant_rules', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- QUICK PRESETS --------------------

  Future<List<QuickPresetRecord>> getQuickPresets() async {
    final db = await database;
    final rows = await db.query(
      'quick_presets',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(QuickPresetRecord.fromMap).toList(growable: false);
  }

  Future<int> insertQuickPreset(QuickPresetRecord preset) async {
    final db = await database;
    return db.insert('quick_presets', preset.toMap());
  }

  Future<void> updateQuickPreset(QuickPresetRecord preset) async {
    if (preset.id == null) return;
    final db = await database;
    await db.update(
      'quick_presets',
      preset.toMap(),
      where: 'id = ?',
      whereArgs: [preset.id],
    );
  }

  Future<void> deleteQuickPreset(int id) async {
    final db = await database;
    await db.delete('quick_presets', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- BUDGET CYCLES --------------------

  Future<BudgetCycleRecord?> getActiveBudgetCycle() async {
    final db = await database;
    final rows = await db.query(
      'budget_cycles',
      where: 'is_active = 1',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return BudgetCycleRecord.fromMap(rows.first);
  }

  Future<BudgetCycleRecord> saveActiveBudgetCycle({
    required DateTime startDate,
    required DateTime endDate,
    required int totalBudget,
  }) async {
    final db = await database;
    final record = BudgetCycleRecord(
      startDate: startDate,
      endDate: endDate,
      totalBudget: totalBudget,
      isActive: true,
    );

    final id = await db.transaction((txn) async {
      await txn.update('budget_cycles', {'is_active': 0});
      return txn.insert('budget_cycles', record.toMap());
    });

    return BudgetCycleRecord(
      id: id,
      startDate: startDate,
      endDate: endDate,
      totalBudget: totalBudget,
      isActive: true,
    );
  }

  Future<List<BudgetCycleRecord>> getAllBudgetCycles() async {
    final db = await database;
    final rows = await db.query('budget_cycles', orderBy: 'id ASC');
    return rows.map(BudgetCycleRecord.fromMap).toList(growable: false);
  }

  /// Memulihkan seluruh 6 tabel dari snapshot JSON secara atomik dalam satu
  /// transaksi SQLite dengan mempertahankan ID & integritas *foreign key*.
  Future<void> restoreAllData({
    required List<WalletRecord> wallets,
    required List<CategoryRecord> categories,
    required List<TransactionRecord> transactions,
    required List<MerchantRuleRecord> merchantRules,
    required List<QuickPresetRecord> quickPresets,
    required List<BudgetCycleRecord> budgetCycles,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      // Hapus dari tabel anak dulu agar FK tetap valid.
      await txn.delete('transactions');
      await txn.delete('merchant_rules');
      await txn.delete('quick_presets');
      await txn.delete('budget_cycles');
      await txn.delete('categories');
      await txn.delete('wallets');

      // Masukkan kembali dari tabel induk terlebih dahulu.
      for (final w in wallets) {
        await txn.insert('wallets', w.toMap());
      }
      for (final c in categories) {
        await txn.insert('categories', c.toMap());
      }
      for (final b in budgetCycles) {
        await txn.insert('budget_cycles', b.toMap());
      }
      for (final q in quickPresets) {
        await txn.insert('quick_presets', q.toMap());
      }
      for (final r in merchantRules) {
        await txn.insert('merchant_rules', r.toMap());
      }
      for (final t in transactions) {
        await txn.insert('transactions', t.toMap());
      }
    });
  }
}
