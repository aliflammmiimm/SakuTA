import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';

/// Pembungkus aman untuk `notification_listener_service` (khusus Android).
class NotificationCaptureBridge {
  const NotificationCaptureBridge();

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<bool> isPermissionGranted() async {
    if (!isSupported) return false;
    try {
      return await NotificationListenerService.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      return await NotificationListenerService.requestPermission();
    } catch (_) {
      return false;
    }
  }

  Stream<ServiceNotificationEvent> get stream {
    if (!isSupported) {
      return const Stream<ServiceNotificationEvent>.empty();
    }
    return NotificationListenerService.notificationsStream;
  }
}
