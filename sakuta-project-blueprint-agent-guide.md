# SakuTA — Pencatat Keuangan Mahasiswa (Auto-Capture QRIS & Quick Cash)

## 1. Ringkasan Proyek

**SakuTA** adalah aplikasi mobile berbasis **Flutter (Android-first)** yang dirancang khusus untuk mahasiswa guna mengatasi masalah malas mencatat pengeluaran harian. Aplikasi ini menggabungkan **Auto-Capture QRIS** (membaca notifikasi transaksi e-wallet/m-banking secara lokal di latar belakang) dengan **Quick Manual Cash** (input tunai < 5 detik menggunakan 1-Tap Preset & *custom numpad*).

**Prinsip Utama:**

* **100% Offline & Privacy-First:** Tanpa halaman Login/Register. Semua data transaksi, aturan *merchant*, dan *budget* disimpan lokal di perangkat (SQLite/Drift).
* **Dynamic Daily Budget:** Menghitung jatah jajan harian secara dinamis berdasarkan sisa *budget* dibagi sisa hari pada siklus berjalan.
* **Anti-Double Counting:** Mendeteksi notifikasi "Tarik Tunai / ATM" sebagai `transfer` (bukan `expense`) agar saldo tunai bertambah tanpa memotong jatah harian dua kali.

---

## 2. Tech Stack & Packages

Gunakan Flutter terbaru (Dart 3+) dengan rekomendasi *package* berikut di `pubspec.yaml`:

* **State Management:** `flutter_riverpod`
* **Database Lokal:** `drift`, `sqlite3_flutter_libs`, `path_provider`, `path` (atau `sqflite` jika lebih ringan)
* **Preferences:** `shared_preferences` (untuk menyimpan nama panggilan, status onboarding, dan preferensi widget)
* **Auto-Capture Notifikasi (Android):** `notification_listener_service`
* **Home Screen Widget:** `home_widget`
* **Chart / Statistik:** `fl_chart`
* **Tipografi & Format:** `google_fonts` (Poppins), `intl` (format Rupiah `Rp35.000` & tanggal Indonesia)
* **Ekspor Data:** `csv`, `share_plus`
* **Ikon:** `lucide_icons` atau `phosphor_flutter` (gaya outline tipis minimalis)

---

## 3. Design System (Wajib Konsisten di Semua Layar)

Ikuti palet warna dan gaya visual *flat minimalist cozy* berikut:

* **Background Utama:** `#FAF8F0` (Warm Cream)
* **Primary Accent:** `#7BA3C4` (Soft Pastel Blue)
* **Primary Tint / Hero Card:** `#DCEAF7` (Light Pastel Blue)
* **Text & Floating Nav Bar:** `#1C1C1E` (Dark Charcoal)
* **Safe / Positive Status:** `#7FB088` (Sage Green)
* **Warning / Alert Dot:** `#E57373` (Soft Coral)
* **Border:** Tipis (`1px`), warna `#E6E2D6`, tanpa *drop shadow* berat.
* **Radius:** Card `16px`–`20px`, Button/Pill `999px` (full rounded), Bottom Sheet top corners `24px`.
* **Tipografi:** `Poppins` (Bold untuk nominal & judul, Regular/Medium untuk label).
* **Komponen Khas:**
  * `WavyDivider`: Garis pemisah tipis bergelombang di bawah *header* (buat menggunakan `CustomPainter`).
  * `MascotWidget`: Karakter bulat minimalis yang ekspresinya berubah sesuai kondisi *budget* harian (senyum = aman, berkeringat/panik = hampir habis).
  * `FloatingBottomNavBar`: Bar mengambang berbentuk pil warna `#1C1C1E` dengan 4 ikon (Beranda, Statistik, Dompet, Pengaturan) dan 1 tombol `+` bulat biru pastel (`#7BA3C4`) menonjol di tengah atas.

> **Catatan Penamaan:** Pastikan seluruh teks di dalam aplikasi menggunakan nama **SakuTA** (jangan gunakan nama lama "SakuAuto").

---

## 4. Skema Database Lokal (SQLite / Drift)

Implementasikan 6 tabel berikut:

1. **`wallets`**: `id`, `name` (Tunai, DANA, GoPay, ShopeePay, BCA Mobile), `type` (`cash` | `ewallet` | `bank`), `package_name` (nullable, misal `id.dana`), `initial_balance` (int), `is_active` (bool).
2. **`categories`**: `id`, `name`, `type` (`expense` | `income`), `icon_name`, `color_hex`, `is_default` (bool).
3. **`transactions`**: `id`, `wallet_id`, `target_wallet_id` (nullable, khusus `transfer`), `category_id` (nullable jika belum dikategorikan), `amount` (int, Rupiah bulat), `type` (`expense` | `income` | `transfer`), `input_source` (`auto_qris` | `manual_cash` | `auto_transfer`), `merchant_name`, `raw_notification`, `is_needs_review` (bool), `transaction_date` (ISO-8601), `created_at`.
4. **`merchant_rules`**: `id`, `keyword` (lowercase, unique), `category_id`, `match_count` (int), `updated_at`.
5. **`quick_presets`**: `id`, `label` (misal: Parkir Motor), `amount` (int), `category_id`, `wallet_id`, `sort_order`.
6. **`budget_cycles`**: `id`, `start_date` (`YYYY-MM-DD`), `end_date` (`YYYY-MM-DD`), `total_budget` (int), `is_active` (bool).

**Seed Data Awal (Saat Pertama Kali Install):**

* **Wallets:** `Tunai` (cash), `DANA` (`id.dana`), `GoPay` (`com.gojek.app`), `ShopeePay` (`com.shopee.id`), `BCA Mobile` (`com.bca`).
* **Categories (Expense):** Makan & Minum, Transport, Akademik, Kebutuhan Kos, Jajan & Kopi, Lainnya.
* **Categories (Income):** Uang Bulanan, Beasiswa, Freelance, Lainnya.
* **Quick Presets:** Parkir Motor (Rp2.000), Air Galon (Rp6.000), Print & Fotokopi (Rp3.000), Es Teh (Rp5.000).

---

## 5. Daftar Layar & Spesifikasi Fungsional

### A. Alur Onboarding (Hanya muncul sekali saat `isOnboardingDone == false`)

1. **Welcome Screen:** Header biru pastel dengan logo `SakuTA`, maskot besar di tengah, tombol `"Mulai Sekarang"`, teks `"100% Offline & Aman"`.
2. **Setup Awal:** Form input `Nama Panggilan`, `Total Budget Siklus`, `Periode Siklus` (start–end date picker), kartu izin `"Aktifkan Auto-Capture QRIS"` (tombol `"Izinkan"` membuka setting Notification Access Android), dan tombol `"Masuk ke Dashboard"`.

### B. 4 Halaman Utama (Menggunakan `FloatingBottomNavBar`)

3. **Beranda (Home):**
   * Header `SakuTA` + `WavyDivider`.
   * Sapaan `"Halo, [Nama]!"` + badge bulat persentase `"Sisa bulan XX%"`.
   * Strip tanggal 7 hari horizontal (`Sen, Sel, Rab, Kam, Jum, Sab, Min`) yang bisa diklik untuk memfilter transaksi per hari.
   * **Hero Card (Biru Pastel):** Menampilkan `"Sisa Jatah Hari Ini"`, nominal besar (misal `Rp35.000`), *progress bar*, caption `"Terpakai RpX dari RpY"`, dan `MascotWidget`.
   * **Alert Pill (Kondisional):** Muncul jika ada transaksi dengan `is_needs_review == true` (`"X transaksi QRIS baru butuh kategori • Tap untuk atur"`). Saat diketuk, buka Modal Bottom Sheet untuk memilih kategori 1-tap dan otomatis simpan ke `merchant_rules`.
   * **Daftar Transaksi Hari Ini:** Kartu dengan ikon kategori, nama merchant, badge `QRIS` (biru) atau `Cash` (krem) + jam (`• 12:30`), dan nominal di kanan.
4. **Statistik:**
   * Segmented toggle: `"Minggu Ini"` | `"Bulan Ini"`.
   * Summary Card: Total Pengeluaran + *horizontal stacked bar* perbandingan rasio **QRIS vs Cash**.
   * Breakdown Kategori: Donut chart (`fl_chart`) + daftar persentase dan nominal per kategori.
   * Mascot Insight Card di bawah (membandingkan pengeluaran periode ini vs periode sebelumnya).
5. **Dompet & Auto-Capture:**
   * Status Banner hijau sage: `"Auto-Capture QRIS Aktif"` dengan *toggle switch*.
   * Grid 2x2 **Sumber Dana** (menampilkan saldo kalkulasi tiap dompet).
   * Daftar **Aplikasi Terpantau** dengan *toggle switch* per aplikasi (DANA, GoPay, ShopeePay, BCA Mobile).
   * Tombol `"Memori Merchant (X aturan tersimpan) >"` -> membuka sub-halaman daftar `merchant_rules` yang bisa diedit/dihapus.
6. **Pengaturan:**
   * Kartu Profil & Budget (nama, siklus, total budget) + tombol `"Ubah"` -> membuka **Modal Bottom Sheet Ubah Profil & Budget**.
   * **Pengaturan Cepat:** Menu ke sub-halaman `Kelola Preset 1-Tap`, `Kategori Transaksi`, `Widget Layar Utama`.
   * **Sistem & Privasi:** Menu ke `Panduan Anti-Mati Latar Belakang`, toggle `Pengingat Catat Harian`, dan tombol `Ekspor Data (CSV / Excel)` yang langsung mengekspor tabel `transactions` dan memanggil `share_plus`.

### C. Modal Bottom Sheet & Sub-Halaman Pendukung

 7. **Catat Tunai Cepat (Modal Bottom Sheet dari tombol `+`):**
    * Baris horizontal *chip* **Preset 1-Tap** (sekali tap langsung simpan & tutup sheet).
    * Tampilan nominal besar + input catatan opsional.
    * Baris ikon kategori + **Custom Numeric Keypad** (`1-9`, `000`, `0`, `backspace`) + tombol `"Simpan Pengeluaran"`.
 8. **Ubah Profil & Budget (Modal Bottom Sheet):** Edit nama, total budget, periode siklus -> langsung hitung ulang *Dynamic Daily Budget*.
 9. **Kelola Preset 1-Tap (Sub-halaman) + Modal Bottom Sheet Tambah/Edit Preset.**
10. **Kategori Transaksi (Sub-halaman dengan tab Pengeluaran/Pemasukan) + Modal Bottom Sheet Tambah/Edit Kategori (pilih nama, warna pastel, ikon).**
11. **Widget Layar Utama (Sub-halaman):** Pratinjau widget 4x2, toggle tampilkan tombol `+ Cash` & ekspresi maskot, tombol pasang widget via `home_widget`.
12. **Status Auto-Capture (Sub-halaman):** Checklist 3 izin (Akses Notifikasi, Matikan Optimasi Baterai, Autostart) + tombol `"Tes Tangkap Notifikasi"` (mensimulasikan notifikasi QRIS masuk untuk pengujian lokal).

---

## 6. Logika Inti (Core Business Logic)

### A. Rumus Dynamic Daily Budget

```dart
// Hitung sisa budget sebelum pengeluaran hari ini
final remainingBeforeToday = cycle.totalBudget - spentBeforeToday;
// Sisa hari termasuk hari ini (minimal 1)
final remainingDays = max(1, cycle.endDate.difference(today).inDays + 1);
// Jatah harian hari ini
final dailyAllowance = (remainingBeforeToday / remainingDays).floor();
// Sisa jatah hari ini
final remainingToday = dailyAllowance - spentToday;
```

### B. Regex Parser Notifikasi QRIS

Buat kelas modular `NotificationParserService` yang menerima `(String packageName, String title, String body)`:

1. Cek apakah `packageName` ada di daftar `wallets` yang aktif.
2. Abaikan notifikasi promo (mengandung kata: `diskon`, `cashback`, `promo`, `voucher`, `yuk`).
3. Deteksi **Tarik Tunai**: jika mengandung `tarik tunai` atau `penarikan tunai` -> simpan sebagai `type = 'transfer'`, `target_wallet_id = Tunai`.
4. Deteksi **Pengeluaran**: jika mengandung `bayar`, `pembayaran`, `berhasil`, `transaksi` -> ekstrak nominal menggunakan Regex `RegExp(r'Rp\s?([\d.,]+)', caseSensitive: false)` dan bersihkan titik/koma menjadi `int`.
5. Ekstrak nama merchant (teks setelah kata `ke ` atau `di `), lalu cocokkan dengan tabel `merchant_rules`. Jika cocok, isi `category_id` otomatis; jika tidak, set `is_needs_review = true`.

---

## 7. Struktur Folder Proyek

Gunakan arsitektur *feature-first* yang bersih:

```text
lib/
├── main.dart
├── core/
│   ├── theme/          # AppColors, AppTheme, WavyDivider, MascotWidget
│   ├── database/       # Drift database, tables, seed data, DAOs
│   ├── services/       # NotificationParserService, HomeWidgetService, ExportService
│   └── utils/          # CurrencyFormatter, DateHelper, BudgetCalculator
├── features/
│   ├── onboarding/     # WelcomeScreen, SetupAwalScreen
│   ├── home/           # HomeScreen, HeroBudgetCard, ReviewQrisSheet
│   ├── quick_cash/     # QuickCashBottomSheet, CustomNumpad
│   ├── statistics/     # StatisticsScreen, CategoryDonutChart
│   ├── wallets/        # WalletsScreen, MerchantRulesScreen
│   └── settings/       # SettingsScreen, EditProfileSheet, PresetsScreen,
│                       # CategoriesScreen, WidgetConfigScreen, AutoCaptureStatusScreen
└── shared/
    └── widgets/        # FloatingBottomNavBar, TransactionCard
```

---

## 8. Tahapan Eksekusi untuk Agen (Roadmap)

Kerjakan secara berurutan dan pastikan setiap tahap *compile* tanpa error sebelum lanjut:

1. **Tahap 1 (Setup & Theme):** Inisialisasi `pubspec.yaml`, konfigurasi `AppTheme` (Poppins + palet warna), `WavyDivider`, dan `FloatingBottomNavBar`.
2. **Tahap 2 (Database & State):** Buat skema Drift/SQLite lengkap dengan *seed data* awal dan *Riverpod providers* untuk kalkulasi *Dynamic Daily Budget*.
3. **Tahap 3 (Onboarding & Main Screens):** Bangun Welcome Screen, Setup Awal, Beranda, Quick Cash Bottom Sheet, Statistik, Dompet, dan Pengaturan.
4. **Tahap 4 (Sub-Screens & CRUD):** Bangun seluruh sub-halaman Pengaturan, *Bottom Sheet* CRUD (Preset, Kategori, Edit Profil), dan fitur Ekspor CSV.
5. **Tahap 5 (Native Android Integration):** Integrasikan `notification_listener_service`, `NotificationParserService` (beserta tombol *Tes Tangkap Notifikasi*), dan `home_widget` (termasuk konfigurasi `AndroidManifest.xml`).