import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:installed_apps/installed_apps.dart';

import 'known_finance_apps.dart';

/// Ringkasan aplikasi terinstal untuk ditampilkan pada pemilih `+ Tambah Aplikasi`.
class DeviceAppItem {
  const DeviceAppItem({
    required this.name,
    required this.packageName,
    this.iconBytes,
    this.isPopularFinanceApp = false,
  });

  final String name;
  final String packageName;
  final Uint8List? iconBytes;
  final bool isPopularFinanceApp;
}

/// Layanan deteksi otomatis aplikasi e-wallet / m-banking yang terinstal di HP
/// menggunakan package `installed_apps` (aman di desktop / widget test).
class InstalledAppsService {
  const InstalledAppsService();

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// Mendeteksi aplikasi e-wallet / m-banking populer Indonesia yang terinstal.
  Future<List<KnownFinanceApp>> detectInstalledFinanceApps() async {
    if (!isSupported) return const <KnownFinanceApp>[];
    try {
      final packageNames = kKnownIndonesianFinanceApps
          .map((a) => a.packageName)
          .toList(growable: false);

      final installed = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: false,
        withIcon: false,
        detectPlatformType: false,
        packageNames: packageNames,
      );

      final foundPackages = installed
          .map((a) => a.packageName.toLowerCase())
          .toSet();

      return kKnownIndonesianFinanceApps
          .where((a) => foundPackages.contains(a.packageName.toLowerCase()))
          .toList(growable: false);
    } catch (_) {
      return const <KnownFinanceApp>[];
    }
  }

  /// Mengambil daftar semua aplikasi yang dapat diluncurkan user untuk picker
  /// `+ Tambah Aplikasi`.
  Future<List<DeviceAppItem>> getLaunchableApps({
    bool withIcons = true,
  }) async {
    if (!isSupported) return const <DeviceAppItem>[];
    try {
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: true,
        excludeNonLaunchableApps: true,
        withIcon: withIcons,
        detectPlatformType: false,
      );

      final items = apps
          .where((a) => a.packageName != 'com.example.sakuta')
          .map(
            (a) => DeviceAppItem(
              name: a.name.trim().isNotEmpty ? a.name.trim() : a.packageName,
              packageName: a.packageName,
              iconBytes: a.icon,
              isPopularFinanceApp: findKnownFinanceApp(a.packageName) != null,
            ),
          )
          .toList(growable: true);

      // Urutkan: aplikasi finansial populer di atas, lalu alfabetis.
      items.sort((a, b) {
        if (a.isPopularFinanceApp != b.isPopularFinanceApp) {
          return a.isPopularFinanceApp ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

      return items;
    } catch (_) {
      return const <DeviceAppItem>[];
    }
  }
}
