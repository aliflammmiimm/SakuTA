import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/models.dart';

/// Snapshot lengkap seluruh data lokal SakuTA untuk Backup & Restore JSON.
class SakutaBackupPayload {
  const SakutaBackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.preferences,
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.merchantRules,
    required this.quickPresets,
    required this.budgetCycles,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final Map<String, Object?> preferences;
  final List<WalletRecord> wallets;
  final List<CategoryRecord> categories;
  final List<TransactionRecord> transactions;
  final List<MerchantRuleRecord> merchantRules;
  final List<QuickPresetRecord> quickPresets;
  final List<BudgetCycleRecord> budgetCycles;
}

/// Layanan Backup & Restore 100% offline ke berkas `.json`.
class BackupService {
  const BackupService();

  static const int currentSchemaVersion = 1;
  static const String appSignature = 'SakuTA';

  String buildBackupJson({
    required String nickname,
    required bool autoCaptureEnabled,
    required bool dailyReminderEnabled,
    required bool widgetShowCashButton,
    required bool widgetShowMascot,
    required List<WalletRecord> wallets,
    required List<CategoryRecord> categories,
    required List<TransactionRecord> transactions,
    required List<MerchantRuleRecord> merchantRules,
    required List<QuickPresetRecord> quickPresets,
    required List<BudgetCycleRecord> budgetCycles,
    DateTime? exportedAt,
  }) {
    final timestamp = exportedAt ?? DateTime.now();
    final data = <String, Object?>{
      'app': appSignature,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': timestamp.toIso8601String(),
      'preferences': <String, Object?>{
        'nickname': nickname,
        'autoCaptureEnabled': autoCaptureEnabled,
        'dailyReminderEnabled': dailyReminderEnabled,
        'widgetShowCashButton': widgetShowCashButton,
        'widgetShowMascot': widgetShowMascot,
      },
      'wallets': wallets.map((w) => w.toMap()).toList(growable: false),
      'categories': categories.map((c) => c.toMap()).toList(growable: false),
      'transactions':
          transactions.map((t) => t.toMap()).toList(growable: false),
      'merchantRules':
          merchantRules.map((r) => r.toMap()).toList(growable: false),
      'quickPresets':
          quickPresets.map((q) => q.toMap()).toList(growable: false),
      'budgetCycles':
          budgetCycles.map((b) => b.toMap()).toList(growable: false),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  SakutaBackupPayload parseBackupJson(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const FormatException(
        'Format file tidak valid. Pastikan file adalah backup JSON SakuTA.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Struktur file backup JSON tidak dikenali.');
    }
    final Map<String, dynamic> map = decoded;
    if (map['app'] != appSignature) {
      throw const FormatException(
        'File ini bukan hasil backup dari aplikasi SakuTA.',
      );
    }

    List<Map<String, Object?>> readList(String key) {
      final rawList = map[key];
      if (rawList is! List) {
        throw FormatException('Bagian "$key" tidak ditemukan di file backup.');
      }
      return rawList
          .whereType<Map>()
          .map((m) => m.cast<String, Object?>())
          .toList(growable: false);
    }

    final prefsRaw = map['preferences'];
    final prefs = prefsRaw is Map
        ? prefsRaw.cast<String, Object?>()
        : const <String, Object?>{};

    final exportedRaw = map['exportedAt'] as String?;
    final exportedAt = (exportedRaw != null ? DateTime.tryParse(exportedRaw) : null) ??
        DateTime.now();

    return SakutaBackupPayload(
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ?? 1,
      exportedAt: exportedAt,
      preferences: prefs,
      wallets: readList('wallets').map(WalletRecord.fromMap).toList(growable: false),
      categories: readList('categories')
          .map(CategoryRecord.fromMap)
          .toList(growable: false),
      transactions: readList('transactions')
          .map(TransactionRecord.fromMap)
          .toList(growable: false),
      merchantRules: readList('merchantRules')
          .map(MerchantRuleRecord.fromMap)
          .toList(growable: false),
      quickPresets: readList('quickPresets')
          .map(QuickPresetRecord.fromMap)
          .toList(growable: false),
      budgetCycles: readList('budgetCycles')
          .map(BudgetCycleRecord.fromMap)
          .toList(growable: false),
    );
  }

  Future<File> exportAndShareBackup({
    required String nickname,
    required bool autoCaptureEnabled,
    required bool dailyReminderEnabled,
    required bool widgetShowCashButton,
    required bool widgetShowMascot,
    required List<WalletRecord> wallets,
    required List<CategoryRecord> categories,
    required List<TransactionRecord> transactions,
    required List<MerchantRuleRecord> merchantRules,
    required List<QuickPresetRecord> quickPresets,
    required List<BudgetCycleRecord> budgetCycles,
  }) async {
    final jsonContent = buildBackupJson(
      nickname: nickname,
      autoCaptureEnabled: autoCaptureEnabled,
      dailyReminderEnabled: dailyReminderEnabled,
      widgetShowCashButton: widgetShowCashButton,
      widgetShowMascot: widgetShowMascot,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      merchantRules: merchantRules,
      quickPresets: quickPresets,
      budgetCycles: budgetCycles,
    );

    final dir = await getTemporaryDirectory();
    final stamp = BudgetCycleRecord.formatSqlDate(DateTime.now());
    final filePath = p.join(dir.path, 'sakuta-backup-$stamp.json');
    final file = File(filePath);
    await file.writeAsString(jsonContent, encoding: utf8);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/json')],
        subject: 'Backup Data SakuTA ($stamp)',
        text: 'Cadangan lengkap offline SakuTA tanggal $stamp',
      ),
    );
    return file;
  }
}
