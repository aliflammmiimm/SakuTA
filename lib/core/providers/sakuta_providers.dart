import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/models.dart';
import '../database/sakuta_database.dart';
import '../services/export_service.dart';
import '../services/home_widget_service.dart';
import '../services/installed_apps_service.dart';
import '../services/notification_capture_bridge.dart';
import '../services/notification_parser_service.dart';
import '../services/preferences_service.dart';
import '../utils/budget_calculator.dart';

/// State utama aplikasi SakuTA yang tersinkronisasi dengan SQLite & SharedPreferences.
class SakutaAppState {
  const SakutaAppState({
    required this.isLoading,
    required this.isOnboardingDone,
    required this.nickname,
    required this.autoCaptureEnabled,
    required this.dailyReminderEnabled,
    required this.widgetShowCashButton,
    required this.widgetShowMascot,
    required this.notificationPermissionGranted,
    required this.activeCycle,
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.merchantRules,
    required this.quickPresets,
    this.lastAutoRolloverCycle,
  });

  final bool isLoading;
  final bool isOnboardingDone;
  final String nickname;
  final bool autoCaptureEnabled;
  final bool dailyReminderEnabled;
  final bool widgetShowCashButton;
  final bool widgetShowMascot;
  final bool notificationPermissionGranted;
  final BudgetCycleRecord activeCycle;
  final List<WalletRecord> wallets;
  final List<CategoryRecord> categories;
  final List<TransactionRecord> transactions;
  final List<MerchantRuleRecord> merchantRules;
  final List<QuickPresetRecord> quickPresets;

  /// Diisi sementara saat siklus baru otomatis dimulai agar UI dapat menampilkan notifikasi 1x.
  final BudgetCycleRecord? lastAutoRolloverCycle;

  factory SakutaAppState.initial() {
    final now = DateTime.now();
    return SakutaAppState(
      isLoading: true,
      isOnboardingDone: false,
      nickname: '',
      autoCaptureEnabled: true,
      dailyReminderEnabled: true,
      widgetShowCashButton: true,
      widgetShowMascot: true,
      notificationPermissionGranted: false,
      activeCycle: BudgetCycleRecord(
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
        totalBudget: 1500000,
        isActive: true,
      ),
      wallets: const <WalletRecord>[],
      categories: const <CategoryRecord>[],
      transactions: const <TransactionRecord>[],
      merchantRules: const <MerchantRuleRecord>[],
      quickPresets: const <QuickPresetRecord>[],
    );
  }

  SakutaAppState copyWith({
    bool? isLoading,
    bool? isOnboardingDone,
    String? nickname,
    bool? autoCaptureEnabled,
    bool? dailyReminderEnabled,
    bool? widgetShowCashButton,
    bool? widgetShowMascot,
    bool? notificationPermissionGranted,
    BudgetCycleRecord? activeCycle,
    List<WalletRecord>? wallets,
    List<CategoryRecord>? categories,
    List<TransactionRecord>? transactions,
    List<MerchantRuleRecord>? merchantRules,
    List<QuickPresetRecord>? quickPresets,
    BudgetCycleRecord? lastAutoRolloverCycle,
    bool clearAutoRollover = false,
  }) {
    return SakutaAppState(
      isLoading: isLoading ?? this.isLoading,
      isOnboardingDone: isOnboardingDone ?? this.isOnboardingDone,
      nickname: nickname ?? this.nickname,
      autoCaptureEnabled: autoCaptureEnabled ?? this.autoCaptureEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      widgetShowCashButton: widgetShowCashButton ?? this.widgetShowCashButton,
      widgetShowMascot: widgetShowMascot ?? this.widgetShowMascot,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      activeCycle: activeCycle ?? this.activeCycle,
      wallets: wallets ?? this.wallets,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      merchantRules: merchantRules ?? this.merchantRules,
      quickPresets: quickPresets ?? this.quickPresets,
      lastAutoRolloverCycle: clearAutoRollover
          ? null
          : (lastAutoRolloverCycle ?? this.lastAutoRolloverCycle),
    );
  }

  DailyBudgetSummary get dailySummary => BudgetCalculator.calculate(
        cycle: activeCycle,
        transactions: transactions,
        today: DateTime.now(),
      );

  CategoryRecord? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  WalletRecord? walletById(int? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  WalletRecord? get cashWallet {
    for (final w in wallets) {
      if (w.type == 'cash') return w;
    }
    return wallets.isNotEmpty ? wallets.first : null;
  }

  int balanceForWallet(WalletRecord wallet) =>
      BudgetCalculator.calculateWalletBalance(
        wallet: wallet,
        transactions: transactions,
      );
}

final sakutaDatabaseProvider = Provider<SakutaDatabase>(
  (ref) => SakutaDatabase.instance,
);

final notificationParserProvider = Provider<NotificationParserService>(
  (ref) => const NotificationParserService(),
);

final notificationBridgeProvider = Provider<NotificationCaptureBridge>(
  (ref) => const NotificationCaptureBridge(),
);

final homeWidgetServiceProvider = Provider<HomeWidgetService>(
  (ref) => const HomeWidgetService(),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => const ExportService(),
);

final installedAppsServiceProvider = Provider<InstalledAppsService>(
  (ref) => const InstalledAppsService(),
);

final sakutaControllerProvider =
    NotifierProvider<SakutaController, SakutaAppState>(SakutaController.new);

class SakutaController extends Notifier<SakutaAppState> {
  PreferencesService? _prefs;
  StreamSubscription<dynamic>? _notifSub;

  SakutaDatabase get _db => ref.read(sakutaDatabaseProvider);
  NotificationParserService get _parser => ref.read(notificationParserProvider);
  NotificationCaptureBridge get _bridge => ref.read(notificationBridgeProvider);
  HomeWidgetService get _widgetService => ref.read(homeWidgetServiceProvider);
  ExportService get _exportService => ref.read(exportServiceProvider);
  InstalledAppsService get _installedApps =>
      ref.read(installedAppsServiceProvider);

  @override
  SakutaAppState build() {
    ref.onDispose(() {
      _notifSub?.cancel();
      _notifSub = null;
    });
    unawaited(initialize());
    return SakutaAppState.initial();
  }

  Future<void> initialize() async {
    try {
      _prefs = await PreferencesService.create();

      // Auto-deteksi aplikasi e-wallet/m-banking populer yang terinstal di HP.
      final detectedApps = await _installedApps.detectInstalledFinanceApps();
      for (final app in detectedApps) {
        await _db.insertWalletIfMissing(
          name: app.name,
          type: app.walletType,
          packageName: app.packageName,
        );
      }

      final wallets = await _db.getWallets();
      final categories = await _db.getCategories();
      final transactions = await _db.getTransactions();
      final merchantRules = await _db.getMerchantRules();
      final quickPresets = await _db.getQuickPresets();
      final savedCycle = await _db.getActiveBudgetCycle();
      final permGranted = await _bridge.isPermissionGranted();

      final now = DateTime.now();
      BudgetCycleRecord? rolledOverCycle;
      BudgetCycleRecord cycle;

      if (savedCycle != null) {
        final nextCycle = BudgetCalculator.computeRolloverCycle(
          cycle: savedCycle,
          today: now,
        );
        if (nextCycle != null) {
          cycle = await _db.saveActiveBudgetCycle(
            startDate: nextCycle.startDate,
            endDate: nextCycle.endDate,
            totalBudget: nextCycle.totalBudget,
          );
          rolledOverCycle = cycle;
        } else {
          cycle = savedCycle;
        }
      } else {
        cycle = BudgetCycleRecord(
          startDate: DateTime(now.year, now.month, 1),
          endDate: DateTime(now.year, now.month + 1, 0),
          totalBudget: 1500000,
          isActive: true,
        );
      }

      state = SakutaAppState(
        isLoading: false,
        isOnboardingDone: _prefs?.isOnboardingDone ?? false,
        nickname: _prefs?.nickname ?? '',
        autoCaptureEnabled: _prefs?.autoCaptureEnabled ?? true,
        dailyReminderEnabled: _prefs?.dailyReminderEnabled ?? true,
        widgetShowCashButton: _prefs?.widgetShowCashButton ?? true,
        widgetShowMascot: _prefs?.widgetShowMascot ?? true,
        notificationPermissionGranted: permGranted,
        activeCycle: cycle,
        wallets: wallets,
        categories: categories,
        transactions: transactions,
        merchantRules: merchantRules,
        quickPresets: quickPresets,
        lastAutoRolloverCycle: rolledOverCycle,
      );

      _syncNotificationListener();
      await _syncHomeWidget();
    } catch (_) {
      // Fallback aman agar UI tetap berjalan jika platform tidak mendukung SQLite.
      state = state.copyWith(isLoading: false);
    }
  }

  void _syncNotificationListener() {
    if (!state.autoCaptureEnabled || !state.notificationPermissionGranted) {
      _notifSub?.cancel();
      _notifSub = null;
      return;
    }

    if (!_bridge.isSupported || _notifSub != null) return;
    _notifSub = _bridge.stream.listen((event) {
      unawaited(
        ingestNotification(
          packageName: event.packageName,
          title: event.title,
          body: event.content,
        ),
      );
    });
  }

  /// Memeriksa apakah siklus aktif sudah melewati `endDate` (mis. saat
  /// aplikasi dibuka kembali setelah pergantian hari) dan otomatis memulai
  /// siklus baru dengan durasi & nominal budget yang sama.
  Future<void> checkCycleRollover() async {
    if (!state.isOnboardingDone || state.isLoading) return;
    final nextCycle = BudgetCalculator.computeRolloverCycle(
      cycle: state.activeCycle,
      today: DateTime.now(),
    );
    if (nextCycle == null) return;

    final saved = await _db.saveActiveBudgetCycle(
      startDate: nextCycle.startDate,
      endDate: nextCycle.endDate,
      totalBudget: nextCycle.totalBudget,
    );
    state = state.copyWith(
      activeCycle: saved,
      lastAutoRolloverCycle: saved,
    );
    await _syncHomeWidget();
  }

  void acknowledgeAutoRollover() {
    if (state.lastAutoRolloverCycle == null) return;
    state = state.copyWith(clearAutoRollover: true);
  }

  Future<void> _syncHomeWidget() async {
    final summary = state.dailySummary;
    await _widgetService.syncDailyBudget(
      remainingToday: summary.remainingToday,
      dailyAllowance: summary.dailyAllowance,
      spentToday: summary.spentToday,
      showCashButton: state.widgetShowCashButton,
      showMascot: state.widgetShowMascot,
    );
  }

  Future<void> completeOnboarding({
    required String nickname,
    required int totalBudget,
    required DateTime startDate,
    required DateTime endDate,
    required bool autoCaptureEnabled,
  }) async {
    final cycle = await _db.saveActiveBudgetCycle(
      startDate: startDate,
      endDate: endDate,
      totalBudget: totalBudget,
    );

    await _prefs?.setNickname(nickname);
    await _prefs?.setAutoCaptureEnabled(autoCaptureEnabled);
    await _prefs?.setOnboardingDone(true);

    state = state.copyWith(
      isOnboardingDone: true,
      nickname: nickname,
      autoCaptureEnabled: autoCaptureEnabled,
      activeCycle: cycle,
    );

    _syncNotificationListener();
    await _syncHomeWidget();
  }

  Future<void> updateProfileAndBudget({
    required String nickname,
    required int totalBudget,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final cycle = await _db.saveActiveBudgetCycle(
      startDate: startDate,
      endDate: endDate,
      totalBudget: totalBudget,
    );
    await _prefs?.setNickname(nickname);

    state = state.copyWith(
      nickname: nickname,
      activeCycle: cycle,
    );
    await _syncHomeWidget();
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _bridge.requestPermission();
    state = state.copyWith(notificationPermissionGranted: granted);
    _syncNotificationListener();
    return granted;
  }

  Future<void> refreshNotificationPermission() async {
    final granted = await _bridge.isPermissionGranted();
    state = state.copyWith(notificationPermissionGranted: granted);
    _syncNotificationListener();
  }

  Future<void> setAutoCaptureEnabled(bool value) async {
    await _prefs?.setAutoCaptureEnabled(value);
    state = state.copyWith(autoCaptureEnabled: value);
    _syncNotificationListener();
  }

  Future<void> setDailyReminderEnabled(bool value) async {
    await _prefs?.setDailyReminderEnabled(value);
    state = state.copyWith(dailyReminderEnabled: value);
  }

  Future<void> setWidgetOptions({
    bool? showCashButton,
    bool? showMascot,
  }) async {
    if (showCashButton != null) {
      await _prefs?.setWidgetShowCashButton(showCashButton);
    }
    if (showMascot != null) {
      await _prefs?.setWidgetShowMascot(showMascot);
    }
    state = state.copyWith(
      widgetShowCashButton: showCashButton,
      widgetShowMascot: showMascot,
    );
    await _syncHomeWidget();
  }

  Future<bool> pinHomeWidget() => _widgetService.requestPinWidget();

  Future<void> setWalletActive(int walletId, bool isActive) async {
    await _db.setWalletActive(walletId, isActive);
    state = state.copyWith(
      wallets: state.wallets
          .map((w) => w.id == walletId ? w.copyWith(isActive: isActive) : w)
          .toList(growable: false),
    );
  }

  Future<void> updateWalletInitialBalance(
    int walletId,
    int initialBalance,
  ) async {
    await _db.updateWalletInitialBalance(walletId, initialBalance);
    state = state.copyWith(
      wallets: state.wallets
          .map(
            (w) => w.id == walletId
                ? w.copyWith(initialBalance: initialBalance)
                : w,
          )
          .toList(growable: false),
    );
  }

  Future<void> addMonitoredApp({
    required String name,
    required String packageName,
    String type = 'bank',
  }) async {
    await _db.insertWalletIfMissing(
      name: name,
      type: type,
      packageName: packageName,
      isActive: true,
    );
    state = state.copyWith(wallets: await _db.getWallets());
  }

  Future<bool> removeMonitoredApp(int walletId) async {
    final deleted = await _db.deleteWallet(walletId);
    state = state.copyWith(wallets: await _db.getWallets());
    return deleted;
  }

  Future<void> rescanInstalledFinanceApps() async {
    final detectedApps = await _installedApps.detectInstalledFinanceApps();
    for (final app in detectedApps) {
      await _db.insertWalletIfMissing(
        name: app.name,
        type: app.walletType,
        packageName: app.packageName,
      );
    }
    state = state.copyWith(wallets: await _db.getWallets());
  }

  Future<void> addManualCashTransaction({
    required int amount,
    required String merchantName,
    required String categoryName,
  }) async {
    final cashId = state.cashWallet?.id ?? 1;
    final category = state.categories.firstWhere(
      (c) =>
          c.type == 'expense' &&
          c.name.toLowerCase() == categoryName.toLowerCase(),
      orElse: () => state.categories.firstWhere(
        (c) => c.type == 'expense',
        orElse: () => const CategoryRecord(
          id: 1,
          name: 'Lainnya',
          type: 'expense',
          iconName: 'category',
          colorHex: '#EAE6D7',
          isDefault: true,
        ),
      ),
    );

    final now = DateTime.now();
    final tx = TransactionRecord(
      walletId: cashId,
      categoryId: category.id,
      amount: amount,
      type: 'expense',
      inputSource: 'manual_cash',
      merchantName: merchantName,
      isNeedsReview: false,
      transactionDate: now,
      createdAt: now,
    );

    final insertedId = await _db.insertTransaction(tx);
    state = state.copyWith(
      transactions: <TransactionRecord>[
        tx.copyWith(id: insertedId),
        ...state.transactions,
      ],
    );
    await _syncHomeWidget();
  }

  Future<void> assignCategoryToTransaction({
    required int txId,
    required int categoryId,
    required String merchantKeyword,
  }) async {
    await _db.assignTransactionCategory(
      txId: txId,
      categoryId: categoryId,
      merchantKeyword: merchantKeyword,
    );

    final refreshedRules = await _db.getMerchantRules();
    state = state.copyWith(
      transactions: state.transactions
          .map(
            (tx) => tx.id == txId
                ? tx.copyWith(categoryId: categoryId, isNeedsReview: false)
                : tx,
          )
          .toList(growable: false),
      merchantRules: refreshedRules,
    );
  }

  /// Memproses notifikasi masuk (nyata maupun tombol Tes Tangkap Notifikasi).
  Future<TransactionRecord?> ingestNotification({
    required String packageName,
    required String title,
    required String body,
  }) async {
    if (!state.autoCaptureEnabled) return null;

    final parsed = _parser.parse(
      packageName: packageName,
      title: title,
      body: body,
      wallets: state.wallets,
      rules: state.merchantRules,
    );
    if (parsed == null) return null;

    final tx = parsed.toTransactionRecord();
    final insertedId = await _db.insertTransaction(tx);
    if (parsed.matchedRuleId != null) {
      await _db.incrementRuleMatch(parsed.matchedRuleId!);
    }

    final savedTx = tx.copyWith(id: insertedId);
    final updatedRules = parsed.matchedRuleId != null
        ? await _db.getMerchantRules()
        : state.merchantRules;

    state = state.copyWith(
      transactions: <TransactionRecord>[savedTx, ...state.transactions],
      merchantRules: updatedRules,
    );
    await _syncHomeWidget();
    return savedTx;
  }

  Future<TransactionRecord?> simulateQrisNotification() {
    final activeDigital = state.wallets
        .where(
          (w) =>
              w.type != 'cash' &&
              w.isActive &&
              w.packageName != null &&
              w.packageName!.isNotEmpty,
        )
        .firstOrNull;
    final pkg = activeDigital?.packageName ?? 'id.dana';
    return ingestNotification(
      packageName: pkg,
      title: 'Pembayaran Berhasil',
      body: 'Pembayaran Rp15.000 di Warung Mba Yanti berhasil',
    );
  }

  // -------------------- MERCHANT RULES CRUD --------------------

  Future<void> upsertMerchantRule({
    required String keyword,
    required int categoryId,
  }) async {
    await _db.upsertMerchantRule(keyword: keyword, categoryId: categoryId);
    state = state.copyWith(merchantRules: await _db.getMerchantRules());
  }

  Future<void> updateMerchantRule(MerchantRuleRecord rule) async {
    await _db.updateMerchantRule(rule);
    state = state.copyWith(merchantRules: await _db.getMerchantRules());
  }

  Future<void> deleteMerchantRule(int id) async {
    await _db.deleteMerchantRule(id);
    state = state.copyWith(
      merchantRules: state.merchantRules
          .where((r) => r.id != id)
          .toList(growable: false),
    );
  }

  // -------------------- PRESETS CRUD --------------------

  Future<void> addQuickPreset({
    required String label,
    required int amount,
    required int categoryId,
    required int walletId,
  }) async {
    final record = QuickPresetRecord(
      label: label,
      amount: amount,
      categoryId: categoryId,
      walletId: walletId,
      sortOrder: state.quickPresets.length,
    );
    await _db.insertQuickPreset(record);
    state = state.copyWith(quickPresets: await _db.getQuickPresets());
  }

  Future<void> updateQuickPreset(QuickPresetRecord preset) async {
    await _db.updateQuickPreset(preset);
    state = state.copyWith(quickPresets: await _db.getQuickPresets());
  }

  Future<void> deleteQuickPreset(int id) async {
    await _db.deleteQuickPreset(id);
    state = state.copyWith(
      quickPresets: state.quickPresets
          .where((p) => p.id != id)
          .toList(growable: false),
    );
  }

  // -------------------- CATEGORIES CRUD --------------------

  Future<void> addCategory({
    required String name,
    required String type,
    required IconData icon,
    required Color color,
  }) async {
    final record = CategoryRecord(
      name: name,
      type: type,
      iconName: iconToName(icon),
      colorHex: colorToHex(color),
      isDefault: false,
    );
    await _db.insertCategory(record);
    state = state.copyWith(categories: await _db.getCategories());
  }

  Future<void> updateCategory(CategoryRecord category) async {
    await _db.updateCategory(category);
    state = state.copyWith(categories: await _db.getCategories());
  }

  Future<void> deleteCategory(int id) async {
    await _db.deleteCategory(id);
    state = state.copyWith(
      categories: state.categories.where((c) => c.id != id).toList(growable: false),
    );
  }

  // -------------------- CSV EXPORT --------------------

  Future<void> exportTransactionsCsv() async {
    await _exportService.exportAndShareCsv(
      transactions: state.transactions,
      wallets: state.wallets,
      categories: state.categories,
    );
  }
}
