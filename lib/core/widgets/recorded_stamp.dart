import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_text.dart';
import '../utils/haptics.dart';
import '../utils/new_item_signal.dart';

/// Memberi cap "Tercatat" sekali pada baris transaksi yang baru dibuat.
/// Untuk baris lain widget ini hanya meneruskan [child]; ukuran baris tidak
/// berubah karena cap digambar di atasnya.
class RecordedStamp extends StatefulWidget {
  const RecordedStamp({
    super.key,
    required this.transactionId,
    required this.color,
    required this.child,
    this.startDelay = const Duration(milliseconds: 350),
  });

  final int transactionId;
  final Color color;
  final Widget child;

  /// Jeda agar lembar catat selesai menutup sebelum cap jatuh.
  final Duration startDelay;

  static const Duration total = Duration(milliseconds: 1700);

  @override
  State<RecordedStamp> createState() => _RecordedStampState();
}

class _RecordedStampState extends State<RecordedStamp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: RecordedStamp.total,
  );
  Timer? _timer;
  bool _active = false;

  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Baris di tab yang tersembunyi tidak boleh mengambil cap milik halaman
    // yang sedang dilihat.
    if (_checked || !TickerMode.valuesOf(context).enabled) return;
    _checked = true;
    if (NewItemSignal.takeTransaction(widget.transactionId)) {
      _active = true;
      _timer = Timer(widget.startDelay, _play);
    }
  }

  void _play() {
    if (!mounted) return;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      setState(() => _active = false);
      return;
    }
    AppHaptics.success();
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _active = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    if (!_active) return widget.child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final t = _c.value;
                  final drop = Curves.easeIn.transform(_seg(t, 0, 0.11));
                  final scale = 2.3 - 1.3 * drop;
                  final opacity = (_seg(t, 0, 0.06) * (1 - _seg(t, 0.7, 1)))
                      .clamp(0.0, 1.0);
                  if (_c.isDismissed) return const SizedBox.shrink();
                  return Opacity(
                    opacity: opacity,
                    child: Transform.rotate(
                      angle: -9 * math.pi / 180,
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: widget.color, width: 1.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Tercatat'.tr.toUpperCase(),
                            style: AppText.monoLabel(color: widget.color),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
