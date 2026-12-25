import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';

/// Tulisan yang berubah huruf demi huruf saat artinya berganti (W04 `morf`),
/// misalnya "Isi jumlah dulu" menjadi "Simpan transaksi".
///
/// Huruf yang sama pindah tempat, huruf baru naik dan muncul, huruf lama
/// memudar. Lebar ikut berpindah dengan pegas halus. Saat diam yang tampil
/// satu [Text] biasa; selama peralihan [Text] tujuan tetap ada di bawahnya
/// (tak terlihat) supaya pembaca layar dan pencari widget langsung menemukan
/// tulisan baru. Dengan "kurangi gerak" tulisan langsung berganti.
class DuneMorphText extends StatefulWidget {
  const DuneMorphText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.center,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  /// Batas baris saat diam; null berarti boleh membungkus. Selama peralihan
  /// tulisan selalu satu baris.
  final int? maxLines;

  @override
  State<DuneMorphText> createState() => _DuneMorphTextState();
}

class _Glyph {
  _Glyph(this.char, this.from, this.to, {required this.isNew});

  final String char;

  /// Letak x awal; null untuk huruf yang baru muncul.
  final double? from;
  final double to;
  final bool isNew;
}

class _DuneMorphTextState extends State<DuneMorphText> {
  /// Tiap pergantian tulisan menaikkan angka ini; pegas bergerak dari n-1 ke n.
  int _step = 0;
  List<_Glyph> _glyphs = const [];
  List<_Glyph> _leaving = const [];
  double _fromWidth = 0;
  double _toWidth = 0;
  double _height = 0;

  TextPainter _painter(String text) => TextPainter(
    text: TextSpan(text: text, style: widget.style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();

  double _xOf(String text, int index) {
    if (index <= 0) return 0;
    return _painter(text.substring(0, index)).width;
  }

  @override
  void didUpdateWidget(DuneMorphText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _glyphs = const [];
      return;
    }
    final before = old.text;
    final after = widget.text;
    final used = <int>{};
    var cursor = 0;
    final glyphs = <_Glyph>[];
    for (var i = 0; i < after.length; i++) {
      final char = after[i];
      var found = -1;
      for (var q = cursor; q < before.length; q++) {
        if (!used.contains(q) && before[q] == char) {
          found = q;
          break;
        }
      }
      if (found >= 0 && char != ' ') {
        used.add(found);
        cursor = found + 1;
        glyphs.add(
          _Glyph(char, _xOf(before, found), _xOf(after, i), isNew: false),
        );
      } else {
        glyphs.add(_Glyph(char, null, _xOf(after, i), isNew: true));
      }
    }
    final leaving = <_Glyph>[
      for (var q = 0; q < before.length; q++)
        if (!used.contains(q) && before[q] != ' ')
          _Glyph(before[q], _xOf(before, q), _xOf(before, q), isNew: false),
    ];
    final fromPainter = _painter(before);
    final toPainter = _painter(after);
    setState(() {
      _step++;
      _glyphs = glyphs;
      _leaving = leaving;
      _fromWidth = fromPainter.width;
      _toWidth = toPainter.width;
      _height = toPainter.height;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plain = Text(
      widget.text,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: widget.textAlign,
      style: widget.style,
    );
    if (_glyphs.isEmpty) return plain;
    return DuneSpringBuilder(
      target: _step.toDouble(),
      initial: _step - 1.0,
      builder: (context, value, _) {
        final f = (value - (_step - 1)).clamp(0.0, 1.2);
        if (f >= 1 && (value - _step).abs() < 0.002) {
          // Selesai: kembali ke teks biasa pada bingkai berikutnya.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _glyphs.isNotEmpty) {
              setState(() {
                _glyphs = const [];
                _leaving = const [];
              });
            }
          });
        }
        final width = _fromWidth + (_toWidth - _fromWidth) * f;
        return Semantics(
          label: widget.text,
          excludeSemantics: true,
          child: SizedBox(
            width: width,
            height: _height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Tulisan tujuan, tak terlihat, supaya mudah ditemukan.
                Positioned(
                  left: 0,
                  top: 0,
                  child: Opacity(
                    opacity: 0,
                    child: Text(
                      widget.text,
                      maxLines: 1,
                      softWrap: false,
                      style: widget.style,
                    ),
                  ),
                ),
                for (final glyph in _leaving)
                  Positioned(
                    left: glyph.from,
                    top: 0,
                    child: Opacity(
                      opacity: (1 - f * 2.5).clamp(0.0, 1.0),
                      child: Text(
                        glyph.char,
                        maxLines: 1,
                        softWrap: false,
                        style: widget.style,
                      ),
                    ),
                  ),
                for (final (i, glyph) in _glyphs.indexed)
                  _glyphWidget(glyph, i, f),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _glyphWidget(_Glyph glyph, int index, double f) {
    final text = Text(
      glyph.char,
      maxLines: 1,
      softWrap: false,
      style: widget.style,
    );
    if (!glyph.isNew) {
      final x = glyph.from! + (glyph.to - glyph.from!) * f;
      return Positioned(left: x, top: 0, child: text);
    }
    // Huruf baru menyusul satu per satu, naik dari bawah sambil membesar.
    final delay = (index * 0.03).clamp(0.0, 0.5);
    final a = ((f - delay) / (1 - delay)).clamp(0.0, 1.0);
    return Positioned(
      left: glyph.to,
      top: (1 - a) * 9,
      child: Opacity(
        opacity: a,
        child: Transform.scale(scale: 0.6 + 0.4 * a, child: text),
      ),
    );
  }
}
