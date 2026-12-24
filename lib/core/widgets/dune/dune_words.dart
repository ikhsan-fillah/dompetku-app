import 'package:flutter/material.dart';

/// Kalimat yang muncul kata demi kata, sekali saat pertama terlihat (W08).
///
/// Susunan baris sudah final sejak awal karena yang berubah hanya
/// keburaman tiap kata; pembaca layar menerima kalimat utuh. Dengan
/// "kurangi gerak" kalimat langsung tampil utuh sebagai satu [Text].
class DuneWords extends StatefulWidget {
  const DuneWords(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.perWord = const Duration(milliseconds: 42),
    this.delay = Duration.zero,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  /// Jeda antar kata.
  final Duration perWord;

  /// Tunggu dulu sebelum kata pertama.
  final Duration delay;

  @override
  State<DuneWords> createState() => _DuneWordsState();
}

class _DuneWordsState extends State<DuneWords>
    with SingleTickerProviderStateMixin {
  static const _fade = 320;

  late final AnimationController _controller = AnimationController(vsync: this);
  late List<String> _words = _split(widget.text);
  bool _started = false;

  static List<String> _split(String text) =>
      text.split(' ').where((w) => w.isNotEmpty).toList();

  Duration get _total => Duration(
    milliseconds:
        widget.delay.inMilliseconds +
        widget.perWord.inMilliseconds * _words.length +
        _fade,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
      return;
    }
    _controller.duration = _total;
    _controller.forward();
  }

  @override
  void didUpdateWidget(DuneWords old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      // Kalimat baru tampil utuh; hanya kemunculan pertama yang beranimasi.
      _words = _split(widget.text);
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _alpha(int index) {
    final total = _total.inMilliseconds;
    final start =
        widget.delay.inMilliseconds + widget.perWord.inMilliseconds * index;
    final now = _controller.value * total;
    return Curves.easeOut.transform(((now - start) / _fade).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style.color ?? const Color(0xFFFFFFFF);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (_controller.value >= 1) {
          return Text(
            widget.text,
            style: widget.style,
            textAlign: widget.textAlign,
          );
        }
        return Semantics(
          label: widget.text,
          child: ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                children: [
                  for (var i = 0; i < _words.length; i++)
                    TextSpan(
                      text: i == _words.length - 1
                          ? _words[i]
                          : '${_words[i]} ',
                      style: TextStyle(
                        color: base.withValues(alpha: base.a * _alpha(i)),
                      ),
                    ),
                ],
              ),
              style: widget.style,
              textAlign: widget.textAlign,
            ),
          ),
        );
      },
    );
  }
}
