import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/database/models.dart';
import '../../core/services/installed_apps_service.dart';
import '../../core/services/known_finance_apps.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/budget_calculator.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/saku_toggle_switch.dart';
import 'app_picker_sheet.dart';
import 'edit_wallet_balance_sheet.dart';
import 'merchant_rules_screen.dart';
import '../home/models/sample_transaction.dart';

class _WalletCardItem {
  const _WalletCardItem({
    this.id,
    required this.name,
    required this.breakdown,
    required this.icon,
    required this.isCash,
    this.usageCount = 0,
    this.isActive = true,
  });

  final int? id;
  final String name;
  final WalletBalanceBreakdown breakdown;
  final IconData icon;
  final bool isCash;
  final int usageCount;
  final bool isActive;

  int get balance => breakdown.currentBalance;
  int get initialBalance => breakdown.initialBalance;
}

class _MonitoredAppItem {
  const _MonitoredAppItem({
    this.id,
    required this.name,
    required this.packageName,
    required this.enabled,
    this.usageCount = 0,
  });

  final int? id;
  final String name;
  final String packageName;
  final bool enabled;
  final int usageCount;

  bool get isTier1 => findKnownFinanceApp(packageName) != null;

  _MonitoredAppItem copyWith({bool? enabled}) {
    return _MonitoredAppItem(
      id: id,
      name: name,
      packageName: packageName,
      enabled: enabled ?? this.enabled,
      usageCount: usageCount,
    );
  }
}

const List<_WalletCardItem> _initialWallets = <_WalletCardItem>[
  _WalletCardItem(
    name: 'Tunai',
    breakdown: WalletBalanceBreakdown(
      initialBalance: 120000,
      totalIncome: 0,
      totalExpense: 0,
      totalTransferIn: 0,
      totalTransferOut: 0,
    ),
    icon: Icons.payments_outlined,
    isCash: true,
  ),
  _WalletCardItem(
    name: 'DANA',
    breakdown: WalletBalanceBreakdown(
      initialBalance: 245000,
      totalIncome: 0,
      totalExpense: 0,
      totalTransferIn: 0,
      totalTransferOut: 0,
    ),
    icon: Icons.account_balance_wallet_outlined,
    isCash: false,
  ),
  _WalletCardItem(
    name: 'GoPay',
    breakdown: WalletBalanceBreakdown(
      initialBalance: 85000,
      totalIncome: 0,
      totalExpense: 0,
      totalTransferIn: 0,
      totalTransferOut: 0,
    ),
    icon: Icons.qr_code_2_rounded,
    isCash: false,
  ),
  _WalletCardItem(
    name: 'BCA Mobile',
    breakdown: WalletBalanceBreakdown(
      initialBalance: 650000,
      totalIncome: 0,
      totalExpense: 0,
      totalTransferIn: 0,
      totalTransferOut: 0,
    ),
    icon: Icons.account_balance_outlined,
    isCash: false,
  ),
];

List<MerchantRuleItem> _buildInitialRules() {
  const seeds = <(String, String, int)>[
    ('warkop daeng', 'Makan & Minum', 12),
    ('kopi kenangan', 'Jajan & Kopi', 8),
    ('parkir kampus', 'Transport', 15),
    ('indomaret', 'Kebutuhan Kos', 6),
    ('alfamart', 'Kebutuhan Kos', 5),
    ('mie ayam pak eko', 'Makan & Minum', 9),
    ('warung bu sri', 'Makan & Minum', 7),
    ('fotokopi kampus', 'Akademik', 4),
    ('print center', 'Akademik', 3),
    ('grabfood', 'Makan & Minum', 11),
    ('gofood', 'Makan & Minum', 10),
    ('goride', 'Transport', 6),
    ('grab bike', 'Transport', 4),
    ('mixue', 'Jajan & Kopi', 3),
    ('janji jiwa', 'Jajan & Kopi', 5),
    ('es teh indonesia', 'Jajan & Kopi', 4),
    ('depot air galon', 'Kebutuhan Kos', 6),
    ('laundry kiloan', 'Kebutuhan Kos', 3),
    ('gramedia', 'Akademik', 2),
    ('tokopedia', 'Lainnya', 4),
    ('shopee', 'Lainnya', 5),
    ('spbu pertamina', 'Transport', 3),
    ('nasi padang', 'Makan & Minum', 7),
    ('bakso mas boy', 'Makan & Minum', 4),
  ];

  return List<MerchantRuleItem>.generate(
    seeds.length,
    (index) => MerchantRuleItem(
      id: 'rule-${index + 1}',
      keyword: seeds[index].$1,
      categoryName: seeds[index].$2,
      matchCount: seeds[index].$3,
    ),
  );
}

/// Halaman Dompet & Auto-Capture SakuTA.
class WalletsScreen extends StatefulWidget {
  const WalletsScreen({
    super.key,
    this.liveWallets,
    this.liveTransactions,
    this.liveAutoCaptureEnabled,
    this.liveRules,
    this.liveExpenseCategories,
    this.onAutoCaptureChanged,
    this.onToggleWalletActive,
    this.onEditWalletBalance,
    this.onRulesChanged,
    this.loadDeviceApps,
    this.onAddMonitoredApp,
    this.onRemoveMonitoredApp,
    this.onRescanApps,
  });

  final List<WalletRecord>? liveWallets;
  final List<TransactionRecord>? liveTransactions;
  final bool? liveAutoCaptureEnabled;
  final List<MerchantRuleItem>? liveRules;
  final List<QuickCategoryOption>? liveExpenseCategories;
  final ValueChanged<bool>? onAutoCaptureChanged;
  final void Function(int walletId, bool isActive)? onToggleWalletActive;
  final void Function(int walletId, int initialBalance)? onEditWalletBalance;
  final ValueChanged<List<MerchantRuleItem>>? onRulesChanged;
  final Future<List<DeviceAppItem>> Function()? loadDeviceApps;
  final ValueChanged<DeviceAppItem>? onAddMonitoredApp;
  final Future<bool> Function(int walletId)? onRemoveMonitoredApp;
  final Future<void> Function()? onRescanApps;

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  bool _localAutoCaptureEnabled = true;

  bool get _autoCaptureEnabled =>
      widget.liveAutoCaptureEnabled ?? _localAutoCaptureEnabled;

  List<_MonitoredAppItem> _localMonitoredApps = const <_MonitoredAppItem>[
    _MonitoredAppItem(
      name: 'DANA',
      packageName: 'id.dana',
      enabled: true,
    ),
    _MonitoredAppItem(
      name: 'GoPay',
      packageName: 'com.gojek.app',
      enabled: true,
    ),
    _MonitoredAppItem(
      name: 'ShopeePay',
      packageName: 'com.shopee.id',
      enabled: true,
    ),
    _MonitoredAppItem(
      name: 'BCA Mobile',
      packageName: 'com.bca',
      enabled: true,
    ),
  ];

  late List<MerchantRuleItem> _localRules;
  final Map<String, int> _localInitialOverrides = <String, int>{};

  List<MerchantRuleItem> get _rules => widget.liveRules ?? _localRules;

  static const int _maxVisibleItems = 4;

  Map<int, int> _computeUsageCounts(List<TransactionRecord> txs) {
    final counts = <int, int>{};
    for (final tx in txs) {
      counts[tx.walletId] = (counts[tx.walletId] ?? 0) + 1;
      if (tx.targetWalletId != null && tx.targetWalletId != tx.walletId) {
        counts[tx.targetWalletId!] = (counts[tx.targetWalletId!] ?? 0) + 1;
      }
    }
    return counts;
  }

  List<_WalletCardItem> get _walletCards {
    final live = widget.liveWallets;
    if (live == null || live.isEmpty) {
      return _initialWallets.map((item) {
        final override = _localInitialOverrides[item.name];
        if (override == null) return item;
        return _WalletCardItem(
          id: item.id,
          name: item.name,
          breakdown: WalletBalanceBreakdown(
            initialBalance: override,
            totalIncome: item.breakdown.totalIncome,
            totalExpense: item.breakdown.totalExpense,
            totalTransferIn: item.breakdown.totalTransferIn,
            totalTransferOut: item.breakdown.totalTransferOut,
          ),
          icon: item.icon,
          isCash: item.isCash,
        );
      }).toList(growable: false);
    }

    final txs = widget.liveTransactions ?? const <TransactionRecord>[];
    final usageCounts = _computeUsageCounts(txs);

    final sorted = List<WalletRecord>.from(live)
      ..sort((a, b) {
        final countA = usageCounts[a.id ?? -1] ?? 0;
        final countB = usageCounts[b.id ?? -1] ?? 0;
        if (countA != countB) return countB.compareTo(countA);
        if (a.type == 'cash' && b.type != 'cash') return -1;
        if (a.type != 'cash' && b.type == 'cash') return 1;
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });

    return sorted.map((w) {
      final breakdown = BudgetCalculator.calculateWalletBreakdown(
        wallet: w,
        transactions: txs,
      );

      final icon = switch (w.type) {
        'cash' => Icons.payments_outlined,
        'bank' => Icons.account_balance_outlined,
        _ => w.name.toLowerCase().contains('gopay')
            ? Icons.qr_code_2_rounded
            : Icons.account_balance_wallet_outlined,
      };
      return _WalletCardItem(
        id: w.id,
        name: w.name,
        breakdown: breakdown,
        icon: icon,
        isCash: w.type == 'cash',
        usageCount: usageCounts[w.id ?? -1] ?? 0,
        isActive: w.isActive,
      );
    }).toList(growable: false);
  }

  List<_MonitoredAppItem> get _monitoredApps {
    final live = widget.liveWallets;
    if (live == null || live.isEmpty) return _localMonitoredApps;

    final txs = widget.liveTransactions ?? const <TransactionRecord>[];
    final usageCounts = _computeUsageCounts(txs);

    final digital = live.where((w) => w.type != 'cash').toList()
      ..sort((a, b) {
        final countA = usageCounts[a.id ?? -1] ?? 0;
        final countB = usageCounts[b.id ?? -1] ?? 0;
        if (countA != countB) return countB.compareTo(countA);
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });

    return digital
        .map(
          (w) => _MonitoredAppItem(
            id: w.id,
            name: w.name,
            packageName: w.packageName ?? '',
            enabled: w.isActive,
            usageCount: usageCounts[w.id ?? -1] ?? 0,
          ),
        )
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _localRules = _buildInitialRules();
  }

  void _toggleMasterAutoCapture(bool value) {
    if (widget.onAutoCaptureChanged != null) {
      widget.onAutoCaptureChanged!(value);
    } else {
      setState(() => _localAutoCaptureEnabled = value);
    }
  }

  void _toggleApp(_MonitoredAppItem app, bool value) {
    if (app.id != null && widget.onToggleWalletActive != null) {
      widget.onToggleWalletActive!(app.id!, value);
      return;
    }

    setState(() {
      _localMonitoredApps = _localMonitoredApps
          .map(
            (item) => item.packageName == app.packageName
                ? item.copyWith(enabled: value)
                : item,
          )
          .toList(growable: false);
    });
  }

  Future<void> _editWalletBalance(_WalletCardItem item) async {
    final newInitialBalance = await showEditWalletBalanceSheet(
      context: context,
      walletName: item.name,
      walletIcon: item.icon,
      isCash: item.isCash,
      breakdown: item.breakdown,
    );
    if (newInitialBalance == null || !mounted) return;

    if (item.id != null && widget.onEditWalletBalance != null) {
      widget.onEditWalletBalance!(item.id!, newInitialBalance);
    } else {
      setState(() {
        _localInitialOverrides[item.name] = newInitialBalance;
      });
    }

    final updatedBalance = newInitialBalance + item.breakdown.netTransactions;
    final formatted = updatedBalance < 0
        ? '-Rp${formatThousands(updatedBalance.abs())}'
        : 'Rp${formatThousands(updatedBalance)}';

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
          content: Text(
            'Saldo ${item.name} diperbarui ke $formatted.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  Future<List<DeviceAppItem>> _fallbackDeviceApps() async {
    return kKnownIndonesianFinanceApps
        .map(
          (a) => DeviceAppItem(
            name: a.name,
            packageName: a.packageName,
            isPopularFinanceApp: true,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _openAppPicker() async {
    final alreadyMonitored = _monitoredApps
        .map((a) => a.packageName)
        .where((p) => p.isNotEmpty)
        .toSet();

    final picked = await showAppPickerSheet(
      context: context,
      alreadyMonitoredPackages: alreadyMonitored,
      loadApps: widget.loadDeviceApps ?? _fallbackDeviceApps,
      onRescan: widget.onRescanApps,
    );
    if (picked == null || !mounted) return;

    if (widget.onAddMonitoredApp != null) {
      widget.onAddMonitoredApp!(picked);
      return;
    }

    if (!_localMonitoredApps.any(
      (a) => a.packageName.toLowerCase() == picked.packageName.toLowerCase(),
    )) {
      setState(() {
        _localMonitoredApps = <_MonitoredAppItem>[
          ..._localMonitoredApps,
          _MonitoredAppItem(
            name: picked.name,
            packageName: picked.packageName,
            enabled: true,
          ),
        ];
      });
    }
  }

  Future<void> _confirmRemoveApp(_MonitoredAppItem app) async {
    if (app.id == null || widget.onRemoveMonitoredApp == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        title: Text(
          'Hapus ${app.name}?',
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Aplikasi ini tidak akan dipantau lagi oleh Auto-Capture. Jika sudah punya riwayat transaksi, dompet akan dinonaktifkan agar datamu tetap aman.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: AppColors.alertCoral,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final deleted = await widget.onRemoveMonitoredApp!(app.id!);
    if (!mounted) return;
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
            deleted
                ? '${app.name} dihapus dari daftar pantau.'
                : '${app.name} dinonaktifkan agar riwayat transaksi tetap aman.',
            style: const TextStyle(color: Colors.white, fontSize: 12.5),
          ),
        ),
      );
  }

  Widget _buildWalletGrid(List<_WalletCardItem> cards) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += 2) {
      final first = cards[i];
      final second = i + 1 < cards.length ? cards[i + 1] : null;
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(
        Row(
          children: [
            Expanded(
              child: _WalletGridCard(
                first,
                onTap: () => _editWalletBalance(first),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: second != null
                  ? _WalletGridCard(
                      second,
                      onTap: () => _editWalletBalance(second),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildSeeAllButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: Material(
        color: AppColors.cashBadgeBg,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.waveBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.primaryTint.withValues(alpha: 0.35),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAllWalletsSheet() async {
    final allWallets = _walletCards;
    final picked = await showModalBottomSheet<_WalletCardItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (context) {
        final mq = MediaQuery.of(context);
        final sheetHeight = (mq.size.height * 0.72).clamp(320.0, 620.0);
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 460, maxHeight: sheetHeight),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
                left: BorderSide(color: AppColors.border, width: 1),
                right: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            padding: EdgeInsets.only(
              bottom: mq.padding.bottom > 0 ? mq.padding.bottom : 14,
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.waveBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Semua Sumber Dana',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Material(
                        color: AppColors.inputFill,
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.border, width: 1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const WavyDivider(
                  height: 10,
                  amplitude: 1.8,
                  cycles: 5.0,
                  strokeWidth: 1.2,
                  color: AppColors.waveBorder,
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Diurutkan dari yang paling sering digunakan. Ketuk dompet untuk ubah atau koreksi saldo.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                    itemCount: allWallets.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final w = allWallets[index];
                      final balText = w.balance < 0
                          ? '-Rp${formatThousands(w.balance.abs())}'
                          : 'Rp${formatThousands(w.balance)}';
                      return Material(
                        color: AppColors.inputFill,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(w),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: w.isCash
                                        ? AppColors.cashBadgeBg
                                        : AppColors.infoCardBlue,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: w.isCash
                                          ? AppColors.waveBorder
                                          : AppColors.infoCardBorder,
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    w.icon,
                                    size: 18,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        w.usageCount > 0
                                            ? '${w.usageCount} transaksi'
                                            : 'Belum ada transaksi',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  balText,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: w.balance < 0
                                        ? AppColors.alertCoral
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      await _editWalletBalance(picked);
    }
  }

  Future<void> _openAllMonitoredAppsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final apps = _monitoredApps;
            final mq = MediaQuery.of(sheetContext);
            final sheetHeight = (mq.size.height * 0.75).clamp(340.0, 640.0);

            return ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 460, maxHeight: sheetHeight),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    top: BorderSide(color: AppColors.border, width: 1),
                    left: BorderSide(color: AppColors.border, width: 1),
                    right: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                padding: EdgeInsets.only(
                  bottom: mq.padding.bottom > 0 ? mq.padding.bottom : 14,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.waveBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Semua Aplikasi Terpantau',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Material(
                            color: AppColors.inputFill,
                            shape: const CircleBorder(
                              side: BorderSide(
                                color: AppColors.border,
                                width: 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.of(sheetContext).pop(),
                              child: const SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const WavyDivider(
                      height: 10,
                      amplitude: 1.8,
                      cycles: 5.0,
                      strokeWidth: 1.2,
                      color: AppColors.waveBorder,
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 10, 20, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Diurutkan dari yang paling sering digunakan.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                        itemCount: apps.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final app = apps[index];
                          final canRemove = app.id != null &&
                              widget.onRemoveMonitoredApp != null;
                          final tierText = app.isTier1
                              ? 'Tier 1 • Spesifik'
                              : 'Tier 2 • Generik';
                          final usageText = app.usageCount > 0
                              ? ' • ${app.usageCount}x'
                              : '';

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.inputFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.waveBorder,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        app.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _autoCaptureEnabled
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        '$tierText$usageText',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (canRemove) ...[
                                  IconButton(
                                    onPressed: () async {
                                      await _confirmRemoveApp(app);
                                      if (sheetContext.mounted) {
                                        setSheetState(() {});
                                      }
                                    },
                                    tooltip: 'Hapus ${app.name}',
                                    visualDensity: VisualDensity.compact,
                                    iconSize: 18,
                                    color: AppColors.textSecondary,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                ],
                                SakuToggleSwitch(
                                  value: app.enabled,
                                  enabled: _autoCaptureEnabled,
                                  width: 44,
                                  height: 26,
                                  activeColor: AppColors.primary,
                                  activeBorderColor: AppColors.primaryBorder,
                                  onChanged: (val) {
                                    _toggleApp(app, val);
                                    setSheetState(() {});
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: Material(
                          color: AppColors.infoCardBlue,
                          shape: const StadiumBorder(
                            side: BorderSide(
                              color: AppColors.infoCardBorder,
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              unawaited(_openAppPicker());
                            },
                            child: const Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                    color: AppColors.textPrimary,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Tambah Aplikasi Lain',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openMerchantRules() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MerchantRulesScreen(
          initialRules: _rules,
          availableCategories: widget.liveExpenseCategories,
          onRulesChanged: (updated) {
            if (!mounted) return;
            if (widget.onRulesChanged != null) {
              widget.onRulesChanged!(updated);
            } else {
              setState(
                () => _localRules = List<MerchantRuleItem>.from(updated),
              );
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              // Header tetap: Dompet & Auto-Capture + WavyDivider.
              const Padding(
                padding: EdgeInsets.only(top: 10, bottom: 10),
                child: Text(
                  'Dompet & Auto-Capture',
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
                    // Status Banner Auto-Capture QRIS.
                    _AutoCaptureStatusBanner(
                      active: _autoCaptureEnabled,
                      onChanged: _toggleMasterAutoCapture,
                    ),
                    const SizedBox(height: 20),

                    // Section Sumber Dana (Grid 2 kolom dinamis).
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Sumber Dana',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          'Ketuk kartu untuk koreksi',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    _buildWalletGrid(
                      _walletCards.take(_maxVisibleItems).toList(growable: false),
                    ),
                    if (_walletCards.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildSeeAllButton(
                        label: 'Lihat Semua (${_walletCards.length} dompet)',
                        onTap: _openAllWalletsSheet,
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Section Aplikasi Terpantau + tombol + Tambah Aplikasi.
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Aplikasi Terpantau',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Material(
                          color: AppColors.infoCardBlue,
                          shape: const StadiumBorder(
                            side: BorderSide(
                              color: AppColors.infoCardBorder,
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _openAppPicker,
                            splashColor:
                                AppColors.primary.withValues(alpha: 0.25),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Tambah Aplikasi',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_monitoredApps.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 20,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.apps_outage_rounded,
                              size: 28,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Belum ada aplikasi e-wallet/bank terdeteksi.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap + Tambah Aplikasi untuk memilih dari HP kamu.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (widget.onRescanApps != null) ...[
                              const SizedBox(height: 12),
                              Material(
                                color: AppColors.cashBadgeBg,
                                shape: const StadiumBorder(
                                  side: BorderSide(
                                    color: AppColors.waveBorder,
                                    width: 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => widget.onRescanApps!(),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.refresh_rounded,
                                          size: 15,
                                          color: AppColors.textPrimary,
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'Pindai Ulang',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else ...[
                      Builder(
                        builder: (context) {
                          final visibleApps = _monitoredApps
                              .take(_maxVisibleItems)
                              .toList(growable: false);
                          return Container(
                            decoration: BoxDecoration(
                              color: AppColors.inputFill,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.waveBorder,
                                width: 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children:
                                  List.generate(visibleApps.length, (index) {
                                final app = visibleApps[index];
                                final isLast = index == visibleApps.length - 1;
                                final canRemove = app.id != null &&
                                    widget.onRemoveMonitoredApp != null;
                                final tierText = app.isTier1
                                    ? 'Tier 1 • Parser Spesifik'
                                    : 'Tier 2 • Parser Generik';
                                final usageText = app.usageCount > 0
                                    ? ' • ${app.usageCount}x'
                                    : '';

                                return Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 9,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  app.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: _autoCaptureEnabled
                                                        ? AppColors.textPrimary
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                                ),
                                                const SizedBox(height: 1),
                                                Text(
                                                  '$tierText$usageText',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (canRemove) ...[
                                            IconButton(
                                              onPressed: () =>
                                                  _confirmRemoveApp(app),
                                              tooltip: 'Hapus ${app.name}',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              iconSize: 18,
                                              color: AppColors.textSecondary,
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                          ],
                                          SakuToggleSwitch(
                                            value: app.enabled,
                                            enabled: _autoCaptureEnabled,
                                            width: 44,
                                            height: 26,
                                            activeColor: AppColors.primary,
                                            activeBorderColor:
                                                AppColors.primaryBorder,
                                            onChanged: (val) =>
                                                _toggleApp(app, val),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isLast)
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: AppColors.border,
                                      ),
                                  ],
                                );
                              }),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildSeeAllButton(
                        label: 'Lihat Semua (${_monitoredApps.length} aplikasi)',
                        onTap: _openAllMonitoredAppsSheet,
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Tombol Memori Merchant.
                    Material(
                      color: AppColors.infoCardBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(
                          color: AppColors.infoCardBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _openMerchantRules,
                        splashColor:
                            AppColors.primary.withValues(alpha: 0.25),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Memori Merchant (${_rules.length} aturan tersimpan)',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 22,
                                color: AppColors.textPrimary,
                              ),
                            ],
                          ),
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

class _AutoCaptureStatusBanner extends StatelessWidget {
  const _AutoCaptureStatusBanner({
    required this.active,
    required this.onChanged,
  });

  final bool active;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: active ? AppColors.safeGreenTint : AppColors.alertPillBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? AppColors.safeGreen : AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: active ? AppColors.safeGreen : AppColors.textSecondary,
              shape: BoxShape.circle,
              border: Border.all(
                color: active
                    ? AppColors.safeGreenBorder
                    : AppColors.waveBorder,
                width: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              active
                  ? 'Auto-Capture QRIS Aktif'
                  : 'Auto-Capture QRIS Nonaktif',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SakuToggleSwitch(
            value: active,
            onChanged: onChanged,
            activeColor: AppColors.safeGreen,
            activeBorderColor: AppColors.safeGreenBorder,
            width: 48,
            height: 28,
          ),
        ],
      ),
    );
  }
}

class _WalletGridCard extends StatelessWidget {
  const _WalletGridCard(this.item, {this.onTap});

  final _WalletCardItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.inputFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primaryTint.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: item.isCash
                          ? AppColors.cashBadgeBg
                          : AppColors.infoCardBlue,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.isCash
                            ? AppColors.waveBorder
                            : AppColors.infoCardBorder,
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.name,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  item.balance < 0
                      ? '-Rp${formatThousands(item.balance.abs())}'
                      : 'Rp${formatThousands(item.balance)}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: item.balance < 0
                        ? AppColors.alertCoral
                        : AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
