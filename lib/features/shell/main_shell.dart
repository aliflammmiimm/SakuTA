import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/models.dart';
import '../../core/providers/sakuta_providers.dart';
import '../../core/services/export_service.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/services/known_finance_apps.dart';
import '../../core/services/notification_capture_bridge.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/floating_bottom_nav_bar.dart';
import '../../shared/widgets/transaction_card.dart';
import '../home/home_screen.dart';
import '../home/models/sample_transaction.dart';
import '../quick_cash/quick_cash_bottom_sheet.dart';
import '../settings/categories_screen.dart';
import '../settings/presets_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/widgets/edit_profile_sheet.dart';
import '../statistics/statistics_screen.dart';
import '../wallets/merchant_rules_screen.dart';
import '../wallets/wallets_screen.dart';

/// Wadah utama aplikasi setelah Onboarding selesai, berisi 4 tab utama
/// dan `FloatingBottomNavBar` mengambang dengan tombol `+`.
///
/// Ketika SQLite berhasil dimuat di perangkat (`useLiveState == true`), seluruh
/// transaksi, saldo dompet, statistik, preset, aturan merchant, dan profil
/// otomatis tersimpan & tersinkronisasi melalui `sakutaControllerProvider`.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({
    super.key,
    this.initialProfile,
    this.remainingMonthPercent = 65,
  });

  final ProfileBudgetData? initialProfile;
  final int remainingMonthPercent;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;
  late ProfileBudgetData _localProfile;
  late List<SampleTransaction> _localTransactions;
  late List<QuickPresetItem> _localPresets;
  late final AppLifecycleListener _lifecycleListener;
  StreamSubscription<String>? _widgetLaunchSub;
  bool _rolloverSnackShown = false;
  bool _isQuickCashOpen = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _localProfile = widget.initialProfile ??
        ProfileBudgetData(
          nickname: 'Ali',
          totalBudget: 1500000,
          startDate: DateTime(now.year, now.month, 1),
          endDate: DateTime(now.year, now.month + 1, 0),
        );
    _localTransactions = buildInitialSampleTransactions();
    _localPresets = buildDefaultQuickPresets();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        unawaited(_controller.checkCycleRollover());
        unawaited(_controller.refreshNotificationPermission());
      },
    );
    _widgetLaunchSub =
        ref.read(homeWidgetServiceProvider).launches.listen((action) {
      if (action == HomeWidgetService.quickCashAction && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _isQuickCashOpen) return;
          unawaited(_handleTapAdd(ref.read(sakutaControllerProvider)));
        });
      }
    });
  }

  @override
  void dispose() {
    _widgetLaunchSub?.cancel();
    _lifecycleListener.dispose();
    super.dispose();
  }

  SakutaController get _controller =>
      ref.read(sakutaControllerProvider.notifier);

  bool _isLiveMode(SakutaAppState appState) => appState.wallets.isNotEmpty;

  int get _localDailyAllowance {
    final totalDays = math.max(
      1,
      _localProfile.endDate.difference(_localProfile.startDate).inDays + 1,
    );
    return math.max(1, _localProfile.totalBudget ~/ totalDays);
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _currentTimeLabel() {
    final now = TimeOfDay.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  List<SampleTransaction> _mapLiveTransactions(SakutaAppState appState) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return appState.transactions.map((tx) {
      final txDay = DateTime(
        tx.transactionDate.year,
        tx.transactionDate.month,
        tx.transactionDate.day,
      );
      final category = appState.categoryById(tx.categoryId);

      return SampleTransaction(
        id: '${tx.id ?? tx.createdAt.microsecondsSinceEpoch}',
        merchantName: tx.merchantName,
        source: tx.inputSource == 'manual_cash'
            ? TransactionSource.cash
            : TransactionSource.qris,
        timeLabel: _formatTime(tx.transactionDate),
        amount: tx.amount,
        dayOffset: txDay.difference(today).inDays,
        isExpense: tx.type == 'expense',
        isNeedsReview: tx.isNeedsReview,
        categoryName: category?.name,
        categoryColor: category?.color,
        icon: category?.icon ?? Icons.receipt_long_outlined,
      );
    }).toList(growable: false);
  }

  List<QuickPresetItem> _mapLivePresets(SakutaAppState appState) {
    return appState.quickPresets.map((p) {
      final cat = appState.categoryById(p.categoryId);
      final wallet = appState.walletById(p.walletId);
      return QuickPresetItem(
        id: '${p.id ?? p.label}',
        title: p.label,
        chipLabel: buildPresetChipLabel(p.label, p.amount),
        amount: p.amount,
        categoryName: cat?.name ?? 'Lainnya',
        walletName: wallet?.name ?? 'Tunai',
        icon: cat?.icon ?? Icons.receipt_long_outlined,
        iconText: p.label.toLowerCase().contains('parkir') ? 'P' : null,
      );
    }).toList(growable: false);
  }

  List<MerchantRuleItem> _mapLiveRules(SakutaAppState appState) {
    return appState.merchantRules.map((r) {
      final cat = appState.categoryById(r.categoryId);
      return MerchantRuleItem(
        id: '${r.id ?? r.keyword}',
        keyword: r.keyword,
        categoryName: cat?.name ?? 'Lainnya',
        matchCount: r.matchCount,
      );
    }).toList(growable: false);
  }

  List<CategoryItem> _mapLiveCategories(SakutaAppState appState) {
    return appState.categories
        .map(
          (c) => CategoryItem(
            id: '${c.id ?? c.name}',
            name: c.name,
            type: c.type == 'income'
                ? CategoryType.income
                : CategoryType.expense,
            icon: c.icon,
            tintColor: c.color,
            isDefault: c.isDefault,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _syncCategoriesToDb(
    SakutaAppState appState,
    List<CategoryItem> updated,
  ) async {
    final existingIds = appState.categories
        .map((c) => c.id)
        .whereType<int>()
        .toSet();
    final incomingIds = updated
        .map((c) => int.tryParse(c.id))
        .whereType<int>()
        .toSet();

    for (final id in existingIds.difference(incomingIds)) {
      await _controller.deleteCategory(id);
    }

    for (final item in updated) {
      final parsedId = int.tryParse(item.id);
      final typeStr =
          item.type == CategoryType.income ? 'income' : 'expense';
      if (parsedId != null && existingIds.contains(parsedId)) {
        await _controller.updateCategory(
          CategoryRecord(
            id: parsedId,
            name: item.name,
            type: typeStr,
            iconName: iconToName(item.icon),
            colorHex: colorToHex(item.tintColor),
            isDefault: item.isDefault,
          ),
        );
      } else {
        await _controller.addCategory(
          name: item.name,
          type: typeStr,
          icon: item.icon,
          color: item.tintColor,
        );
      }
    }
  }

  int _categoryIdByName(SakutaAppState appState, String name) {
    for (final c in appState.categories) {
      if (c.type == 'expense' && c.name.toLowerCase() == name.toLowerCase()) {
        return c.id ?? 1;
      }
    }
    return appState.categories.firstOrNull?.id ?? 1;
  }

  int _walletIdByName(SakutaAppState appState, String name) {
    for (final w in appState.wallets) {
      if (w.name.toLowerCase() == name.toLowerCase()) return w.id ?? 1;
    }
    return appState.cashWallet?.id ?? 1;
  }

  Future<void> _syncPresetsToDb(
    SakutaAppState appState,
    List<QuickPresetItem> updated,
  ) async {
    final existingIds = appState.quickPresets
        .map((p) => p.id)
        .whereType<int>()
        .toSet();
    final incomingIds = updated
        .map((p) => int.tryParse(p.id))
        .whereType<int>()
        .toSet();

    for (final id in existingIds.difference(incomingIds)) {
      await _controller.deleteQuickPreset(id);
    }
    for (var i = 0; i < updated.length; i++) {
      final item = updated[i];
      final parsedId = int.tryParse(item.id);
      final catId = _categoryIdByName(appState, item.categoryName);
      final walletId = _walletIdByName(appState, item.walletName);
      if (parsedId != null && existingIds.contains(parsedId)) {
        await _controller.updateQuickPreset(
          QuickPresetRecord(
            id: parsedId,
            label: item.title,
            amount: item.amount,
            categoryId: catId,
            walletId: walletId,
            sortOrder: i,
          ),
        );
      } else {
        await _controller.addQuickPreset(
          label: item.title,
          amount: item.amount,
          categoryId: catId,
          walletId: walletId,
        );
      }
    }
  }

  Future<void> _syncRulesToDb(
    SakutaAppState appState,
    List<MerchantRuleItem> updated,
  ) async {
    final existingIds = appState.merchantRules
        .map((r) => r.id)
        .whereType<int>()
        .toSet();
    final incomingIds = updated
        .map((r) => int.tryParse(r.id))
        .whereType<int>()
        .toSet();

    for (final id in existingIds.difference(incomingIds)) {
      await _controller.deleteMerchantRule(id);
    }
    for (final item in updated) {
      final parsedId = int.tryParse(item.id);
      final catId = _categoryIdByName(appState, item.categoryName);
      if (parsedId != null && existingIds.contains(parsedId)) {
        await _controller.updateMerchantRule(
          MerchantRuleRecord(
            id: parsedId,
            keyword: item.keyword,
            categoryId: catId,
            matchCount: item.matchCount,
            updatedAt: DateTime.now(),
          ),
        );
      } else {
        await _controller.upsertMerchantRule(
          keyword: item.keyword,
          categoryId: catId,
        );
      }
    }
  }

  void _assignCategory(
    SakutaAppState appState,
    String txId,
    QuickCategoryOption category,
  ) {
    if (_isLiveMode(appState)) {
      final parsedId = int.tryParse(txId);
      final tx = appState.transactions
          .where((t) => t.id == parsedId)
          .firstOrNull;
      if (parsedId != null && tx != null) {
        final catId = _categoryIdByName(appState, category.name);
        unawaited(
          _controller.assignCategoryToTransaction(
            txId: parsedId,
            categoryId: catId,
            merchantKeyword: tx.merchantName,
          ),
        );
      }
      return;
    }

    setState(() {
      _localTransactions = _localTransactions
          .map(
            (tx) => tx.id == txId
                ? tx.copyWith(
                    isNeedsReview: false,
                    categoryName: category.name,
                    icon: category.icon,
                  )
                : tx,
          )
          .toList(growable: false);
    });
  }

  Future<void> _handleTapAdd(SakutaAppState appState) async {
    if (_isQuickCashOpen) return;
    _isQuickCashOpen = true;
    final live = _isLiveMode(appState);
    final presets = live ? _mapLivePresets(appState) : _localPresets;
    final expCats = live
        ? appState.categories
            .where((c) => c.type == 'expense')
            .map(
              (c) => QuickCategoryOption(
                name: c.name,
                icon: c.icon,
                tintColor: c.color,
              ),
            )
            .toList(growable: false)
        : null;
    final incCats = live
        ? appState.categories
            .where((c) => c.type == 'income')
            .map(
              (c) => QuickCategoryOption(
                name: c.name,
                icon: c.icon,
                tintColor: c.color,
              ),
            )
            .toList(growable: false)
        : null;
    final walletNames = live
        ? appState.wallets.map((w) => w.name).toList(growable: false)
        : null;

    QuickCashEntry? entry;
    try {
      entry = await showQuickCashBottomSheet(
        context: context,
        presets: presets,
        expenseCategories: expCats,
        incomeCategories: incCats,
        walletNames: walletNames,
      );
    } finally {
      _isQuickCashOpen = false;
    }
    if (entry == null || !mounted) return;

    if (live) {
      await _controller.addManualCashTransaction(
        amount: entry.amount,
        merchantName: entry.title,
        categoryName: entry.categoryName,
        type: entry.isExpense ? 'expense' : 'income',
        walletName: entry.walletName,
      );
      if (!mounted) return;
      setState(() => _currentIndex = 0);
    } else {
      final newTx = SampleTransaction(
        id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
        merchantName: entry.title,
        source: TransactionSource.cash,
        timeLabel: _currentTimeLabel(),
        amount: entry.amount,
        dayOffset: 0,
        isExpense: entry.isExpense,
        categoryName: entry.categoryName,
        icon: entry.icon,
        iconText: entry.iconText,
      );

      setState(() {
        _localTransactions = <SampleTransaction>[newTx, ..._localTransactions];
        _currentIndex = 0;
      });
    }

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
            '${entry.title} tercatat (${entry.isPreset ? '1-Tap' : 'Cash'}).',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  Future<void> _exportCsv(SakutaAppState appState) async {
    try {
      if (_isLiveMode(appState)) {
        await _controller.exportTransactionsCsv();
        return;
      }

      const exportService = ExportService();
      final records = _localTransactions
          .map(
            (tx) => TransactionRecord(
              walletId: tx.source == TransactionSource.cash ? 1 : 2,
              categoryId: null,
              amount: tx.amount,
              type: tx.isExpense ? 'expense' : 'income',
              inputSource: tx.source == TransactionSource.cash
                  ? 'manual_cash'
                  : 'auto_qris',
              merchantName: tx.merchantName,
              isNeedsReview: tx.isNeedsReview,
              transactionDate: DateTime.now().add(Duration(days: tx.dayOffset)),
              createdAt: DateTime.now(),
            ),
          )
          .toList(growable: false);

      await exportService.exportAndShareCsv(
        transactions: records,
        wallets: const <WalletRecord>[
          WalletRecord(
            id: 1,
            name: 'Tunai',
            type: 'cash',
            initialBalance: 0,
            isActive: true,
          ),
          WalletRecord(
            id: 2,
            name: 'QRIS / E-Wallet',
            type: 'ewallet',
            initialBalance: 0,
            isActive: true,
          ),
        ],
        categories: const <CategoryRecord>[],
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
            backgroundColor: AppColors.alertCoral,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: const Text(
              'Gagal mengekspor CSV di perangkat ini.',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        );
    }
  }

  void _simulateQrisCapture(SakutaAppState appState) {
    if (_isLiveMode(appState)) {
      unawaited(_controller.simulateQrisNotification());
      return;
    }

    final simulated = SampleTransaction(
      id: 'tx-sim-${DateTime.now().microsecondsSinceEpoch}',
      merchantName: 'Warung Mba Yanti',
      source: TransactionSource.qris,
      timeLabel: _currentTimeLabel(),
      amount: 15000,
      dayOffset: 0,
      isNeedsReview: true,
      icon: Icons.restaurant_rounded,
    );

    setState(() {
      _localTransactions = <SampleTransaction>[simulated, ..._localTransactions];
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(sakutaControllerProvider);
    final live = _isLiveMode(appState);

    final rolledOver = appState.lastAutoRolloverCycle;
    if (rolledOver != null && !_rolloverSnackShown) {
      _rolloverSnackShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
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
                'Siklus baru dimulai otomatis (${formatShortIndoDate(rolledOver.startDate)} — ${formatShortIndoDate(rolledOver.endDate)}) • Rp${formatThousands(rolledOver.totalBudget)}.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        _rolloverSnackShown = false;
        _controller.acknowledgeAutoRollover();
      });
    }

    final activeProfile = live
        ? ProfileBudgetData(
            nickname: appState.nickname.isNotEmpty ? appState.nickname : 'Ali',
            totalBudget: appState.activeCycle.totalBudget,
            startDate: appState.activeCycle.startDate,
            endDate: appState.activeCycle.endDate,
          )
        : _localProfile;

    final dailySummary = live ? appState.dailySummary : null;
    final homeTxs = live ? _mapLiveTransactions(appState) : _localTransactions;
    final presets = live ? _mapLivePresets(appState) : _localPresets;

    final liveExpenseCategories = live
        ? appState.categories
            .where((c) => c.type == 'expense')
            .map(
              (c) => QuickCategoryOption(
                name: c.name,
                icon: c.icon,
                tintColor: c.color,
              ),
            )
            .toList(growable: false)
        : null;
    final liveIncomeCategories = live
        ? appState.categories
            .where((c) => c.type == 'income')
            .map(
              (c) => QuickCategoryOption(
                name: c.name,
                icon: c.icon,
                tintColor: c.color,
              ),
            )
            .toList(growable: false)
        : null;
    final liveWalletNames = live
        ? appState.wallets.map((w) => w.name).toList(growable: false)
        : null;

    final pages = <Widget>[
      HomeScreen(
        nickname: activeProfile.nickname,
        dailyAllowance: dailySummary?.dailyAllowance ?? _localDailyAllowance,
        remainingMonthPercent: dailySummary?.remainingCyclePercent ??
            widget.remainingMonthPercent,
        remainingDays: dailySummary?.remainingDays,
        spentTodayOverride: dailySummary?.spentToday,
        transactions: homeTxs,
        expenseCategories: liveExpenseCategories,
        incomeCategories: liveIncomeCategories,
        walletNames: liveWalletNames,
        walletNameForTx: live
            ? (txId) {
                final parsedId = int.tryParse(txId);
                final tx = appState.transactions
                    .where((t) => t.id == parsedId)
                    .firstOrNull;
                return tx != null ? appState.walletById(tx.walletId)?.name : null;
              }
            : null,
        onAssignCategory: (txId, cat) => _assignCategory(appState, txId, cat),
        onEditTransaction: (txId, updated) {
          if (live) {
            final parsedId = int.tryParse(txId);
            if (parsedId == null) return;
            final isExp = updated.isExpense ?? true;
            final typeStr = isExp ? 'expense' : 'income';
            final catName = updated.categoryName ?? '';
            int? catId;
            for (final c in appState.categories) {
              if (c.type == typeStr &&
                  c.name.toLowerCase() == catName.toLowerCase()) {
                catId = c.id;
                break;
              }
            }
            final walletId = updated.walletName != null
                ? _walletIdByName(appState, updated.walletName!)
                : (appState.transactions
                        .where((t) => t.id == parsedId)
                        .firstOrNull
                        ?.walletId ??
                    appState.cashWallet?.id ??
                    1);
            unawaited(
              _controller.updateTransaction(
                txId: parsedId,
                amount: updated.amount ?? 0,
                merchantName: updated.merchantName ?? '',
                type: typeStr,
                walletId: walletId,
                categoryId: catId,
              ),
            );
          } else {
            setState(() {
              _localTransactions = _localTransactions
                  .map(
                    (item) => item.id == txId
                        ? SampleTransaction(
                            id: item.id,
                            merchantName:
                                updated.merchantName ?? item.merchantName,
                            source: item.source,
                            timeLabel: item.timeLabel,
                            amount: updated.amount ?? item.amount,
                            dayOffset: item.dayOffset,
                            isExpense: updated.isExpense ?? item.isExpense,
                            isNeedsReview: false,
                            categoryName:
                                updated.categoryName ?? item.categoryName,
                            categoryColor:
                                updated.categoryColor ?? item.categoryColor,
                            icon: updated.categoryIcon ?? item.icon,
                            iconText: item.iconText,
                          )
                        : item,
                  )
                  .toList(growable: false);
            });
          }
        },
        onDeleteTransaction: (txId) {
          if (live) {
            final parsedId = int.tryParse(txId);
            if (parsedId == null) return;
            unawaited(_controller.deleteTransaction(parsedId));
          } else {
            setState(() {
              _localTransactions = _localTransactions
                  .where((item) => item.id != txId)
                  .toList(growable: false);
            });
          }
        },
      ),
      StatisticsScreen(
        liveTransactions: live ? appState.transactions : null,
        liveCategories: live ? appState.categories : null,
      ),
      WalletsScreen(
        liveWallets: live ? appState.wallets : null,
        liveTransactions: live ? appState.transactions : null,
        liveAutoCaptureEnabled: live ? appState.autoCaptureEnabled : null,
        liveRules: live ? _mapLiveRules(appState) : null,
        liveExpenseCategories: liveExpenseCategories,
        onAutoCaptureChanged: live
            ? (val) => unawaited(_controller.setAutoCaptureEnabled(val))
            : null,
        onToggleWalletActive: live
            ? (id, val) => unawaited(_controller.setWalletActive(id, val))
            : null,
        onEditWalletBalance: live
            ? (id, balance) =>
                unawaited(_controller.updateWalletInitialBalance(id, balance))
            : null,
        onRulesChanged:
            live ? (updated) => unawaited(_syncRulesToDb(appState, updated)) : null,
        loadDeviceApps: live
            ? () => ref.read(installedAppsServiceProvider).getLaunchableApps()
            : null,
        onAddMonitoredApp: live
            ? (app) {
                final known = findKnownFinanceApp(app.packageName);
                unawaited(
                  _controller.addMonitoredApp(
                    name: app.name,
                    packageName: app.packageName,
                    type: known?.walletType ?? 'bank',
                  ),
                );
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
                        '${app.name} ditambahkan ke Aplikasi Terpantau.',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
              }
            : null,
        onRemoveMonitoredApp: live
            ? (walletId) => _controller.removeMonitoredApp(walletId)
            : null,
        onRescanApps: live
            ? () => _controller.rescanInstalledFinanceApps()
            : null,
      ),
      SettingsScreen(
        profile: activeProfile,
        onProfileUpdated: (updated) {
          if (live) {
            unawaited(
              _controller.updateProfileAndBudget(
                nickname: updated.nickname,
                totalBudget: updated.totalBudget,
                startDate: updated.startDate,
                endDate: updated.endDate,
              ),
            );
          } else {
            setState(() => _localProfile = updated);
          }
        },
        presets: presets,
        onPresetsChanged: (updated) {
          if (live) {
            unawaited(_syncPresetsToDb(appState, updated));
          } else {
            setState(
              () => _localPresets = List<QuickPresetItem>.from(updated),
            );
          }
        },
        categories: live ? _mapLiveCategories(appState) : null,
        onCategoriesChanged: live
            ? (updated) => unawaited(_syncCategoriesToDb(appState, updated))
            : null,
        availableWalletNames: liveWalletNames,
        onSimulateQrisCapture: () => _simulateQrisCapture(appState),
        onExportCsv: () => _exportCsv(appState),
        onBackupJson:
            live ? () => _controller.exportBackupJson() : null,
        onRestoreJson:
            live ? () => _controller.restoreBackupFromPicker() : null,
        initialNotifAccessGranted: live
            ? appState.notificationPermissionGranted
            : true,
        initialBatteryOptDisabled: live
            ? appState.batteryOptimizationIgnored
            : false,
        onRequestNotificationAccess: () => live
            ? _controller.requestNotificationPermission()
            : const NotificationCaptureBridge().requestPermission(),
        onOpenBatteryOptSettings: live
            ? () => _controller.openBatteryOptimizationSettings()
            : null,
        onOpenAutostartSettings:
            live ? () => _controller.openAutostartSettings() : null,
        onRefreshAutoCaptureStatus: live
            ? () async {
                await _controller.refreshNotificationPermission();
                final latest = ref.read(sakutaControllerProvider);
                return (
                  notifGranted: latest.notificationPermissionGranted,
                  batteryDisabled: latest.batteryOptimizationIgnored,
                );
              }
            : null,
        onInstallWidget: () => live
            ? _controller.pinHomeWidget()
            : const HomeWidgetService().requestPinWidget(),
        liveRemainingToday: dailySummary?.remainingToday ?? _localDailyAllowance,
        liveDailyAllowance:
            dailySummary?.dailyAllowance ?? _localDailyAllowance,
        liveWidgetShowCash: appState.widgetShowCashButton,
        liveWidgetShowMascot: appState.widgetShowMascot,
        onWidgetOptionsChanged: live
            ? ({showCashButton, showMascot}) => unawaited(
                  _controller.setWidgetOptions(
                    showCashButton: showCashButton,
                    showMascot: showMascot,
                  ),
                )
            : null,
        initialDailyReminderEnabled: appState.dailyReminderEnabled,
        onDailyReminderChanged: live
            ? (val) {
                unawaited(_controller.setDailyReminderEnabled(val));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.fromLTRB(24, 0, 24, 96),
                      backgroundColor:
                          val ? AppColors.safeGreen : AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      content: Text(
                        val
                            ? 'Pengingat catat harian aktif setiap pukul 20:00.'
                            : 'Pengingat catat harian dinonaktifkan.',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
              }
            : null,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingBottomNavBar(
              currentIndex: _currentIndex,
              onTapTab: (index) => setState(() => _currentIndex = index),
              onTapAdd: () => _handleTapAdd(appState),
            ),
          ),
        ],
      ),
    );
  }
}
