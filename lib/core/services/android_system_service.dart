import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Layanan jembatan `MethodChannel` ke pengaturan native Android SakuTA:
/// - Optimasi baterai (anti-mati latar belakang)
/// - Halaman Autostart per merek HP (Xiaomi/Oppo/Realme/Vivo/Samsung/dll.)
/// - Pengingat Catat Harian lokal via `AlarmManager`
/// - Izin `POST_NOTIFICATIONS` (Android 13+)
class AndroidSystemService {
  const AndroidSystemService();

  static const MethodChannel _channel = MethodChannel('id.sakuta/system');

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<bool> isIgnoringBatteryOptimizations() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openBatteryOptimizationSettings() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'openBatteryOptimizationSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAutostartSettings() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('openAutostartSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPostNotificationPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'requestPostNotificationPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> pickBackupJsonContent() async {
    if (!isSupported) return null;
    return _channel.invokeMethod<String>('pickBackupJsonContent');
  }

  Future<bool> setDailyReminder({
    required bool enabled,
    int hour = 20,
    int minute = 0,
  }) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'setDailyReminder',
            <String, Object>{
              'enabled': enabled,
              'hour': hour,
              'minute': minute,
            },
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
