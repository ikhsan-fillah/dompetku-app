import 'dart:math' as math;
import 'dart:ui';

/// Hasil menimbang apa yang terlihat kamera.
enum ReceiptSight {
  /// Belum ada teks yang cukup banyak atau cukup diam.
  searching,

  /// Teks cukup banyak, mengisi bingkai, dan diam beberapa saat: struk
  /// terlihat jelas dan foto boleh diambil sendiri.
  steady,
}

/// Menimbang hasil pembacaan teks per bingkai kamera menjadi "struk terlihat
/// jelas". Ini heuristik, bukan pengenal struk: ia hanya memastikan ada
/// banyak baris teks yang mengisi sebagian besar gambar dan tidak bergeser
/// selama [steadyFor]. Murni Dart, tanpa kamera, supaya bisa diuji.
class ReceiptSightDetector {
  ReceiptSightDetector({
    this.minLines = 8,
    this.minCoverage = 0.22,
    this.maxShift = 0.05,
    this.maxLineChange = 0.35,
    this.steadyFor = const Duration(milliseconds: 1200),
  });

  /// Jumlah baris teks paling sedikit; struk belanja biasanya lebih banyak.
  final int minLines;

  /// Luas kotak teks (terhadap gambar) paling sedikit.
  final double minCoverage;

  /// Pergeseran pusat kotak teks antar bingkai yang masih dianggap diam,
  /// sebagai bagian dari diagonal gambar.
  final double maxShift;

  /// Perubahan jumlah baris yang masih dianggap sama, terhadap bingkai
  /// pertama dalam rangkaian.
  final double maxLineChange;

  /// Lama rangkaian bingkai yang memenuhi syarat sampai dianggap jelas.
  final Duration steadyFor;

  DateTime? _since;
  Offset? _lastCenter;
  int _firstLines = 0;
  ReceiptSight _sight = ReceiptSight.searching;

  ReceiptSight get sight => _sight;

  /// Kemajuan 0 sampai 1 menuju [ReceiptSight.steady], untuk cincin hitung
  /// mundur pada tombol rana.
  double progress(DateTime at) {
    final since = _since;
    if (since == null) return _sight == ReceiptSight.steady ? 1 : 0;
    return (at.difference(since).inMilliseconds / steadyFor.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  void reset() {
    _since = null;
    _lastCenter = null;
    _firstLines = 0;
    _sight = ReceiptSight.searching;
  }

  /// Memasukkan satu hasil baca: [lines] baris teks yang terbaca dalam
  /// kotak [box] pada gambar berukuran [image] (sama-sama tegak).
  ReceiptSight update({
    required int lines,
    required Rect? box,
    required Size image,
    required DateTime at,
  }) {
    final area = image.width * image.height;
    final ok =
        box != null &&
        area > 0 &&
        lines >= minLines &&
        box.width * box.height / area >= minCoverage;
    if (!ok) {
      reset();
      return _sight;
    }
    final center = box.center;
    final diagonal = math.sqrt(
      image.width * image.width + image.height * image.height,
    );
    final last = _lastCenter;
    final moved = last == null ? 0.0 : (center - last).distance / diagonal;
    final changed = _firstLines == 0
        ? 0.0
        : (lines - _firstLines).abs() / _firstLines;
    if (_since == null || moved > maxShift || changed > maxLineChange) {
      // Mulai rangkaian baru dari bingkai ini.
      _since = at;
      _firstLines = lines;
      _sight = ReceiptSight.searching;
    }
    _lastCenter = center;
    if (at.difference(_since!) >= steadyFor) _sight = ReceiptSight.steady;
    return _sight;
  }
}
