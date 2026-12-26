import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../utils/formatters.dart';

/// Jembatan sinkronisasi data & deep link SakuTA ke Home Screen Widget Android (`4×2`).
class HomeWidgetService {
  const HomeWidgetService();

  static const String androidProviderName = 'SakutaHomeWidgetProvider';
  static const String quickCashAction = 'quick-cash';

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  /// Stream aksi klik dari widget (mendukung *cold start* maupun saat aplikasi
  /// sudah berjalan di latar belakang).
  Stream<String> get launches {
    if (!_isAndroid) return const Stream<String>.empty();
    return HomeWidget.launches<String>((uri) {
      if (uri.scheme == 'sakuta' && uri.host == quickCashAction) {
        return quickCashAction;
      }
      if (uri.scheme == 'sakuta' && uri.path.contains(quickCashAction)) {
        return quickCashAction;
      }
      return 'home';
    });
  }

  Future<void> syncDailyBudget({
    required int remainingToday,
    required int dailyAllowance,
    required int spentToday,
    required bool showCashButton,
    required bool showMascot,
    int? remainingDays,
  }) async {
    if (!_isAndroid) return;
    try {
      final isNegative = remainingToday < 0;
      final remainingText = isNegative
          ? '-Rp${formatThousands(remainingToday.abs())}'
          : 'Rp${formatThousands(remainingToday)}';
      final progressPercent = dailyAllowance > 0
          ? ((spentToday / dailyAllowance) * 100).round().clamp(0, 100)
          : 100;
      final isLow = isNegative ||
          (dailyAllowance > 0 && remainingToday / dailyAllowance < 0.2);

      final spentCaption =
          'Terpakai Rp${formatThousands(spentToday)} dari Rp${formatThousands(dailyAllowance)}';
      final statusText = isNegative
          ? 'Melebihi jatah harian'
          : isLow
              ? 'Hampir habis, hati-hati!'
              : 'Jatah harian aman';
      final daysText = remainingDays != null && remainingDays > 0
          ? '$remainingDays hari lagi'
          : '';

      await HomeWidget.saveWidgetData<String>('remaining_text', remainingText);
      await HomeWidget.saveWidgetData<String>('spent_caption', spentCaption);
      await HomeWidget.saveWidgetData<String>('status_text', statusText);
      await HomeWidget.saveWidgetData<String>('days_text', daysText);
      await HomeWidget.saveWidgetData<int>('progress_percent', progressPercent);
      await HomeWidget.saveWidgetData<bool>('is_low', isLow);
      await HomeWidget.saveWidgetData<bool>('is_negative', isNegative);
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
