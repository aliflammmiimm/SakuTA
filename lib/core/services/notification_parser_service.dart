import '../database/models.dart';

/// Tier parser yang berhasil mencocokkan notifikasi.
enum ParserTier {
  specific, // Tier 1: pola spesifik aplikasi e-wallet/m-banking populer
  generic, // Tier 2: fallback generik untuk aplikasi bank/e-wallet lain
}

/// Hasil parsing notifikasi transaksi e-wallet / m-banking lokal.
class ParsedNotificationResult {
  const ParsedNotificationResult({
    required this.walletId,
    this.targetWalletId,
    this.categoryId,
    required this.amount,
    required this.type,
    required this.inputSource,
    required this.merchantName,
    required this.rawNotification,
    required this.isNeedsReview,
    this.matchedRuleId,
    this.parserTier = ParserTier.generic,
  });

  final int walletId;
  final int? targetWalletId;
  final int? categoryId;
  final int amount;
  final String type; // expense | income | transfer
  final String inputSource; // auto_qris | auto_transfer
  final String merchantName;
  final String rawNotification;
  final bool isNeedsReview;
  final int? matchedRuleId;
  final ParserTier parserTier;

  TransactionRecord toTransactionRecord({DateTime? timestamp}) {
    final now = timestamp ?? DateTime.now();
    return TransactionRecord(
      walletId: walletId,
      targetWalletId: targetWalletId,
      categoryId: categoryId,
      amount: amount,
      type: type,
      inputSource: inputSource,
      merchantName: merchantName,
      rawNotification: rawNotification,
      isNeedsReview: isNeedsReview,
      transactionDate: now,
      createdAt: now,
    );
  }
}

/// Template Regex spesifik untuk aplikasi populer Indonesia (Tier 1).
class _SpecificAppPattern {
  const _SpecificAppPattern({
    required this.packageNames,
    required this.expensePatterns,
    this.incomePatterns = const <RegExp>[],
  });

  final List<String> packageNames;
  final List<RegExp> expensePatterns;
  final List<RegExp> incomePatterns;
}

/// Parser Regex **2-Tier** lokal untuk membaca notifikasi QRIS, Debit/Kredit,
/// dan Tarik Tunai ATM.
///
/// - **Tier 1 (Spesifik):** Pola regex akurat untuk e-wallet/m-banking populer
///   Indonesia (DANA, GoPay, ShopeePay, OVO, LinkAja, BCA/myBCA, Livin', BRImo,
///   BNI/wondr, SeaBank, Jago, BSI, blu, Jenius).
/// - **Tier 2 (Generik Fallback):** Pola fleksibel Bahasa Indonesia & Inggris
///   untuk aplikasi bank digital/daerah/kustom lainnya yang ditambahkan user.
class NotificationParserService {
  const NotificationParserService();

  static const List<String> _promoKeywords = <String>[
    'diskon',
    'cashback',
    'promo',
    'voucher',
    'yuk',
    'gratis',
    'hadiah',
    'undian',
    'kumpulkan poin',
    'tukar poin',
    'bonus saldo',
  ];

  static const List<String> _transferKeywords = <String>[
    'tarik tunai',
    'penarikan tunai',
    'cash withdrawal',
    'tarik saldo',
  ];

  static const List<String> _genericExpenseKeywords = <String>[
    'bayar',
    'pembayaran',
    'berhasil',
    'transaksi',
    'debit',
    'terdebit',
    'keluar',
    'kirim',
    'transfer ke',
    'qris',
    'sukses',
    'paid',
    'payment',
    'purchase',
    'spent',
  ];

  static const List<String> _genericIncomeKeywords = <String>[
    'dana masuk',
    'uang masuk',
    'menerima',
    'kredit',
    'transfer masuk',
    'top up berhasil',
    'topup berhasil',
    'saldo bertambah',
    'received',
  ];

  static final RegExp _genericAmountRegex = RegExp(
    r'(?:Rp\.?|IDR)\s*([\d.,]+)',
    caseSensitive: false,
  );

  static final RegExp _genericMerchantRegex = RegExp(
    r'(?:ke|di|at|to|merchant|kepada)\s+([A-Za-z0-9&\-\.\s]{2,42})',
    caseSensitive: false,
  );

  /// Tier 1: Pola spesifik per aplikasi populer Indonesia.
  static final List<_SpecificAppPattern> _tier1Patterns = <_SpecificAppPattern>[
    // DANA
    _SpecificAppPattern(
      packageNames: const <String>['id.dana'],
      expensePatterns: <RegExp>[
        RegExp(
          r'(?:bayar|pembayaran|transaksi)\s+(?:rp\.?\s*)?([\d.,]+)\s+(?:di|ke)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
        RegExp(
          r'(?:kamu\s+)?(?:telah\s+)?(?:membayar|kirim)\s+(?:rp\.?\s*)?([\d.,]+)\s+(?:ke|di)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
      incomePatterns: <RegExp>[
        RegExp(
          r'(?:menerima|dana masuk)\s+(?:rp\.?\s*)?([\d.,]+)\s+dari\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
    ),
    // GoPay / Gojek
    _SpecificAppPattern(
      packageNames: const <String>['com.gojek.app', 'com.gojek.gopay'],
      expensePatterns: <RegExp>[
        RegExp(
          r'(?:bayar|pembayaran)\s+(?:rp\.?\s*)?([\d.,]+)\s+(?:ke|di)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
        RegExp(
          r'gopay\s+.*?rp\.?\s*([\d.,]+)\s+(?:ke|di|at)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
    ),
    // ShopeePay
    _SpecificAppPattern(
      packageNames: const <String>['com.shopee.id'],
      expensePatterns: <RegExp>[
        RegExp(
          r'shopeepay\s+.*?rp\.?\s*([\d.,]+)\s+(?:di|ke)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
        RegExp(
          r'pembayaran\s+sebesar\s+rp\.?\s*([\d.,]+)\s+(?:di|ke)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
    ),
    // OVO & LinkAja
    _SpecificAppPattern(
      packageNames: const <String>['ovo.id', 'com.telkom.mwallet'],
      expensePatterns: <RegExp>[
        RegExp(
          r'(?:pembayaran|bayar)\s+(?:sebesar\s+)?rp\.?\s*([\d.,]+)\s+(?:di|ke)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
    ),
    // BCA / myBCA / blu / Mandiri Livin' / BRImo / BNI / wondr / SeaBank / Jago / BSI / Jenius
    _SpecificAppPattern(
      packageNames: const <String>[
        'com.bca',
        'com.bca.mybca.omni.android',
        'com.bcadigital.blu',
        'id.bmri.livin',
        'id.co.bri.brimo',
        'src.com.bni',
        'id.bni.wondr',
        'id.co.bankbkemobile.digitalbank',
        'com.jago.digitalBanking',
        'com.bsm.activity2',
        'co.id.bankbsi.superapp',
        'com.btpn.dc',
        'id.co.cimbniaga.mobile.android',
      ],
      expensePatterns: <RegExp>[
        RegExp(
          r'(?:qris|pembayaran|debit|transaksi|transfer)\s+(?:sebesar\s+|senilai\s+)?(?:rp\.?|idr)\s*([\d.,]+)\s+(?:di|ke|kepada)\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
        RegExp(
          r'(?:rp\.?|idr)\s*([\d.,]+)\s+(?:telah\s+)?(?:terdebit|berhasil\s+dibayar|berhasil\s+ke)\s+(?:di|ke|kepada\s+)?([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
      incomePatterns: <RegExp>[
        RegExp(
          r'(?:dana masuk|transfer masuk|kredit)\s+(?:sebesar\s+)?(?:rp\.?|idr)\s*([\d.,]+)\s+dari\s+([A-Za-z0-9&\-\.\s]{2,42})',
          caseSensitive: false,
        ),
      ],
    ),
  ];

  /// Mengecek apakah notifikasi hasil parsing merupakan duplikat dari
  /// transaksi yang baru saja tercatat (mencegah double-capture saat
  /// e-wallet/m-banking memperbarui notifikasi yang sama dalam hitungan detik).
  static bool isDuplicateNotification({
    required ParsedNotificationResult candidate,
    required List<TransactionRecord> recentTransactions,
    Duration window = const Duration(seconds: 60),
    DateTime? now,
  }) {
    final refTime = now ?? DateTime.now();
    final candidateMerchant = candidate.merchantName.trim().toLowerCase();

    for (final tx in recentTransactions) {
      final elapsed = refTime.difference(tx.createdAt).abs();
      if (elapsed > window) continue;
      if (tx.walletId == candidate.walletId &&
          tx.type == candidate.type &&
          tx.amount == candidate.amount &&
          tx.merchantName.trim().toLowerCase() == candidateMerchant) {
        return true;
      }
    }
    return false;
  }

  ParsedNotificationResult? parse({
    required String packageName,
    required String title,
    required String body,
    required List<WalletRecord> wallets,
    required List<MerchantRuleRecord> rules,
  }) {
    // 1. Cek apakah packageName ada di daftar dompet aktif.
    WalletRecord? sourceWallet;
    WalletRecord? cashWallet;
    final lowerPkg = packageName.toLowerCase();

    for (final w in wallets) {
      if (w.type == 'cash') {
        cashWallet = w;
      }
      if (w.isActive &&
          w.packageName != null &&
          w.packageName!.toLowerCase() == lowerPkg) {
        sourceWallet = w;
      }
    }
    if (sourceWallet == null || sourceWallet.id == null) return null;

    final raw = '${title.trim()} ${body.trim()}'.trim();
    if (raw.isEmpty) return null;
    final lower = raw.toLowerCase();

    // 2. Abaikan notifikasi promo.
    if (_promoKeywords.any(lower.contains)) return null;

    // 3. Deteksi Tarik Tunai ATM (Anti-Double Counting -> transfer ke Tunai).
    if (_transferKeywords.any(lower.contains)) {
      final transferAmount = _extractGenericAmount(raw);
      if (transferAmount == null || transferAmount <= 0) return null;
      return ParsedNotificationResult(
        walletId: sourceWallet.id!,
        targetWalletId: cashWallet?.id,
        amount: transferAmount,
        type: 'transfer',
        inputSource: 'auto_transfer',
        merchantName: 'Tarik Tunai ATM',
        rawNotification: raw,
        isNeedsReview: false,
        parserTier: ParserTier.generic,
      );
    }

    // 4. TIER 1: Parser spesifik aplikasi populer Indonesia.
    final tier1Result = _tryTier1(
      packageName: lowerPkg,
      text: body.isNotEmpty ? body : raw,
      raw: raw,
      sourceWallet: sourceWallet,
      rules: rules,
    );
    if (tier1Result != null) return tier1Result;

    // 5. TIER 2: Fallback generik untuk bank / e-wallet lainnya.
    return _tryTier2Generic(
      text: body.isNotEmpty ? body : title,
      raw: raw,
      lower: lower,
      sourceWallet: sourceWallet,
      rules: rules,
    );
  }

  ParsedNotificationResult? _tryTier1({
    required String packageName,
    required String text,
    required String raw,
    required WalletRecord sourceWallet,
    required List<MerchantRuleRecord> rules,
  }) {
    _SpecificAppPattern? appPattern;
    for (final p in _tier1Patterns) {
      if (p.packageNames.any((pkg) => pkg.toLowerCase() == packageName)) {
        appPattern = p;
        break;
      }
    }
    if (appPattern == null) return null;

    for (final regex in appPattern.expensePatterns) {
      final match = regex.firstMatch(text) ?? regex.firstMatch(raw);
      if (match != null) {
        final amount = _cleanAmount(match.group(1));
        if (amount == null || amount <= 0) continue;
        final merchant = _cleanMerchant(match.group(2) ?? 'Transaksi QRIS');
        final rule = _findMatchingRule(merchant, raw.toLowerCase(), rules);
        return ParsedNotificationResult(
          walletId: sourceWallet.id!,
          categoryId: rule?.categoryId,
          amount: amount,
          type: 'expense',
          inputSource: 'auto_qris',
          merchantName: merchant,
          rawNotification: raw,
          isNeedsReview: rule == null,
          matchedRuleId: rule?.id,
          parserTier: ParserTier.specific,
        );
      }
    }

    for (final regex in appPattern.incomePatterns) {
      final match = regex.firstMatch(text) ?? regex.firstMatch(raw);
      if (match != null) {
        final amount = _cleanAmount(match.group(1));
        if (amount == null || amount <= 0) continue;
        final sender = _cleanMerchant(match.group(2) ?? 'Dana Masuk');
        return ParsedNotificationResult(
          walletId: sourceWallet.id!,
          amount: amount,
          type: 'income',
          inputSource: 'auto_qris',
          merchantName: sender,
          rawNotification: raw,
          isNeedsReview: false,
          parserTier: ParserTier.specific,
        );
      }
    }

    return null;
  }

  ParsedNotificationResult? _tryTier2Generic({
    required String text,
    required String raw,
    required String lower,
    required WalletRecord sourceWallet,
    required List<MerchantRuleRecord> rules,
  }) {
    final amount = _extractGenericAmount(raw);
    if (amount == null || amount <= 0) return null;

    final isIncome = _genericIncomeKeywords.any(lower.contains);
    final isExpense = _genericExpenseKeywords.any(lower.contains);

    if (!isExpense && !isIncome) return null;

    final merchantMatch = _genericMerchantRegex.firstMatch(text) ??
        _genericMerchantRegex.firstMatch(raw);
    final merchant = merchantMatch != null
        ? _cleanMerchant(merchantMatch.group(1)!)
        : (isIncome && !isExpense ? 'Dana Masuk' : 'Transaksi ${sourceWallet.name}');

    if (isIncome && !isExpense) {
      return ParsedNotificationResult(
        walletId: sourceWallet.id!,
        amount: amount,
        type: 'income',
        inputSource: 'auto_qris',
        merchantName: merchant,
        rawNotification: raw,
        isNeedsReview: false,
        parserTier: ParserTier.generic,
      );
    }

    final rule = _findMatchingRule(merchant, lower, rules);
    return ParsedNotificationResult(
      walletId: sourceWallet.id!,
      categoryId: rule?.categoryId,
      amount: amount,
      type: 'expense',
      inputSource: 'auto_qris',
      merchantName: merchant,
      rawNotification: raw,
      isNeedsReview: rule == null,
      matchedRuleId: rule?.id,
      parserTier: ParserTier.generic,
    );
  }

  int? _extractGenericAmount(String raw) {
    final match = _genericAmountRegex.firstMatch(raw);
    if (match == null) return null;
    return _cleanAmount(match.group(1));
  }

  int? _cleanAmount(String? rawNumber) {
    if (rawNumber == null) return null;
    var normalized = rawNumber.trim();
    // Tangani desimal ",00" atau ".00" di akhir nominal bank (mis. IDR 25,000.00 / Rp25.000,00).
    normalized = normalized.replaceAll(RegExp(r'[.,]00$'), '');
    final digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  String _cleanMerchant(String raw) {
    var candidate = raw.trim();
    candidate = candidate
        .replaceAll(
          RegExp(
            r'\s+(berhasil|sebesar|senilai|pada|via|dengan|sukses|successful|completed|tgl|tanggal|ref).*$',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[.,;:]+$'), '')
        .trim();
    return candidate.isNotEmpty ? candidate : 'Transaksi QRIS';
  }

  MerchantRuleRecord? _findMatchingRule(
    String merchantName,
    String rawLower,
    List<MerchantRuleRecord> rules,
  ) {
    final merchantLower = merchantName.toLowerCase();
    for (final rule in rules) {
      final kw = rule.keyword.toLowerCase();
      if (merchantLower.contains(kw) || rawLower.contains(kw)) {
        return rule;
      }
    }
    return null;
  }
}
