import 'package:flutter/material.dart';

import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_surface.dart';

/// Satu kolom roda angka 3D (W06 `roda`): daftar yang berputar di sekitar
/// sumbu datar, berhenti tepat di satu angka, dengan satu klik tiap angka.
/// Tetap bisa diputar dengan jari bila gerak dikurangi; hanya miringnya yang
/// diratakan.
class DuneWheel extends StatefulWidget {
  const DuneWheel({
    super.key,
    required this.count,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.format,
    this.width = 72,
    this.height = 176,
    this.itemExtent = 44,
  });

  /// Jumlah angka: nilainya 0 sampai [count] - 1.
  final int count;
  final int value;
  final ValueChanged<int> onChanged;
  final String semanticLabel;

  /// Tulisan satu angka; bawaannya dua digit (07).
  final String Function(int value)? format;
  final double width;
  final double height;
  final double itemExtent;

  @override
  State<DuneWheel> createState() => _DuneWheelState();
}

class _DuneWheelState extends State<DuneWheel> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.value);

  @override
  void didUpdateWidget(DuneWheel old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value &&
        _controller.hasClients &&
        _controller.selectedItem != widget.value) {
      _controller.jumpToItem(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _label(int value) =>
      widget.format?.call(value) ?? value.toString().padLeft(2, '0');

  void _step(int direction) {
    final next = (widget.value + direction).clamp(0, widget.count - 1);
    if (next == widget.value) return;
    AppHaptics.tick();
    widget.onChanged(next);
    _controller.animateToItem(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: widget.semanticLabel,
      value: _label(widget.value),
      increasedValue: _label((widget.value + 1).clamp(0, widget.count - 1)),
      decreasedValue: _label((widget.value - 1).clamp(0, widget.count - 1)),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: ExcludeSemantics(
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00000000),
                Color(0xFF000000),
                Color(0xFF000000),
                Color(0x00000000),
              ],
              stops: [0, 0.3, 0.7, 1],
            ).createShader(rect),
            child: ListWheelScrollView.useDelegate(
              controller: _controller,
              itemExtent: widget.itemExtent,
              perspective: reduce ? 0.0001 : 0.004,
              diameterRatio: 1.9,
              squeeze: 1.1,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: (i) {
                if (i == widget.value) return;
                AppHaptics.tick();
                widget.onChanged(i);
              },
              childDelegate: ListWheelChildBuilderDelegate(
                childCount: widget.count,
                builder: (context, i) {
                  final selected = i == widget.value;
                  return Center(
                    child: Text(
                      _label(i),
                      style: DuneText.amount(
                        context,
                        size: selected ? 30 : 24,
                        color: selected ? tokens.text : tokens.textMuted,
                      ).copyWith(letterSpacing: 0),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dua roda, jam dan menit, dengan pita kaca di barisan yang terpilih (W06
/// roda jam). Menggantikan pemilih jam bawaan di tampilan Dune.
class DuneTimeWheel extends StatelessWidget {
  const DuneTimeWheel({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    required this.hourLabel,
    required this.minuteLabel,
    this.minuteStep = 1,
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final String hourLabel;
  final String minuteLabel;

  /// Kelipatan menit yang tampil (1, 5, 15...).
  final int minuteStep;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final minutes = 60 ~/ minuteStep;
    return SizedBox(
      height: 176,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 28),
              child: DuneThinGlass(
                radius: 999,
                shadow: false,
                child: SizedBox(height: 44, width: double.infinity),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DuneWheel(
                count: 24,
                value: hour,
                semanticLabel: hourLabel,
                onChanged: (v) => onChanged(v, minute),
              ),
              Text(
                ':',
                style: DuneText.amount(context, size: 30, color: tokens.text),
              ),
              DuneWheel(
                count: minutes,
                value: (minute ~/ minuteStep).clamp(0, minutes - 1),
                semanticLabel: minuteLabel,
                format: (v) => (v * minuteStep).toString().padLeft(2, '0'),
                onChanged: (v) => onChanged(hour, v * minuteStep),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
