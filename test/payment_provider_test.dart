import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/constant/payment_provider.dart';
import 'package:dompetku_app/features/autodetect/services/notification_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'setiap sumber dari NotificationParser punya pasangan di fromSource',
    () {
      const parser = NotificationParser();
      const apps = {
        'id.co.bca.mobile': 'BCA mobile',
        'com.gojek.gopay': 'GoPay',
        'com.gojek.app': 'GoPay',
        'com.shopee.id': 'ShopeePay',
        'id.dana': 'DANA',
        'id.co.bri.brimo': 'BRImo',
        'com.jago.digitalBanking': 'Jago',
        'ovo.id': 'OVO',
        'com.telkom.mwallet': 'LinkAja',
        'id.bmri.livin': "Livin' by Mandiri",
        'src.com.bni': 'BNI Mobile',
        'com.bsm.activity2': 'BSI Mobile',
        'com.bcadigital.blu': 'blu by BCA',
        'id.co.bankbkemobile.digitalbank': 'SeaBank',
        'com.btpn.dc': 'Jenius',
      };
      for (final entry in apps.entries) {
        final parsed = parser.parse(
          entry.key,
          'Pembayaran berhasil Rp 15.000 ke Warung Kopi',
        );
        expect(parsed, isNotNull, reason: entry.key);
        expect(parsed!.source, entry.value, reason: entry.key);
        expect(
          PaymentProvider.fromSource(parsed.source),
          isNotNull,
          reason: parsed.source,
        );
      }
      expect(PaymentProvider.fromSource('BRImo')!.key, 'bri');
      expect(PaymentProvider.fromSource('Manual'), isNull);
      expect(PaymentProvider.fromSource(null), isNull);
    },
  );

  test('lingkaran logo: 4 e-wallet dan 5 bank pertama', () {
    expect(PaymentProvider.shown(PaymentMethod.eWallet).map((p) => p.key), [
      'gopay',
      'shopeepay',
      'dana',
      'ovo',
    ]);
    expect(
      PaymentProvider.shown(PaymentMethod.bankTransfer).map((p) => p.key),
      ['jago', 'bri', 'bca', 'bni', 'mandiri'],
    );
    expect(PaymentProvider.shown(PaymentMethod.qris), isEmpty);
  });

  test('nama ketikan sendiri dikembalikan apa adanya', () {
    expect(PaymentProvider.label('gopay'), 'GoPay');
    expect(PaymentProvider.label('Bank Kampus'), 'Bank Kampus');
    expect(paymentLabel(PaymentMethod.eWallet, 'gopay'), 'GoPay');
    expect(paymentLabel(PaymentMethod.qris, null), 'QRIS');
    expect(paymentLabel(null, null), 'Tidak diisi');
    expect(paymentLabel(PaymentMethod.creditCard, null), 'Kartu kredit');
  });

  test('paymentFromSource: metode draf menang, penyedia dari sumber', () {
    final gopay = paymentFromSource('GoPay');
    expect(gopay.method, PaymentMethod.eWallet);
    expect(gopay.provider, 'gopay');
    final kept = paymentFromSource('GoPay', method: PaymentMethod.qris);
    expect(kept.method, PaymentMethod.qris);
    final manual = paymentFromSource('Manual');
    expect(manual.method, isNull);
    expect(manual.provider, isNull);
  });
}
