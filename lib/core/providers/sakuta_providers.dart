import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/models.dart';
import '../database/sakuta_database.dart';
import '../services/android_system_service.dart';
import '../services/backup_service.dart';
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
    this.batteryOptimizationIgnored = false,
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
  final bool batteryOptimizationIgnored;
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
      batteryOptimizationIgnored: false,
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
    bool? batteryOptimizationIgnored,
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
      batteryOptimizationIgnored:
          batteryOptimizationIgnored ?? this.batteryOptimizationIgnored,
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

final backupServiceProvider = Provider<BackupService>(
  (ref) => const BackupService(),
);

final installedAppsServiceProvider = Provider<InstalledAppsService>(
  (ref) => const InstalledAppsService(),
);

final androidSystemServiceProvider = Provider<AndroidSystemService>(
  (ref) => const AndroidSystemService(),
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
  BackupService get _backupService => ref.read(backupServiceProvider);
  InstalledAppsService get _installedApps =>
      ref.read(installedAppsServiceProvider);
  AndroidSystemService get _systemService =>
      ref.read(androidSystemServiceProvider);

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

      final wallets = await _db.getWallets();
      final categories = await _db.getCategories();
      final transactions = await _db.getTransactions();
      final merchantRules = await _db.getMerchantRules();
      final quickPresets = await _db.getQuickPresets();
      final savedCycle = await _db.getActiveBudgetCycle();
      final permGranted = await _bridge.isPermissionGranted();
      final batteryIgnored =
          await _systemService.isIgnoringBatteryOptimizations();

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
        batteryOptimizationIgnored: batteryIgnored,
        activeCycle: cycle,
        wallets: wallets,
        categories: categories,
        transactions: transactions,
        merchantRules: merchantRules,
        quickPresets: quickPresets,
        lastAutoRolloverCycle: rolledOverCycle,
      );

      _syncNotificationListener();
      unawaited(_syncHomeWidget());
      if (state.dailyReminderEnabled) {
        unawaited(_systemService.setDailyReminder(enabled: true));
      }
      // Jalankan pemindaian PackageManager di latar belakang agar animasi
      // splash screen tidak tersendat saat aplikasi pertama dibuka.
      unawaited(_detectFinanceAppsInBackground());
    } catch (_) {
      // Fallback aman agar UI tetap berjalan jika platform tidak mendukung SQLite.
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> _detectFinanceAppsInBackground() async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      final detectedApps = await _installedApps.detectInstalledFinanceApps();
      var insertedAny = false;
      for (final app in detectedApps) {
        final insertedId = await _db.insertWalletIfMissing(
          name: app.name,
          type: app.walletType,
          packageName: app.packageName,
        );
        if (insertedId != null) insertedAny = true;
      }
      if (insertedAny) {
        state = state.copyWith(wallets: await _db.getWallets());
      }
    } catch (_) {
      // Aman diabaikan bila platform tidak mendukung `installed_apps`.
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
      remainingDays: summary.remainingDays,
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
    final batteryIgnored =
        await _systemService.isIgnoringBatteryOptimizations();
    state = state.copyWith(
      notificationPermissionGranted: granted,
      batteryOptimizationIgnored: batteryIgnored,
    );
    _syncNotificationListener();
  }

  Future<bool> openBatteryOptimizationSettings() =>
      _systemService.openBatteryOptimizationSettings();

  Future<bool> openAutostartSettings() =>
      _systemService.openAutostartSettings();

  Future<void> setAutoCaptureEnabled(bool value) async {
    await _prefs?.setAutoCaptureEnabled(value);
    state = state.copyWith(autoCaptureEnabled: value);
    _syncNotificationListener();
  }

  Future<void> setDailyReminderEnabled(bool value) async {
    if (value) {
      await _systemService.requestPostNotificationPermission();
    }
    await _prefs?.setDailyReminderEnabled(value);
    await _systemService.setDailyReminder(enabled: value, hour: 20, minute: 0);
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
    String type = 'expense',
    String? walletName,
  }) async {
    WalletRecord? chosenWallet;
    if (walletName != null && walletName.trim().isNotEmpty) {
      for (final w in state.wallets) {
        if (w.name.toLowerCase() == walletName.trim().toLowerCase()) {
          chosenWallet = w;
          break;
        }
      }
    }
    final walletId = chosenWallet?.id ?? state.cashWallet?.id ?? 1;
    final isCash = (chosenWallet?.type ?? 'cash') == 'cash';
    final category = state.categories.firstWhere(
      (c) =>
          c.type == type &&
          c.name.toLowerCase() == categoryName.toLowerCase(),
      orElse: () => state.categories.firstWhere(
        (c) => c.type == type,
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
      walletId: walletId,
      categoryId: category.id,
      amount: amount,
      type: type,
      inputSource: isCash ? 'manual_cash' : 'auto_qris',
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

  Future<void> updateTransaction({
    required int txId,
    required int amount,
    required String merchantName,
    required String type,
    required int walletId,
    required int? categoryId,
  }) async {
    final existing =
        state.transactions.where((t) => t.id == txId).firstOrNull;
    if (existing == null) return;

    final updated = existing.copyWith(
      amount: amount,
      merchantName: merchantName,
      type: type,
      walletId: walletId,
      categoryId: categoryId,
      isNeedsReview: false,
    );
    await _db.updateTransaction(updated);
    state = state.copyWith(
      transactions: state.transactions
          .map((t) => t.id == txId ? updated : t)
          .toList(growable: false),
    );
    await _syncHomeWidget();
  }

  Future<void> deleteTransaction(int txId) async {
    await _db.deleteTransaction(txId);
    state = state.copyWith(
      transactions: state.transactions
          .where((t) => t.id != txId)
          .toList(growable: false),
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

    // Cegah pencatatan ganda bila aplikasi e-wallet/bank memicu update notifikasi serupa.
    if (NotificationParserService.isDuplicateNotification(
      candidate: parsed,
      recentTransactions: state.transactions,
    )) {
      return null;
    }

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

  // -------------------- JSON BACKUP & RESTORE --------------------

  Future<void> exportBackupJson() async {
    final cycles = await _db.getAllBudgetCycles();
    await _backupService.exportAndShareBackup(
      nickname: state.nickname,
      autoCaptureEnabled: state.autoCaptureEnabled,
      dailyReminderEnabled: state.dailyReminderEnabled,
      widgetShowCashButton: state.widgetShowCashButton,
      widgetShowMascot: state.widgetShowMascot,
      wallets: state.wallets,
      categories: state.categories,
      transactions: state.transactions,
      merchantRules: state.merchantRules,
      quickPresets: state.quickPresets,
      budgetCycles: cycles.isNotEmpty ? cycles : <BudgetCycleRecord>[state.activeCycle],
    );
  }

  /// Membuka pemilih file Android (`.json`), memvalidasi backup, dan
  /// memulihkan seluruh 6 tabel SQLite + preferensi secara atomik.
  /// Mengembalikan jumlah transaksi yang dipulihkan, atau `null` bila batal.
  Future<int?> restoreBackupFromPicker() async {
    final raw = await _systemService.pickBackupJsonContent();
    if (raw == null || raw.trim().isEmpty) return null;

    final payload = _backupService.parseBackupJson(raw);
    await _db.restoreAllData(
      wallets: payload.wallets,
      categories: payload.categories,
      transactions: payload.transactions,
      merchantRules: payload.merchantRules,
      quickPresets: payload.quickPresets,
      budgetCycles: payload.budgetCycles,
    );

    final p = payload.preferences;
    final nick = (p['nickname'] as String?) ?? state.nickname;
    final autoCap = (p['autoCaptureEnabled'] as bool?) ?? state.autoCaptureEnabled;
    final reminder =
        (p['dailyReminderEnabled'] as bool?) ?? state.dailyReminderEnabled;
    final showCash =
        (p['widgetShowCashButton'] as bool?) ?? state.widgetShowCashButton;
    final showMascot =
        (p['widgetShowMascot'] as bool?) ?? state.widgetShowMascot;

    await _prefs?.setNickname(nick);
    await _prefs?.setAutoCaptureEnabled(autoCap);
    await _prefs?.setDailyReminderEnabled(reminder);
    await _prefs?.setWidgetShowCashButton(showCash);
    await _prefs?.setWidgetShowMascot(showMascot);
    await _systemService.setDailyReminder(enabled: reminder, hour: 20, minute: 0);

    final savedCycle = await _db.getActiveBudgetCycle();
    state = state.copyWith(
      nickname: nick,
      autoCaptureEnabled: autoCap,
      dailyReminderEnabled: reminder,
      widgetShowCashButton: showCash,
      widgetShowMascot: showMascot,
      activeCycle: savedCycle ?? state.activeCycle,
      wallets: await _db.getWallets(),
      categories: await _db.getCategories(),
      transactions: await _db.getTransactions(),
      merchantRules: await _db.getMerchantRules(),
      quickPresets: await _db.getQuickPresets(),
    );

    _syncNotificationListener();
    await _syncHomeWidget();
    return payload.transactions.length;
  }
}
