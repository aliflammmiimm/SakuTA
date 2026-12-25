import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan preferensi ringan lokal (`shared_preferences`).
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyOnboardingDone = 'is_onboarding_done';
  static const String _keyNickname = 'nickname';
  static const String _keyAutoCaptureEnabled = 'auto_capture_enabled';
  static const String _keyDailyReminderEnabled = 'daily_reminder_enabled';
  static const String _keyWidgetShowCashButton = 'widget_show_cash_button';
  static const String _keyWidgetShowMascot = 'widget_show_mascot';

  static Future<PreferencesService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(prefs);
  }

  bool get isOnboardingDone => _prefs.getBool(_keyOnboardingDone) ?? false;
  Future<void> setOnboardingDone(bool value) =>
      _prefs.setBool(_keyOnboardingDone, value);

  String get nickname => _prefs.getString(_keyNickname) ?? '';
  Future<void> setNickname(String value) =>
      _prefs.setString(_keyNickname, value);

  bool get autoCaptureEnabled => _prefs.getBool(_keyAutoCaptureEnabled) ?? true;
  Future<void> setAutoCaptureEnabled(bool value) =>
      _prefs.setBool(_keyAutoCaptureEnabled, value);

  bool get dailyReminderEnabled =>
      _prefs.getBool(_keyDailyReminderEnabled) ?? true;
  Future<void> setDailyReminderEnabled(bool value) =>
      _prefs.setBool(_keyDailyReminderEnabled, value);

  bool get widgetShowCashButton =>
      _prefs.getBool(_keyWidgetShowCashButton) ?? true;
  Future<void> setWidgetShowCashButton(bool value) =>
      _prefs.setBool(_keyWidgetShowCashButton, value);

  bool get widgetShowMascot => _prefs.getBool(_keyWidgetShowMascot) ?? true;
  Future<void> setWidgetShowMascot(bool value) =>
      _prefs.setBool(_keyWidgetShowMascot, value);
}
