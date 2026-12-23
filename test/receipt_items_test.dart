import 'package:dompetku_app/features/receipt/services/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const _sample = '''
INDOMARET
Kukusan, Depok
18/12/2026 19:42
Indomie goreng x4 12.400
Susu UHT 1L 19.900
Roti tawar 15.500
Sabun cuci piring 16.400
TOTAL 64.200
TUNAI 100.000
KEMBALI 35.800
PPN 10% 5.836
''';

void main() {
  const parser = ReceiptParser();

  test('struk contoh terbaca 4 barang dan cocok dengan total 64200', () {
    final receipt = parser.parse(_sample);
    expect(receipt.total, 64200);
    expect(receipt.items.map((i) => i.name), [
      'Indomie goreng x4',
      'Susu UHT 1L',
      'Roti tawar',
      'Sabun cuci piring',
    ]);
    expect(receipt.items.map((i) => i.amount), [12400, 19900, 15500, 16400]);
    expect(receipt.itemsMatchTotal, isTrue);
  });

  test('TUNAI, KEMBALI, PPN, dan diskon bukan barang', () {
    final receipt = parser.parse('''
TOKO ABC
Teh botol 5.000
Biskuit 8.000
DISKON 1.000
TOTAL 12.000
TUNAI 20.000
KEMBALI 8.000
PPN 11% 1.320
''');
    expect(receipt.items.map((i) => i.name), ['Teh botol', 'Biskuit']);
    expect(receipt.items.any((i) => i.name.contains('TUNAI')), isFalse);
  });

  test('total tidak cocok membuat itemsMatchTotal salah', () {
    final receipt = parser.parse(
      _sample.replaceFirst('TOTAL 64.200', 'TOTAL 70.000'),
    );
    expect(receipt.items, hasLength(4));
    expect(receipt.total, 70000);
    expect(receipt.itemsMatchTotal, isFalse);
  });

  test('nama dan harga di baris terpisah digabung', () {
    final receipt = parser.parse('''
WARUNG MAKAN
Nasi ayam bakar
25.000
Es teh manis
5.000
TOTAL 30.000
''');
    expect(receipt.items.map((i) => i.amount), [25000, 5000]);
    expect(receipt.itemsMatchTotal, isTrue);
  });

  test('tanpa barang atau tanpa total tidak pernah cocok', () {
    expect(parser.parse('TOTAL 5.000').itemsMatchTotal, isFalse);
    expect(parser.parse('TOKO\nKopi 5.000').itemsMatchTotal, isFalse);
    expect(parser.parse('').items, isEmpty);
  });

  test('alamat dan tanggal bukan barang', () {
    final receipt = parser.parse('''
TOKO
Jl. Margonda Raya 100
Telp 0211234567
18 Des 2026 19.42
Kopi susu 18.000
TOTAL 18.000
''');
    expect(receipt.items.map((i) => i.name), ['Kopi susu']);
  });
}
