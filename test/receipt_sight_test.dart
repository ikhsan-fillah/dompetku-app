import 'package:dompetku_app/features/receipt/services/receipt_sight.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const image = Size(720, 1280);
  const full = Rect.fromLTWH(100, 200, 520, 800);
  final t0 = DateTime(2026, 12, 24, 10);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('banyak teks, mengisi gambar, diam: jelas setelah 1,2 detik', () {
    final d = ReceiptSightDetector();
    expect(
      d.update(lines: 12, box: full, image: image, at: at(0)),
      ReceiptSight.searching,
    );
    expect(
      d.update(lines: 12, box: full, image: image, at: at(700)),
      ReceiptSight.searching,
    );
    expect(d.progress(at(700)), closeTo(700 / 1200, 0.01));
    expect(
      d.update(lines: 13, box: full, image: image, at: at(1400)),
      ReceiptSight.steady,
    );
    expect(d.progress(at(1400)), 1);
  });

  test('teks terlalu sedikit tidak pernah jelas', () {
    final d = ReceiptSightDetector();
    for (var i = 0; i < 6; i++) {
      expect(
        d.update(lines: 3, box: full, image: image, at: at(i * 700)),
        ReceiptSight.searching,
      );
    }
  });

  test('teks kecil di sudut gambar tidak dihitung', () {
    final d = ReceiptSightDetector();
    const corner = Rect.fromLTWH(0, 0, 120, 120);
    for (var i = 0; i < 4; i++) {
      expect(
        d.update(lines: 20, box: corner, image: image, at: at(i * 700)),
        ReceiptSight.searching,
      );
    }
  });

  test('kamera bergeser mengulang hitungan', () {
    final d = ReceiptSightDetector();
    d.update(lines: 12, box: full, image: image, at: at(0));
    d.update(lines: 12, box: full, image: image, at: at(700));
    // Geser jauh: rangkaian baru dari bingkai ini.
    final moved = full.shift(const Offset(120, 150));
    expect(
      d.update(lines: 12, box: moved, image: image, at: at(1400)),
      ReceiptSight.searching,
    );
    expect(
      d.update(lines: 12, box: moved, image: image, at: at(2100)),
      ReceiptSight.searching,
    );
    expect(
      d.update(lines: 12, box: moved, image: image, at: at(2700)),
      ReceiptSight.steady,
    );
  });

  test('teks hilang di tengah jalan mengosongkan hitungan', () {
    final d = ReceiptSightDetector();
    d.update(lines: 12, box: full, image: image, at: at(0));
    d.update(lines: 12, box: full, image: image, at: at(700));
    d.update(lines: 0, box: null, image: image, at: at(1400));
    expect(d.progress(at(1400)), 0);
    expect(
      d.update(lines: 12, box: full, image: image, at: at(2100)),
      ReceiptSight.searching,
    );
  });
}
