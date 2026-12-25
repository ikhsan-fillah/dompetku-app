import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Baris yang digeser dua tahap (W14, gerak `geser2`), angka prototipe.
///
/// Geser kiri melewati [settle]: baris berhenti di [reveal] dengan tombol
/// hapus. Melewati [deleteAt], atau lebih dari [flingFrom] dengan lemparan di
/// atas [flingSpeed] px/detik: langsung dihapus. Geser kanan melewati [editAt]:
/// [onEdit] dipanggil dan baris kembali; mulai [resistAt] baris tertahan.
/// Lebar tombol mengikuti jari (jarak geser dikurangi [buttonGap]) dan memudar
/// masuk sampai [fadeIn]. Baris terbuka menutup saat baris lain digeser,
/// daftar digulir, atau area lain diketuk. Aksi yang sama tersedia sebagai aksi
/// pembaca layar.
class DuneSwipeRow extends StatefulWidget {
  const DuneSwipeRow({
    super.key,
    required this.child,
    required this.onDelete,
    this.onEdit,
    this.height = 70,
  });

  final Widget child;

  /// Menghapus baris. `false` berarti gagal: baris kembali ke tempatnya.
  /// Selain itu baris tetap tersingkir sampai daftar memuat ulang.
  final Future<bool> Function() onDelete;

  /// Null mematikan geser kanan.
  final VoidCallback? onEdit;

  /// Tinggi baris; tombol aksi 11 piksel lebih pendek dan di tengah.
  final double height;

  static const settle = 48.0;
  static const reveal = 84.0;
  static const deleteAt = 180.0;
  static const flingFrom = 60.0;
  static const flingSpeed = 1100.0;
  static const editAt = 90.0;
  static const resistAt = 110.0;
  static const buttonGap = 6.0;
  static const fadeIn = 30.0;

  @override
  State<DuneSwipeRow> createState() => _DuneSwipeRowState();
}

class _DuneSwipeRowState extends State<DuneSwipeRow>
    with SingleTickerProviderStateMixin {
  static _DuneSwipeRowState? _opened;

  late final AnimationController _x = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() {}));
  int _stage = 0;

  /// Status terbuka disimpan sendiri, bukan ditebak dari posisi: selagi pegas
  /// masih berjalan ketukan sudah berarti "tutup", bukan "buka rincian".
  bool _isOpen = false;
  bool _gone = false;
  bool _dragging = false;
  ValueNotifier<bool>? _scrolling;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Gulir tegak daftar menutup baris yang terbuka.
    final next = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (!identical(next, _scrolling)) {
      _scrolling?.removeListener(_onScroll);
      _scrolling = next?..addListener(_onScroll);
    }
  }

  void _onScroll() {
    if (!(_scrolling?.value ?? false) || _x.value == 0 || _dragging) return;
    // Gulir bisa mulai di tengah tata letak (daftar memendek); saat itu
    // setState belum boleh.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => close());
    } else {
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

  void close([double velocity = 0]) {
    if (_gone || !mounted) return;
    if (_opened == this) _opened = null;
    if (_isOpen) setState(() => _isOpen = false);
    _springTo(0, velocity);
  }

  void _open([double velocity = 0]) {
    if (_opened != this) _opened?.close();
    _opened = this;
    if (!_isOpen) setState(() => _isOpen = true);
    _springTo(-DuneSwipeRow.reveal, velocity);
  }

  /// Sentuhan menghentikan pegas supaya baris tidak berebut dengan jari.
  void _touch(PointerDownEvent _) {
    if (!_gone) _x.stop();
  }

  /// Jari diangkat tanpa menggeser: lanjutkan ke posisi diam semula.
  void _release(PointerEvent _) {
    if (_gone || _dragging) return;
    final rest = _isOpen ? -DuneSwipeRow.reveal : 0.0;
    if (_x.value != rest && !_x.isAnimating) _springTo(rest);
  }

  void _start(DragStartDetails details) {
    if (_gone) return;
    _dragging = true;
    _x.stop();
    // Baris lain yang terbuka menutup begitu jari mulai menggeser baris ini.
    if (_opened != this) _opened?.close();
  }

  void _update(DragUpdateDetails details) {
    if (_gone) return;
    final dx = details.delta.dx;
    var next = _x.value + dx;
    if (widget.onEdit == null && next > 0) next = 0;
    // Tahanan lembut: bagian gerak melewati resistAt ditempuh sepertiganya.
    if (next > DuneSwipeRow.resistAt && dx > 0) {
      final free = math.max(0.0, DuneSwipeRow.resistAt - _x.value);
      next = _x.value + free + (dx - free) * 0.35;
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

  /// Gestur dibatalkan: berhenti di posisi diam terdekat, tanpa memicu hapus
  /// atau ubah.
  void _cancel() {
    if (!_dragging) return;
    _dragging = false;
    if (_gone) return;
    _stage = 0;
    _x.value <= -DuneSwipeRow.settle ? _open() : close();
  }

  void _end(DragEndDetails details) {
    _dragging = false;
    if (_gone) return;
    final v = details.velocity.pixelsPerSecond.dx;
    final x = _x.value;
    _stage = 0;
    if (x < -DuneSwipeRow.deleteAt ||
        (x < -DuneSwipeRow.flingFrom && v < -DuneSwipeRow.flingSpeed)) {
      _delete(v);
    } else if (x < -DuneSwipeRow.settle) {
      _open(v);
    } else if (x > DuneSwipeRow.editAt && widget.onEdit != null) {
      close(v);
      widget.onEdit!();
    } else {
      close(v);
    }
  }

  Future<void> _delete([double velocity = 0]) async {
    if (_gone) return;
    _gone = true;
    _isOpen = false;
    if (_opened == this) _opened = null;
    AppHaptics.lift();
    final width = context.size?.width ?? 390;
    _springTo(-width, velocity);
    var deleted = false;
    try {
      deleted = await widget.onDelete();
    } finally {
      // Hanya kegagalan yang mengembalikan baris; bila berhasil, baris hilang
      // saat daftar memuat ulang (Urungkan membuat baris baru).
      if (!deleted && mounted) {
        _gone = false;
        _springTo(0);
      }
    }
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
    final distance = x.abs();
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
        child: Opacity(
          opacity: (distance / DuneSwipeRow.fadeIn).clamp(0.0, 1.0),
          child: Container(
            width: math.max(0.0, distance - DuneSwipeRow.buttonGap),
            height: buttonHeight,
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 24, color: const Color(0xFFFFE9DD)),
          ),
        ),
      ),
    );
    return TapRegion(
      onTapOutside: _isOpen ? (_) => close() : null,
      child: Semantics(
        customSemanticsActions: {
          if (widget.onEdit != null)
            CustomSemanticsAction(label: 'Ubah'.tr): widget.onEdit!,
          CustomSemanticsAction(label: 'Hapus'.tr): _delete,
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
              // Berkunci: tombol di atasnya muncul dan hilang di tengah geser,
              // dan tanpa kunci elemen lapisan ini ikut diganti sehingga
              // gestur yang sedang berjalan terputus.
              Positioned.fill(
                key: const ValueKey('swipe-layer'),
                child: Transform.translate(
                  offset: Offset(x, 0),
                  child: Listener(
                    onPointerDown: _touch,
                    onPointerUp: _release,
                    onPointerCancel: _release,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: _start,
                      onHorizontalDragUpdate: _update,
                      onHorizontalDragEnd: _end,
                      onHorizontalDragCancel: _cancel,
                      onTap: _isOpen ? close : null,
                      child: IgnorePointer(
                        ignoring: _isOpen,
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
