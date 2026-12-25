import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuta/core/providers/sakuta_providers.dart';
import 'package:sakuta/core/services/notification_capture_bridge.dart';
import 'package:sakuta/core/theme/mascot_widget.dart';
import 'package:sakuta/features/home/home_screen.dart';
import 'package:sakuta/features/onboarding/setup_awal_screen.dart';
import 'package:sakuta/features/settings/auto_capture_status_screen.dart';
import 'package:sakuta/features/settings/categories_screen.dart';
import 'package:sakuta/features/settings/presets_screen.dart';
import 'package:sakuta/features/settings/settings_screen.dart';
import 'package:sakuta/features/settings/widget_config_screen.dart';
import 'package:sakuta/features/statistics/statistics_screen.dart';
import 'package:sakuta/features/wallets/merchant_rules_screen.dart';
import 'package:sakuta/features/wallets/wallets_screen.dart';
import 'package:sakuta/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotificationBridge extends NotificationCaptureBridge {
  const _FakeNotificationBridge();

  @override
  bool get isSupported => false;

  @override
  Future<bool> isPermissionGranted() async => false;

  @override
  Future<bool> requestPermission() async => true;
}

void main() {
  testWidgets(
      'Alur Welcome -> Setup Awal -> Beranda dan interaksi utama berjalan mulus',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationBridgeProvider
              .overrideWithValue(const _FakeNotificationBridge()),
        ],
        child: const SakuTaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SakuTA'), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(find.text('100% Offline & Aman'), findsOneWidget);

    // Simulasi hover kursor mouse di sekitar layar.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(20, 40));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(const Offset(360, 740));
    await tester.pump(const Duration(milliseconds: 120));

    // Simulasi sentuhan & geser jari di smartphone.
    final finger = await tester.startGesture(const Offset(60, 760));
    await finger.moveTo(const Offset(340, 200));
    await tester.pump(const Duration(milliseconds: 120));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 200));

    // Pastikan interaksi tap pada maskot berjalan mulus tanpa error.
    await tester.tap(find.byType(MascotWidget));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 700));

    // Klik tombol Mulai Sekarang untuk membuka halaman Setup Awal.
    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byType(SetupAwalScreen), findsOneWidget);
    expect(find.text('Atur Saku Kamu'), findsOneWidget);

    // Isi nama & budget.
    await tester.enterText(find.byType(TextField).at(0), 'Ali');
    await tester.enterText(find.byType(TextField).at(1), '1500000');
    await tester.pump();
    expect(find.text('Rp 1.500.000'), findsOneWidget);

    // Toggle tombol Izinkan.
    await tester.tap(find.text('Izinkan'));
    await tester.pump();
    expect(find.text('Aktif'), findsOneWidget);

    // Pilih tanggal mulai & akhir via custom date picker Bahasa Indonesia.
    await tester.tap(find.text('Tanggal mulai'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pilih Tanggal Mulai'), findsOneWidget);
    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Min'), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Tanggal akhir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('20'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Pastikan pratinjau jatah harian muncul sebelum masuk Dashboard.
    expect(find.textContaining('Jatah harian:'), findsOneWidget);

    // Masuk ke Dashboard (Beranda).
    await tester.ensureVisible(find.text('Masuk ke Dashboard'));
    await tester.pump();
    await tester.tap(find.text('Masuk ke Dashboard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Halo, Ali!'), findsOneWidget);
    expect(find.text('Sisa Jatah Hari Ini'), findsOneWidget);
    expect(find.text('Warkop Daeng'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kopi Kenangan'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Parkir Kampus'), findsOneWidget);
    expect(find.text('Kopi Kenangan'), findsOneWidget);

    // Kembali ke atas untuk tap alert pill kategorisasi 1-tap.
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(
      find.text('1 transaksi QRIS baru butuh kategori • Tap untuk atur'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Atur Kategori QRIS'), findsOneWidget);
    await tester.tap(find.text('Makan & Minum'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.text('1 transaksi QRIS baru butuh kategori • Tap untuk atur'),
      findsNothing,
    );

    // Pindah ke tab Statistik dan uji toggle Minggu Ini <-> Bulan Ini.
    await tester.tap(find.byTooltip('Statistik'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(StatisticsScreen), findsOneWidget);
    expect(find.text('Rp845.000'), findsOneWidget);
    expect(find.text('QRIS 75%'), findsOneWidget);
    expect(find.text('Cash 25%'), findsOneWidget);

    await tester.tap(find.text('Bulan Ini'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Rp2.640.000'), findsOneWidget);
    expect(find.text('QRIS 68%'), findsOneWidget);

    // Tap kategori untuk menyorot donut chart.
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.text('Makan & Minum'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('48%'), findsOneWidget);

    // Pindah ke tab Dompet & uji Memori Merchant.
    await tester.tap(find.byTooltip('Dompet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(WalletsScreen), findsOneWidget);
    expect(find.text('Auto-Capture QRIS Aktif'), findsOneWidget);
    expect(find.text('Rp120.000'), findsOneWidget);
    expect(find.text('Tambah Aplikasi'), findsOneWidget);

    // Uji ketuk kartu Sumber Dana untuk membuka sheet Ubah / Koreksi Saldo.
    await tester.tap(find.text('Rp120.000'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ubah / Koreksi Saldo'), findsOneWidget);
    expect(find.text('Saldo Asli'), findsOneWidget);
    expect(find.text('Saldo Awal'), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('Rp 1.200.000'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rp1.200.000'), findsOneWidget);

    // Uji buka modal bottom sheet + Tambah Aplikasi.
    ScaffoldMessenger.of(tester.element(find.byType(WalletsScreen)))
        .removeCurrentSnackBar();
    await tester.pump();
    await tester.ensureVisible(find.text('Tambah Aplikasi'));
    await tester.tap(find.text('Tambah Aplikasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Dipantau'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari nama aplikasi atau package...'),
      'Flip',
    );
    await tester.pump();
    expect(find.text('id.flip'), findsOneWidget);
    expect(find.text('Tier 1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Scroll ke bawah untuk membuka sub-halaman Memori Merchant.
    ScaffoldMessenger.of(tester.element(find.byType(WalletsScreen)))
        .removeCurrentSnackBar();
    await tester.pump();
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Memori Merchant (24 aturan tersimpan)'), findsOneWidget);
    await tester.tap(find.text('Memori Merchant (24 aturan tersimpan)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MerchantRulesScreen), findsOneWidget);
    expect(find.text('warkop daeng'), findsOneWidget);

    // Kembali ke tab Pengaturan & uji sheet Ubah Profil & Budget.
    Navigator.of(tester.element(find.byType(MerchantRulesScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Kelola Preset 1-Tap'), findsOneWidget);
    expect(find.text('Pengaturan Cepat'), findsOneWidget);
    expect(find.text('Sistem & Privasi'), findsOneWidget);

    await tester.tap(find.text('Ubah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Ubah Profil & Budget'), findsOneWidget);
    expect(
      find.text(
        'Sisa jatah harianmu akan otomatis dihitung ulang setelah disimpan.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Buka Kelola Preset 1-Tap dari Pengaturan.
    await tester.tap(find.text('Kelola Preset 1-Tap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PresetsScreen), findsOneWidget);
    expect(find.text('Parkir Motor'), findsOneWidget);
    expect(find.text('Air Galon'), findsOneWidget);
    expect(find.text('Print & Fotokopi'), findsOneWidget);
    expect(find.text('+ Tambah Preset Baru'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Buka Kategori Transaksi dari Pengaturan & uji tab Pemasukan.
    await tester.tap(find.text('Kategori Transaksi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CategoriesScreen), findsOneWidget);
    expect(find.text('Makan & Minum'), findsOneWidget);
    expect(find.text('Jajan & Kopi'), findsOneWidget);
    await tester.tap(find.text('Pemasukan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Uang Bulanan'), findsOneWidget);
    expect(find.text('Beasiswa'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Buka Widget Layar Utama dari Pengaturan & cek nama SakuTA.
    await tester.tap(find.text('Widget Layar Utama'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WidgetConfigScreen), findsOneWidget);
    expect(find.text('Pratinjau Widget'), findsOneWidget);
    expect(
      find.text('Atau tahan layar utama HP > Widget > SakuTA'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Buka Status Auto-Capture dari Panduan Anti-Mati Latar Belakang.
    await tester.tap(find.text('Panduan Anti-Mati Latar Belakang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AutoCaptureStatusScreen), findsOneWidget);
    expect(find.text('Status Auto-Capture'), findsOneWidget);
    expect(
      find.text('Agar sistem HP tidak mematikan SakuTA'),
      findsOneWidget,
    );
    expect(find.text('Tes Tangkap Notifikasi'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Buka bottom sheet Catat Tunai Cepat dari tombol `+` dan input via numpad.
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Catat Tunai Cepat'), findsOneWidget);
    expect(find.text('Parkir 2rb'), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.pump();
    expect(find.text('Rp 15.000'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Nasi Goreng');
    await tester.pump();
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Transaksi baru langsung tampil di Beranda.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Nasi Goreng'), findsOneWidget);
    expect(find.text('-Rp15.000'), findsOneWidget);
  });
}
