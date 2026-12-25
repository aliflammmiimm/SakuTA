import 'package:flutter/material.dart';

/// Peta nama ikon (tersimpan di SQLite) ke `IconData` Material.
const Map<String, IconData> sakutaIconMap = <String, IconData>{
  'restaurant': Icons.restaurant_rounded,
  'transport': Icons.directions_bus_outlined,
  'bike': Icons.directions_bike_rounded,
  'book': Icons.menu_book_outlined,
  'home': Icons.home_outlined,
  'cafe': Icons.local_cafe_outlined,
  'category': Icons.category_outlined,
  'payments': Icons.payments_outlined,
  'school': Icons.school_outlined,
  'laptop': Icons.laptop_mac_outlined,
  'bag': Icons.shopping_bag_outlined,
  'water': Icons.water_drop_outlined,
  'print': Icons.print_outlined,
  'laundry': Icons.local_laundry_service_outlined,
  'receipt': Icons.receipt_long_outlined,
  'wallet': Icons.account_balance_wallet_outlined,
  'qr': Icons.qr_code_2_rounded,
  'bank': Icons.account_balance_outlined,
};

IconData iconFromName(String? name) {
  if (name == null || name.isEmpty) return Icons.receipt_long_outlined;
  return sakutaIconMap[name] ?? Icons.receipt_long_outlined;
}

String iconToName(IconData icon) {
  for (final entry in sakutaIconMap.entries) {
    if (entry.value.codePoint == icon.codePoint) {
      return entry.key;
    }
  }
  return 'receipt';
}

Color colorFromHex(String hex) {
  final clean = hex.replaceAll('#', '');
  final value = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
  return Color(value ?? 0xFFEAE6D7);
}

String colorToHex(Color color) {
  final argb = color.toARGB32() & 0x00FFFFFF;
  return '#${argb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// 1. Tabel `wallets`
class WalletRecord {
  const WalletRecord({
    this.id,
    required this.name,
    required this.type,
    this.packageName,
    required this.initialBalance,
    required this.isActive,
  });

  final int? id;
  final String name;
  final String type; // cash | ewallet | bank
  final String? packageName;
  final int initialBalance;
  final bool isActive;

  factory WalletRecord.fromMap(Map<String, Object?> map) {
    return WalletRecord(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      packageName: map['package_name'] as String?,
      initialBalance: (map['initial_balance'] as num).toInt(),
      isActive: (map['is_active'] as num).toInt() == 1,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'package_name': packageName,
        'initial_balance': initialBalance,
        'is_active': isActive ? 1 : 0,
      };

  WalletRecord copyWith({
    int? id,
    String? name,
    String? type,
    String? packageName,
    int? initialBalance,
    bool? isActive,
  }) {
    return WalletRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      packageName: packageName ?? this.packageName,
      initialBalance: initialBalance ?? this.initialBalance,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// 2. Tabel `categories`
class CategoryRecord {
  const CategoryRecord({
    this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    required this.isDefault,
  });

  final int? id;
  final String name;
  final String type; // expense | income
  final String iconName;
  final String colorHex;
  final bool isDefault;

  IconData get icon => iconFromName(iconName);
  Color get color => colorFromHex(colorHex);

  factory CategoryRecord.fromMap(Map<String, Object?> map) {
    return CategoryRecord(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      iconName: map['icon_name'] as String,
      colorHex: map['color_hex'] as String,
      isDefault: (map['is_default'] as num).toInt() == 1,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'icon_name': iconName,
        'color_hex': colorHex,
        'is_default': isDefault ? 1 : 0,
      };

  CategoryRecord copyWith({
    int? id,
    String? name,
    String? type,
    String? iconName,
    String? colorHex,
    bool? isDefault,
  }) {
    return CategoryRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

/// 3. Tabel `transactions`
class TransactionRecord {
  const TransactionRecord({
    this.id,
    required this.walletId,
    this.targetWalletId,
    this.categoryId,
    required this.amount,
    required this.type,
    required this.inputSource,
    required this.merchantName,
    this.rawNotification,
    required this.isNeedsReview,
    required this.transactionDate,
    required this.createdAt,
  });

  final int? id;
  final int walletId;
  final int? targetWalletId;
  final int? categoryId;
  final int amount;
  final String type; // expense | income | transfer
  final String inputSource; // auto_qris | manual_cash | auto_transfer
  final String merchantName;
  final String? rawNotification;
  final bool isNeedsReview;
  final DateTime transactionDate;
  final DateTime createdAt;

  factory TransactionRecord.fromMap(Map<String, Object?> map) {
    return TransactionRecord(
      id: map['id'] as int?,
      walletId: (map['wallet_id'] as num).toInt(),
      targetWalletId: (map['target_wallet_id'] as num?)?.toInt(),
      categoryId: (map['category_id'] as num?)?.toInt(),
      amount: (map['amount'] as num).toInt(),
      type: map['type'] as String,
      inputSource: map['input_source'] as String,
      merchantName: map['merchant_name'] as String,
      rawNotification: map['raw_notification'] as String?,
      isNeedsReview: (map['is_needs_review'] as num).toInt() == 1,
      transactionDate: DateTime.parse(map['transaction_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'wallet_id': walletId,
        'target_wallet_id': targetWalletId,
        'category_id': categoryId,
        'amount': amount,
        'type': type,
        'input_source': inputSource,
        'merchant_name': merchantName,
        'raw_notification': rawNotification,
        'is_needs_review': isNeedsReview ? 1 : 0,
        'transaction_date': transactionDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  TransactionRecord copyWith({
    int? id,
    int? walletId,
    int? targetWalletId,
    int? categoryId,
    int? amount,
    String? type,
    String? inputSource,
    String? merchantName,
    String? rawNotification,
    bool? isNeedsReview,
    DateTime? transactionDate,
    DateTime? createdAt,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      walletId: walletId ?? this.walletId,
      targetWalletId: targetWalletId ?? this.targetWalletId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      inputSource: inputSource ?? this.inputSource,
      merchantName: merchantName ?? this.merchantName,
      rawNotification: rawNotification ?? this.rawNotification,
      isNeedsReview: isNeedsReview ?? this.isNeedsReview,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// 4. Tabel `merchant_rules`
class MerchantRuleRecord {
  const MerchantRuleRecord({
    this.id,
    required this.keyword,
    required this.categoryId,
    required this.matchCount,
    required this.updatedAt,
  });

  final int? id;
  final String keyword;
  final int categoryId;
  final int matchCount;
  final DateTime updatedAt;

  factory MerchantRuleRecord.fromMap(Map<String, Object?> map) {
    return MerchantRuleRecord(
      id: map['id'] as int?,
      keyword: map['keyword'] as String,
      categoryId: (map['category_id'] as num).toInt(),
      matchCount: (map['match_count'] as num).toInt(),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'keyword': keyword.toLowerCase(),
        'category_id': categoryId,
        'match_count': matchCount,
        'updated_at': updatedAt.toIso8601String(),
      };
}

/// 5. Tabel `quick_presets`
class QuickPresetRecord {
  const QuickPresetRecord({
    this.id,
    required this.label,
    required this.amount,
    required this.categoryId,
    required this.walletId,
    required this.sortOrder,
  });

  final int? id;
  final String label;
  final int amount;
  final int categoryId;
  final int walletId;
  final int sortOrder;

  factory QuickPresetRecord.fromMap(Map<String, Object?> map) {
    return QuickPresetRecord(
      id: map['id'] as int?,
      label: map['label'] as String,
      amount: (map['amount'] as num).toInt(),
      categoryId: (map['category_id'] as num).toInt(),
      walletId: (map['wallet_id'] as num).toInt(),
      sortOrder: (map['sort_order'] as num).toInt(),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'label': label,
        'amount': amount,
        'category_id': categoryId,
        'wallet_id': walletId,
        'sort_order': sortOrder,
      };
}

/// 6. Tabel `budget_cycles`
class BudgetCycleRecord {
  const BudgetCycleRecord({
    this.id,
    required this.startDate,
    required this.endDate,
    required this.totalBudget,
    required this.isActive,
  });

  final int? id;
  final DateTime startDate;
  final DateTime endDate;
  final int totalBudget;
  final bool isActive;

  factory BudgetCycleRecord.fromMap(Map<String, Object?> map) {
    return BudgetCycleRecord(
      id: map['id'] as int?,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      totalBudget: (map['total_budget'] as num).toInt(),
      isActive: (map['is_active'] as num).toInt() == 1,
    );
  }

  static String formatSqlDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'start_date': formatSqlDate(startDate),
        'end_date': formatSqlDate(endDate),
        'total_budget': totalBudget,
        'is_active': isActive ? 1 : 0,
      };
}
