import 'domain_enums.dart';

/// Aplikasi atau bank yang dipakai membayar. Kunci disimpan di database,
/// nama hanya untuk tampilan.
class PaymentProvider {
  const PaymentProvider(this.key, this.name, this.method, this.source);

  final String key;
  final String name;
  final PaymentMethod method;

  /// Nama sumber notifikasi yang dikenali `NotificationParser`.
  final String source;

  static const all = <PaymentProvider>[
    PaymentProvider('gopay', 'GoPay', PaymentMethod.eWallet, 'GoPay'),
    PaymentProvider(
      'shopeepay',
      'ShopeePay',
      PaymentMethod.eWallet,
      'ShopeePay',
    ),
    PaymentProvider('dana', 'DANA', PaymentMethod.eWallet, 'DANA'),
    PaymentProvider('ovo', 'OVO', PaymentMethod.eWallet, 'OVO'),
    PaymentProvider('linkaja', 'LinkAja', PaymentMethod.eWallet, 'LinkAja'),
    PaymentProvider('bca', 'BCA', PaymentMethod.bankTransfer, 'BCA mobile'),
    PaymentProvider('bri', 'BRI', PaymentMethod.bankTransfer, 'BRImo'),
    PaymentProvider('bni', 'BNI', PaymentMethod.bankTransfer, 'BNI Mobile'),
    PaymentProvider(
      'mandiri',
      'Mandiri',
      PaymentMethod.bankTransfer,
      "Livin' by Mandiri",
    ),
    PaymentProvider('jago', 'Bank Jago', PaymentMethod.bankTransfer, 'Jago'),
    PaymentProvider('bsi', 'BSI', PaymentMethod.bankTransfer, 'BSI Mobile'),
    PaymentProvider('blu', 'blu', PaymentMethod.bankTransfer, 'blu by BCA'),
    PaymentProvider(
      'seabank',
      'SeaBank',
      PaymentMethod.bankTransfer,
      'SeaBank',
    ),
    PaymentProvider('jenius', 'Jenius', PaymentMethod.bankTransfer, 'Jenius'),
  ];

  /// Empat e-wallet pertama dan lima bank pertama tampil sebagai lingkaran
  /// logo; sisanya lewat "Lainnya".
  static List<PaymentProvider> shown(PaymentMethod method) {
    final of = all.where((p) => p.method == method).toList();
    // Urutan di lingkaran logo: Bank Jago, BRI, BCA, BNI, Mandiri.
    const bankOrder = ['jago', 'bri', 'bca', 'bni', 'mandiri'];
    return switch (method) {
      PaymentMethod.eWallet => of.take(4).toList(),
      PaymentMethod.bankTransfer =>
        [for (final key in bankOrder) byKey(key)!],
      _ => const [],
    };
  }

  /// Berkas logo pribadi (tidak ikut repo publik). Penyedia tanpa logo, atau
  /// bila berkasnya tidak ada, memakai huruf awal.
  String? get logoAsset => switch (key) {
    'jago' => 'assets/dune/pribadi/logo-bank-jago.webp',
    'gopay' ||
    'shopeepay' ||
    'dana' ||
    'ovo' ||
    'bca' ||
    'bri' ||
    'bni' ||
    'mandiri' => 'assets/dune/pribadi/logo-$key.webp',
    _ => null,
  };

  static PaymentProvider? byKey(String? key) {
    if (key == null) return null;
    for (final provider in all) {
      if (provider.key == key) return provider;
    }
    return null;
  }

  /// Dari nama sumber notifikasi, mis. `BRImo` menjadi `bri`.
  static PaymentProvider? fromSource(String? source) {
    if (source == null) return null;
    for (final provider in all) {
      if (provider.source == source) return provider;
    }
    return null;
  }

  /// Nama untuk tampilan. Kunci yang tidak dikenal dianggap nama ketikan
  /// sendiri dan dikembalikan apa adanya.
  static String label(String keyOrName) => byKey(keyOrName)?.name ?? keyOrName;
}

/// Metode dan penyedia yang diturunkan dari sumber draf notifikasi. Metode
/// yang sudah tercatat di draf menang bila ada.
({PaymentMethod? method, String? provider}) paymentFromSource(
  String source, {
  PaymentMethod? method,
}) {
  final provider = PaymentProvider.fromSource(source);
  return (method: method ?? provider?.method, provider: provider?.key);
}

/// Teks untuk satu kelompok pembayaran: `GoPay`, `QRIS`, `Tunai`, atau
/// `Tidak diisi`. Bahasa Inggris lewat `.tr` dilakukan di lapisan tampilan.
String paymentLabel(PaymentMethod? method, String? provider) {
  if (provider != null && provider.trim().isNotEmpty) {
    return PaymentProvider.label(provider);
  }
  return switch (method) {
    null => 'Tidak diisi',
    PaymentMethod.cash => 'Tunai',
    PaymentMethod.eWallet => 'E-wallet',
    PaymentMethod.qris => 'QRIS',
    PaymentMethod.bankTransfer => 'Transfer',
    PaymentMethod.debitCard => 'Kartu debit',
    PaymentMethod.creditCard => 'Kartu kredit',
    PaymentMethod.other => 'Lainnya',
  };
}
