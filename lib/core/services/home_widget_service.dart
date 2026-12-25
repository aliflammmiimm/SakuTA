import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../utils/formatters.dart';

/// Jembatan sinkronisasi data SakuTA ke Home Screen Widget Android (`4×2`).
class HomeWidgetService {
  const HomeWidgetService();

  static const String androidProviderName = 'SakutaHomeWidgetProvider';

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<void> syncDailyBudget({
    required int remainingToday,
    required int dailyAllowance,
    required int spentToday,
    required bool showCashButton,
    required bool showMascot,
  }) async {
    if (!_isAndroid) return;
    try {
      final remainingText = remainingToday < 0
          ? '-Rp${formatThousands(remainingToday.abs())}'
          : 'Rp${formatThousands(remainingToday)}';
      final progressPercent = dailyAllowance > 0
          ? ((spentToday / dailyAllowance) * 100).round().clamp(0, 100)
          : 100;
      final isLow = remainingToday < 0 ||
          (dailyAllowance > 0 && remainingToday / dailyAllowance < 0.2);

      await HomeWidget.saveWidgetData<String>('remaining_text', remainingText);
      await HomeWidget.saveWidgetData<int>('progress_percent', progressPercent);
      await HomeWidget.saveWidgetData<bool>('is_low', isLow);
      await HomeWidget.saveWidgetData<bool>('show_cash_button', showCashButton);
      await HomeWidget.saveWidgetData<bool>('show_mascot', showMascot);

      await HomeWidget.updateWidget(
        androidName: androidProviderName,
      );
    } catch (_) {
      // Aman diabaikan bila widget belum terpasang atau berjalan di test.
    }
  }

  Future<bool> requestPinWidget() async {
    if (!_isAndroid) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
      if (!supported) return false;
      await HomeWidget.requestPinWidget(androidName: androidProviderName);
      return true;
    } catch (_) {
      return false;
    }
  }
}
