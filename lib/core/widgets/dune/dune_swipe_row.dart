import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Baris yang digeser dua tahap (W14, gerak `geser2`).
///
/// Geser kiri melewati 48 piksel: tombol hapus menetap (lebar 94, baris
/// bergeser 100). Melewati 180 piksel atau dilempar cepat: langsung dihapus.
/// Geser kanan melewati 90: [onEdit] dipanggil dan baris kembali. Getar
/// sedang di tiap ambang. Aksi yang sama tersedia sebagai aksi pembaca layar.
class DuneSwipeRow extends StatefulWidget {
  const DuneSwipeRow({
    super.key,
    required this.child,
    required this.onDelete,
    this.onEdit,
    this.height = 70,
  });

  final Widget child;
  final VoidCallback onDelete;

  /// Null mematikan geser kanan.
  final VoidCallback? onEdit;

  /// Tinggi baris; tombol aksi 11 piksel lebih pendek dan di tengah.
  final double height;

  static const settle = 48.0;
  static const reveal = 100.0;
  static const deleteAt = 180.0;
  static const editAt = 90.0;
  static const buttonWidth = 94.0;

  @override
  State<DuneSwipeRow> createState() => _DuneSwipeRowState();
}

class _DuneSwipeRowState extends State<DuneSwipeRow>
    with SingleTickerProviderStateMixin {
  static _DuneSwipeRowState? _opened;

  late final AnimationController _x = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() {}));
  int _stage = 0;
  bool _gone = false;

  bool get _open => _x.value <= -DuneSwipeRow.reveal + 1;

  @override
  void dispose() {
    if (_opened == this) _opened = null;
    _x.dispose();
    super.dispose();
  }

  void _springTo(double target, [double velocity = 0]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = target;
      return;
    }
    _x.animateWith(
      SpringSimulation(DuneSprings.lentur, _x.value, target, velocity),
    );
  }

  void close() => _springTo(0);

  void _update(DragUpdateDetails details) {
    if (_gone) return;
    var next = _x.value + details.delta.dx;
    if (widget.onEdit == null && next > 0) next = 0;
    // Tahanan lembut di ujung.
    if (next > DuneSwipeRow.editAt) next = _x.value + details.delta.dx * 0.35;
    _x.value = next;
    final stage = next <= -DuneSwipeRow.deleteAt
        ? 2
        : next <= -DuneSwipeRow.settle
        ? 1
        : next >= DuneSwipeRow.editAt
        ? -1
        : 0;
    if (stage != _stage) {
      _stage = stage;
      if (stage != 0) AppHaptics.press();
    }
  }

  void _end(DragEndDetails details) {
    if (_gone) return;
    final v = details.velocity.pixelsPerSecond.dx;
    final x = _x.value;
    _stage = 0;
    if (x <= -DuneSwipeRow.deleteAt ||
        (v < -2200 && x < -DuneSwipeRow.settle)) {
      _delete(v);
    } else if (x <= -DuneSwipeRow.settle) {
      _opened?.close();
      _opened = this;
      _springTo(-DuneSwipeRow.reveal, v);
    } else if (x >= DuneSwipeRow.editAt && widget.onEdit != null) {
      _springTo(0, v);
      widget.onEdit!();
    } else {
      if (_opened == this) _opened = null;
      _springTo(0, v);
    }
  }

  void _delete([double velocity = 0]) {
    if (_gone) return;
    _gone = true;
    AppHaptics.lift();
    final width = context.size?.width ?? 390;
    _springTo(-width, velocity);
    widget.onDelete();
    // Bila hapusnya gagal, baris yang masih ada kembali ke tempatnya.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        _gone = false;
        _springTo(0);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final x = _x.value;
    final h = widget.height;
    final buttonHeight = h - 11;
    final deep = HSLColor.fromColor(tokens.danger).withLightness(0.3).toColor();
    final edit = HSLColor.fromColor(
      tokens.accent,
    ).withLightness(tokens.isDay ? 0.34 : 0.3).toColor();
    Widget button({
      required Color color,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: DuneSwipeRow.buttonWidth,
          height: buttonHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Icon(icon, size: 24, color: const Color(0xFFFFE9DD)),
        ),
      ),
    );
    return Semantics(
      customSemanticsActions: {
        if (widget.onEdit != null)
          CustomSemanticsAction(label: 'Ubah'.tr): widget.onEdit!,
        CustomSemanticsAction(label: 'Hapus'.tr): widget.onDelete,
      },
      child: SizedBox(
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (x < 0)
              Positioned(
                right: 0,
                top: 5.5,
                child: button(
                  color: deep,
                  icon: DuneIcons.hapus,
                  label: 'Hapus'.tr,
                  onTap: _delete,
                ),
              ),
            if (x > 0 && widget.onEdit != null)
              Positioned(
                left: 0,
                top: 5.5,
                child: button(
                  color: edit,
                  icon: DuneIcons.ubah,
                  label: 'Ubah'.tr,
                  onTap: () {
                    close();
                    widget.onEdit!();
                  },
                ),
              ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: _update,
                onHorizontalDragEnd: _end,
                onTap: _open ? close : null,
                child: Transform.translate(
                  offset: Offset(x, 0),
                  child: IgnorePointer(ignoring: _open, child: widget.child),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
