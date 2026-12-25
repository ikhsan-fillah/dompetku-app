import 'dart:async';
import 'dart:math' as math;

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
  bool _dragging = false;

  ValueNotifier<bool>? _scrolling;

  bool get _open => _x.value <= -DuneSwipeRow.reveal + 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Gulir tegak daftar menutup baris yang terbuka, supaya tombol hapus tidak
    // tertinggal terbuka di baris yang sudah bergeser jauh.
    final next = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (!identical(next, _scrolling)) {
      _scrolling?.removeListener(_onScroll);
      _scrolling = next?..addListener(_onScroll);
    }
  }

  void _onScroll() {
    if ((_scrolling?.value ?? false) && _x.value != 0 && !_gone && !_dragging) {
      if (_opened == this) _opened = null;
      close();
    }
  }

  @override
  void dispose() {
    _scrolling?.removeListener(_onScroll);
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

  void _start(DragStartDetails details) {
    if (_gone) return;
    _dragging = true;
    _x.stop();
    // Baris lain yang terbuka menutup begitu jari mulai menggeser baris ini.
    if (_opened != null && _opened != this) _opened!.close();
  }

  void _update(DragUpdateDetails details) {
    if (_gone) return;
    var next = _x.value + details.delta.dx;
    if (widget.onEdit == null && next > 0) next = 0;
    // Tahanan lembut di ujung kanan: bagian gerak melewati ambang ubah
    // ditempuh baris hanya sepertiganya.
    if (next > DuneSwipeRow.editAt) {
      final dx = details.delta.dx;
      final free = math.max(0.0, DuneSwipeRow.editAt - _x.value);
      next = dx > free ? _x.value + free + (dx - free) * 0.35 : _x.value + dx;
    }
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

  /// Gestur dibatalkan (mis. induk merebut gulir): berhenti di posisi diam
  /// terdekat, tanpa memicu hapus atau ubah.
  void _cancel() {
    _dragging = false;
    if (_gone) return;
    _stage = 0;
    if (_x.value <= -DuneSwipeRow.settle) {
      _opened?.close();
      _opened = this;
      _springTo(-DuneSwipeRow.reveal);
    } else {
      if (_opened == this) _opened = null;
      _springTo(0);
    }
  }

  void _end(DragEndDetails details) {
    _dragging = false;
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
                key: const ValueKey('swipe-delete'),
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
                key: const ValueKey('swipe-edit'),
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
            // Lapisan geser ikut bergeser bersama baris, sehingga tombol yang
            // tersingkap di baliknya tetap menerima ketukan.
            // Berkunci: tombol di atasnya muncul dan hilang di tengah geser,
            // dan tanpa kunci elemen lapisan ini ikut diganti sehingga gestur
            // yang sedang berjalan terputus setelah gerakan pertama.
            Positioned.fill(
              key: const ValueKey('swipe-layer'),
              child: Transform.translate(
                offset: Offset(x, 0),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: _start,
                  onHorizontalDragUpdate: _update,
                  onHorizontalDragEnd: _end,
                  onHorizontalDragCancel: _cancel,
                  onTap: _open ? close : null,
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
