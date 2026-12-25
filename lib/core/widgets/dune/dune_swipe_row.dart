import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../utils/haptics.dart';
import 'dune_grow_confirm.dart';
import 'dune_sand.dart';

/// Baris yang digeser dua tahap (W14, gerak `geser2`), angka prototipe.
///
/// Geser kiri melewati [settle]: baris berhenti di [reveal] dengan tombol
/// hapus; mengetuknya meminta konfirmasi yang tumbuh dari tombol itu.
/// Melewati [deleteAt], atau lebih dari [flingFrom] dengan lemparan di atas
/// [flingSpeed] px/detik: langsung dihapus. Geser kanan melewati [editAt]:
/// [onEdit] dipanggil dan baris kembali; mulai [resistAt] baris tertahan
/// seperti karet, paling jauh [rubber] lagi. Melewati ambang, warna tombol
/// berubah, ikonnya melompat, dan ada satu getaran. Baris yang dihapus pecah
/// menjadi pasir lalu tingginya menutup. Baris terbuka menutup saat baris lain
/// digeser, daftar digulir, atau area lain diketuk. Aksi yang sama tersedia
/// sebagai aksi pembaca layar. Tanpa [onDelete] hanya geser kanan (ubah).
class DuneSwipeRow extends StatefulWidget {
  const DuneSwipeRow({
    super.key,
    required this.child,
    this.onDelete,
    this.confirmDelete,
    this.onEdit,
    this.height = 70,
    this.sandColor,
    this.confirmTitle,
  });

  final Widget child;

  /// Menghapus baris. `false` berarti gagal: baris kembali ke tempatnya.
  /// Selain itu baris tetap tersingkir sampai daftar memuat ulang. Null: baris
  /// tidak bisa dihapus, geser kiri diam.
  final Future<bool> Function()? onDelete;

  /// Pertanyaan sendiri untuk hapus yang tidak bisa diurungkan. Bila diisi,
  /// semua jalan hapus (tombol, geser penuh, lemparan, pembaca layar) bertanya
  /// dulu lewat ini, sebelum baris pecah.
  final Future<bool> Function()? confirmDelete;

  /// Null mematikan geser kanan.
  final VoidCallback? onEdit;

  /// Tinggi baris; null mengikuti tinggi [child]. Tombol aksi berjarak
  /// [buttonInset] dari atas dan bawah.
  final double? height;

  /// Warna kategori baris, ikut di butir pasirnya.
  final Color? sandColor;

  /// Judul konfirmasi saat tombol hapus diketuk, mis. "Hapus Kopi?".
  final String? confirmTitle;

  static const settle = 48.0;
  static const reveal = 84.0;
  static const deleteAt = 180.0;
  static const flingFrom = 60.0;
  static const flingSpeed = 1100.0;
  static const editAt = 90.0;
  static const resistAt = 110.0;
  static const rubber = 80.0;
  static const buttonGap = 6.0;
  static const buttonInset = 5.0;
  static const buttonRadius = 18.0;
  static const fadeIn = 30.0;

  static const deleteColor = Color(0xFF7E2E18);
  static const deleteArmedColor = Color(0xFFC2502E);
  static const editColor = Color(0xFF1F4C66);
  static const editArmedColor = Color(0xFF2F7FAE);

  /// Jeda butir pasir lepas sebelum tinggi baris menutup.
  static const sandTime = Duration(milliseconds: 340);

  @override
  State<DuneSwipeRow> createState() => _DuneSwipeRowState();
}

class _DuneSwipeRowState extends State<DuneSwipeRow>
    with TickerProviderStateMixin {
  static _DuneSwipeRowState? _opened;

  late final AnimationController _x = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() {}));

  /// Tinggi baris (1 = utuh) saat menutup sesudah dihapus.
  late final AnimationController _height = AnimationController.unbounded(
    vsync: this,
    value: 1,
  )..addListener(() => setState(() {}));

  late final AnimationController _sand = AnimationController(
    vsync: this,
    duration: DuneSwipeRow.sandTime,
  );

  final _deleteButton = GlobalKey();

  /// Posisi jari sebelum tahanan karet.
  double _raw = 0;

  /// Sudah melewati ambang pada geseran ini (getar sekali per lewat).
  bool _armed = false;

  /// Status terbuka disimpan sendiri, bukan ditebak dari posisi: selagi pegas
  /// masih berjalan ketukan sudah berarti "tutup", bukan "buka rincian".
  bool _isOpen = false;
  bool _gone = false;
  bool _dissolved = false;
  bool _confirming = false;
  bool _dragging = false;

  /// Sentuhan dibatalkan sistem (mis. gestur Android). Penggeser Flutter tetap
  /// memanggil akhir geser, jadi dicatat di sini supaya tidak menghapus.
  bool _cancelled = false;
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
    _height.dispose();
    _sand.dispose();
    super.dispose();
  }

  void _springTo(
    double target, [
    double velocity = 0,
    DuneSpringDescription spring = DuneSprings.lentur,
  ]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = target;
      return;
    }
    _x.animateWith(SpringSimulation(spring, _x.value, target, velocity));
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
    _cancelled = false;
    if (!_gone) _x.stop();
  }

  /// Jari diangkat tanpa menggeser: lanjutkan ke posisi diam semula.
  void _release(PointerEvent _) {
    if (_gone || _dragging) return;
    final rest = _isOpen ? -DuneSwipeRow.reveal : 0.0;
    if (_x.value != rest && !_x.isAnimating) _springTo(rest);
  }

  /// Karet: makin jauh dari [DuneSwipeRow.resistAt] makin berat.
  static double _stretch(double raw) {
    final over = raw - DuneSwipeRow.resistAt;
    if (over <= 0) return raw;
    const limit = DuneSwipeRow.rubber;
    return DuneSwipeRow.resistAt + (1 - 1 / (over * 0.55 / limit + 1)) * limit;
  }

  static double _unstretch(double x) {
    final over = x - DuneSwipeRow.resistAt;
    if (over <= 0) return x;
    const limit = DuneSwipeRow.rubber;
    final y = math.min(over, limit - 1);
    return DuneSwipeRow.resistAt + y * limit / ((limit - y) * 0.55);
  }

  static bool _past(double x) =>
      x < -DuneSwipeRow.deleteAt || x > DuneSwipeRow.editAt;

  void _start(DragStartDetails details) {
    if (_gone) return;
    _dragging = true;
    _x.stop();
    _raw = _unstretch(_x.value);
    _armed = _past(_x.value);
    // Baris lain yang terbuka menutup begitu jari mulai menggeser baris ini.
    if (_opened != this) _opened?.close();
  }

  void _update(DragUpdateDetails details) {
    if (_gone) return;
    _raw += details.delta.dx;
    if (widget.onEdit == null && _raw > 0) _raw = 0;
    if (widget.onDelete == null && _raw < 0) _raw = 0;
    final next = _stretch(_raw);
    final armed = _past(next);
    if (armed && !_armed) AppHaptics.press();
    _armed = armed;
    _x.value = next;
  }

  /// Gestur dibatalkan: berhenti di posisi diam terdekat, tanpa memicu hapus
  /// atau ubah.
  void _cancel() {
    if (!_dragging) return;
    _dragging = false;
    if (_gone) return;
    _x.value <= -DuneSwipeRow.settle ? _open() : close();
  }

  void _end(DragEndDetails details) {
    if (_cancelled) return _cancel();
    _dragging = false;
    if (_gone) return;
    final v = details.velocity.pixelsPerSecond.dx;
    final x = _x.value;
    if (x < -DuneSwipeRow.deleteAt ||
        (x < -DuneSwipeRow.flingFrom && v < -DuneSwipeRow.flingSpeed)) {
      // Yang sudah melewati ambang sudah bergetar.
      widget.confirmDelete != null
          ? _confirmDelete()
          : _delete(felt: x < -DuneSwipeRow.deleteAt);
    } else if (x > DuneSwipeRow.editAt && widget.onEdit != null) {
      _springTo(0, v, DuneSprings.pantul);
      widget.onEdit!();
    } else if (x < -DuneSwipeRow.settle && v < 200) {
      _open(v);
    } else {
      close(v);
    }
  }

  /// Tombol hapus diketuk: konfirmasi tumbuh dari tombolnya.
  Future<void> _confirmDelete() async {
    if (_gone || _confirming) return;
    final ask = widget.confirmDelete;
    if (ask != null) {
      close();
      setState(() => _confirming = true);
      final confirmed = await ask();
      if (!mounted) {
        if (confirmed) await widget.onDelete?.call();
        return;
      }
      setState(() => _confirming = false);
      if (confirmed) await _delete();
      return;
    }
    final button = _deleteButton.currentContext;
    final Rect origin;
    if (button != null) {
      origin = duneRectOf(button);
    } else {
      final row = duneRectOf(context);
      origin = Rect.fromLTWH(
        row.right - DuneSwipeRow.reveal,
        row.top + DuneSwipeRow.buttonInset,
        DuneSwipeRow.reveal - DuneSwipeRow.buttonGap,
        row.height - 2 * DuneSwipeRow.buttonInset,
      );
    }
    final onDelete = widget.onDelete!;
    setState(() => _confirming = true);
    final confirmed = await showDuneGrowConfirm(
      context,
      origin: origin,
      title: widget.confirmTitle ?? 'Hapus'.tr,
      confirmLabel: 'Hapus'.tr,
    );
    if (!mounted) {
      if (confirmed) await onDelete();
      return;
    }
    setState(() => _confirming = false);
    confirmed ? _delete() : close();
  }

  Future<void> _delete({bool felt = false}) async {
    if (_gone) return;
    _gone = true;
    _isOpen = false;
    if (_opened == this) _opened = null;
    if (!felt) AppHaptics.press();
    final onDelete = widget.onDelete;
    if (onDelete == null) {
      _gone = false;
      return;
    }
    final reduce = MediaQuery.disableAnimationsOf(context);
    _x.stop();
    if (!reduce) _burst();
    setState(() => _dissolved = true);
    if (reduce) {
      _height.value = 0;
    } else {
      try {
        await _sand.forward(from: 0).orCancel;
        await _height
            .animateWith(SpringSimulation(DuneSprings.halus, 1, 0, 0))
            .orCancel;
      } on TickerCanceled {
        // Baris dibuang di tengah gerak; penghapusannya tetap dijalankan.
      }
    }
    var deleted = false;
    try {
      deleted = await onDelete();
    } finally {
      // Hanya kegagalan yang mengembalikan baris; bila berhasil, baris hilang
      // saat daftar memuat ulang (Urungkan membuat baris baru).
      if (!deleted && mounted) {
        setState(() {
          _gone = false;
          _dissolved = false;
        });
        _x.value = 0;
        _height.value = 1;
      }
    }
  }

  void _burst() {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final row = duneRectOf(context);
    duneSandBurst(
      overlay,
      Rect.fromLTWH(
        math.max(0, row.left + _x.value),
        row.top,
        row.width,
        row.height,
      ),
      [
        ?widget.sandColor,
        const Color(0xFFF1E6D2),
        const Color(0xFFA38D78),
        const Color(0xFFEE8460),
      ],
    );
  }

  Widget _button({
    Key? boxKey,
    required bool armed,
    required Color color,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final distance = _x.value.abs();
    final reduce = MediaQuery.disableAnimationsOf(context);
    final hidden = _dissolved || _confirming;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: hidden
              ? 0
              : (distance / DuneSwipeRow.fadeIn).clamp(0.0, 1.0),
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: color),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 180),
            builder: (context, shade, child) => Container(
              key: boxKey,
              width: math.max(0.0, distance - DuneSwipeRow.buttonGap),
              alignment: Alignment.center,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: shade,
                borderRadius: BorderRadius.circular(DuneSwipeRow.buttonRadius),
              ),
              child: child,
            ),
            child: DuneSpringBuilder(
              target: armed && !reduce ? 1.28 : 1,
              spring: DuneSprings.pantul,
              builder: (context, scale, _) => Transform.scale(
                scale: scale,
                child: Icon(icon, size: 22, color: const Color(0xFFFFF4EA)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = _x.value;
    final open = _height.value.clamp(0.0, 1.0);
    return TapRegion(
      onTapOutside: _isOpen && !_confirming ? (_) => close() : null,
      child: Semantics(
        customSemanticsActions: {
          if (widget.onEdit != null)
            CustomSemanticsAction(label: 'Ubah'.tr): widget.onEdit!,
          if (widget.onDelete != null)
            CustomSemanticsAction(label: 'Hapus'.tr): _confirmDelete,
        },
        child: ClipRect(
          clipBehavior: open < 1 ? Clip.hardEdge : Clip.none,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: open,
            child: SizedBox(
              width: double.infinity,
              height: widget.height,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.passthrough,
                children: [
                  if (x < 0)
                    Positioned(
                      key: const ValueKey('swipe-delete'),
                      right: 0,
                      top: DuneSwipeRow.buttonInset,
                      bottom: DuneSwipeRow.buttonInset,
                      child: _button(
                        boxKey: _deleteButton,
                        armed: x < -DuneSwipeRow.deleteAt,
                        color: x < -DuneSwipeRow.deleteAt
                            ? DuneSwipeRow.deleteArmedColor
                            : DuneSwipeRow.deleteColor,
                        icon: DuneIcons.hapus,
                        label: 'Hapus'.tr,
                        onTap: _confirmDelete,
                      ),
                    ),
                  if (x > 0 && widget.onEdit != null)
                    Positioned(
                      key: const ValueKey('swipe-edit'),
                      left: 0,
                      top: DuneSwipeRow.buttonInset,
                      bottom: DuneSwipeRow.buttonInset,
                      child: _button(
                        armed: x > DuneSwipeRow.editAt,
                        color: x > DuneSwipeRow.editAt
                            ? DuneSwipeRow.editArmedColor
                            : DuneSwipeRow.editColor,
                        icon: DuneIcons.ubah,
                        label: 'Ubah'.tr,
                        onTap: () {
                          close();
                          widget.onEdit!();
                        },
                      ),
                    ),
                  // Berkunci: tombol di atasnya muncul dan hilang di tengah
                  // geser, dan tanpa kunci elemen lapisan ini ikut diganti
                  // sehingga gestur yang sedang berjalan terputus.
                  // Tidak diposisikan: tingginya yang menentukan tinggi baris
                  // bila [height] null.
                  KeyedSubtree(
                    key: const ValueKey('swipe-layer'),
                    child: Transform.translate(
                      offset: Offset(x, 0),
                      child: Listener(
                        onPointerDown: _touch,
                        onPointerUp: _release,
                        onPointerCancel: (event) {
                          _cancelled = true;
                          _release(event);
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragStart: _start,
                          onHorizontalDragUpdate: _update,
                          onHorizontalDragEnd: _end,
                          onHorizontalDragCancel: _cancel,
                          onTap: _isOpen ? close : null,
                          child: IgnorePointer(
                            ignoring: _isOpen || _dissolved,
                            child: Opacity(
                              opacity: _dissolved ? 0 : 1,
                              child: widget.child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
