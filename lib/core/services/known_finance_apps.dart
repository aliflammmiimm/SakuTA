/// Definisi aplikasi e-wallet / m-banking populer Indonesia untuk auto-deteksi
/// dan Tier 1 parser spesifik.
class KnownFinanceApp {
  const KnownFinanceApp({
    required this.name,
    required this.packageName,
    required this.walletType, // ewallet | bank
  });

  final String name;
  final String packageName;
  final String walletType;
}

/// Daftar komprehensif e-wallet & m-banking populer Indonesia.
const List<KnownFinanceApp> kKnownIndonesianFinanceApps = <KnownFinanceApp>[
  // E-Wallets
  KnownFinanceApp(
    name: 'DANA',
    packageName: 'id.dana',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'GoPay / Gojek',
    packageName: 'com.gojek.app',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'GoPay',
    packageName: 'com.gojek.gopay',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'ShopeePay',
    packageName: 'com.shopee.id',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'OVO',
    packageName: 'ovo.id',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'LinkAja',
    packageName: 'com.telkom.mwallet',
    walletType: 'ewallet',
  ),
  KnownFinanceApp(
    name: 'Flip',
    packageName: 'id.flip',
    walletType: 'ewallet',
  ),

  // M-Banking & Bank Digital
  KnownFinanceApp(
    name: 'BCA Mobile',
    packageName: 'com.bca',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'myBCA',
    packageName: 'com.bca.mybca.omni.android',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'blu by BCA',
    packageName: 'com.bcadigital.blu',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: "Livin' by Mandiri",
    packageName: 'id.bmri.livin',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'BRImo',
    packageName: 'id.co.bri.brimo',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'BNI Mobile',
    packageName: 'src.com.bni',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'wondr by BNI',
    packageName: 'id.bni.wondr',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'BSI Mobile',
    packageName: 'com.bsm.activity2',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'BYOND by BSI',
    packageName: 'co.id.bankbsi.superapp',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'SeaBank',
    packageName: 'id.co.bankbkemobile.digitalbank',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'Bank Jago',
    packageName: 'com.jago.digitalBanking',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'Jenius',
    packageName: 'com.btpn.dc',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'OCTO Mobile',
    packageName: 'id.co.cimbniaga.mobile.android',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'PermataME',
    packageName: 'net.myinfosys.PermataMobileX',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'neobank (BNC)',
    packageName: 'com.bnc.finance',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'Allo Bank',
    packageName: 'com.allobank.app',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'Krom Bank',
    packageName: 'id.krom.app',
    walletType: 'bank',
  ),
  KnownFinanceApp(
    name: 'D-Bank PRO',
    packageName: 'id.co.danamon.dbank',
    walletType: 'bank',
  ),
];

KnownFinanceApp? findKnownFinanceApp(String packageName) {
  final lower = packageName.toLowerCase();
  for (final app in kKnownIndonesianFinanceApps) {
    if (app.packageName.toLowerCase() == lower) return app;
  }
  return null;
}
