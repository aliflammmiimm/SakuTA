import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/models.dart';

/// Layanan ekspor tabel `transactions` ke berkas CSV (kompatibel Excel)
/// lalu dibagikan menggunakan `share_plus`.
class ExportService {
  const ExportService();

  /// Membangun string CSV UTF-8 dengan header bahasa Indonesia.
  String buildTransactionsCsv({
    required List<TransactionRecord> transactions,
    required List<WalletRecord> wallets,
    required List<CategoryRecord> categories,
  }) {
    final walletNames = <int, String>{
      for (final w in wallets)
        if (w.id != null) w.id!: w.name,
    };
    final categoryNames = <int, String>{
      for (final c in categories)
        if (c.id != null) c.id!: c.name,
    };

    final rows = <List<Object?>>[
      const <String>[
        'Tanggal',
        'Jam',
        'Tipe',
        'Sumber Input',
        'Dompet',
        'Dompet Tujuan',
        'Kategori',
        'Merchant / Catatan',
        'Nominal (Rp)',
        'Status Review',
      ],
      for (final tx in transactions)
        <Object?>[
          BudgetCycleRecord.formatSqlDate(tx.transactionDate),
          '${tx.transactionDate.hour.toString().padLeft(2, '0')}:${tx.transactionDate.minute.toString().padLeft(2, '0')}',
          tx.type,
          tx.inputSource,
          walletNames[tx.walletId] ?? 'Dompet #${tx.walletId}',
          tx.targetWalletId != null
              ? (walletNames[tx.targetWalletId] ?? 'Dompet #${tx.targetWalletId}')
              : '',
          tx.categoryId != null
              ? (categoryNames[tx.categoryId] ?? 'Kategori #${tx.categoryId}')
              : 'Belum Dikategorikan',
          tx.merchantName,
          tx.amount,
          tx.isNeedsReview ? 'Perlu Review' : 'Selesai',
        ],
    ];

    return csv.encode(rows);
  }

  /// Menyimpan CSV sementara (dengan UTF-8 BOM agar Excel membaca rapi)
  /// dan memanggil dialog berbagi sistem.
  Future<File> exportAndShareCsv({
    required List<TransactionRecord> transactions,
    required List<WalletRecord> wallets,
    required List<CategoryRecord> categories,
  }) async {
    final content = buildTransactionsCsv(
      transactions: transactions,
      wallets: wallets,
      categories: categories,
    );

    final dir = await getTemporaryDirectory();
    final stamp = BudgetCycleRecord.formatSqlDate(DateTime.now());
    final filePath = p.join(dir.path, 'sakuta-transaksi-$stamp.csv');
    final file = File(filePath);

    // Tambah UTF-8 BOM agar karakter Indonesia terbaca mulus di Excel.
    const bom = '\uFEFF';
    await file.writeAsString('$bom$content', encoding: utf8);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
        subject: 'Ekspor Transaksi SakuTA ($stamp)',
        text: 'Backup transaksi offline SakuTA tanggal $stamp',
      ),
    );

    return file;
  }
}
