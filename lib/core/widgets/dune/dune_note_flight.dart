import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../theme/dune/dune_theme.dart';
import '../../utils/formatter.dart';
import '../../utils/haptics.dart';

/// Catatan yang baru disimpan, untuk gerak terbang dan Urungkan (W13).
class DuneNote {
  const DuneNote({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
  });

  final int id;
  final String title;
  final int amount;
  final bool isIncome;
}

/// Gerak "catatan baru terbang ke tempatnya" (`terbang`), "catatan ditangkap
/// tab" (`tangkap`) dan "Urungkan mengembalikan baris" (`urung`) (W13).
///
/// Baris daftar mendaftar lewat [DuneFlightRow], tab Transaksi lewat
/// [DuneTabCatch]. Catatan terbang berupa pil di `OverlayEntry`: ke barisnya
/// bila Transaksi sedang terbuka, ke tab Transaksi (yang memantul sekali)
/// bila disimpan dari halaman lain. Urungkan memutar balik terbangnya dari
/// baris. Tanpa gerak sistem: tidak ada terbang, baris langsung muncul atau
/// hilang.
abstract final class DuneFlight {
  /// Letak tab Transaksi di navigasi bawah.
  static final tabKey = GlobalKey(debugLabel: 'dune-tab-transaksi');

  /// Naik tiap kali tab perlu memantul (catatan ditangkap).
  static final tabBounce = ValueNotifier<int>(0);

  /// Baris yang disembunyikan sementara karena catatannya sedang terbang.
  static final hidden = ValueNotifier<Set<int>>(const {});

  static final _rows = <int, BuildContext>{};
  static final _restoring = <int>{};

  /// Baris [id] sebentar lagi dikembalikan lewat Urungkan: saat barisnya
  /// muncul lagi, ia membuka kembali di tempat asalnya (gerak `urung`).
  static void expectRestore(int id) => _restoring.add(id);

  static void _register(int id, BuildContext context) => _rows[id] = context;

  static void _unregister(int id, BuildContext context) {
    if (_rows[id] == context) _rows.remove(id);
  }

  static void _hide(int id) => hidden.value = {...hidden.value, id};

  static void _show(int id) => hidden.value = {...hidden.value}..remove(id);

  static Future<void> _nextFrame() {
    final done = Completer<void>();
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => done.complete())
      ..scheduleFrame();
    return done.future;
  }

  static Rect? _rectOf(BuildContext? context) {
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Letak baris [id] di layar bila sedang terlihat.
  static Rect? rowRect(int id) => _rectOf(_rows[id]);

  /// Letak ikon tab Transaksi bila navigasinya terlihat.
  static Rect? tabRect() => _rectOf(tabKey.currentContext);

  /// Menerbangkan [note] dari dasar layar ke barisnya (bila tab Transaksi
  /// terbuka dan barisnya terlihat) atau ke tab Transaksi. Mengembalikan
  /// Future yang selesai saat catatan mendarat.
  static Future<void> land(
    BuildContext context,
    DuneNote note, {
    required ThemeData theme,

    /// Tab Transaksi sedang terbuka (barisnya yang dituju); bila tidak,
    /// catatan ditangkap tab Transaksi.
    required bool onList,

    /// Ditunggu sebelum barisnya dicari, mis. daftar yang sedang digulir.
    Future<void>? after,
  }) async {
    if (!context.mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final size = MediaQuery.sizeOf(context);
    final start = Offset(size.width / 2, size.height - 150);
    _hide(note.id);
    try {
      Rect? row;
      if (onList) {
        await after;
        // Baris baru baru ada setelah daftar dimuat ulang.
        for (var i = 0; i < 40 && row == null; i++) {
          await _nextFrame();
          row = rowRect(note.id);
        }
      }
      if (row != null) {
        final to = Offset(row.left + 44, row.center.dy);
        AppHaptics.lift();
        await _fly(overlay, theme, note, start, to, toRow: true);
      } else if (!onList && tabRect() != null) {
        final to = tabRect()!.center;
        await _fly(overlay, theme, note, start, to, toRow: false);
        AppHaptics.press();
        tabBounce.value++;
        Future<void>.delayed(
          const Duration(milliseconds: 120),
          AppHaptics.tick,
        );
      }
    } finally {
      _show(note.id);
    }
  }

  /// Urungkan: catatan terbang balik dari barisnya ke dasar layar, lalu
  /// [remove] menghapusnya. Tanpa baris yang terlihat (atau tanpa gerak)
  /// langsung dihapus. Tidak bergantung pada halaman yang sedang terbuka.
  static Future<void> takeBack(
    DuneNote note, {
    required Future<void> Function() remove,
    required ThemeData? theme,
  }) async {
    final overlay = Get.key.currentState?.overlay;
    final row = rowRect(note.id);
    final reduce = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (overlay == null || theme == null || row == null || reduce) {
      await remove();
      return;
    }
    final size = MediaQuery.sizeOf(overlay.context);
    final end = Offset(size.width / 2, size.height - 150);
    _hide(note.id);
    AppHaptics.lift();
    try {
      await _fly(
        overlay,
        theme,
        note,
        Offset(row.left + 44, row.center.dy),
        end,
        toRow: false,
        reverse: true,
      );
    } finally {
      await remove();
      // Baris hilang setelah daftar dimuat ulang; sembunyikan sampai saat itu
      // supaya tidak berkedip. Id yang sama bisa kembali lewat Urungkan.
      for (var i = 0; i < 40 && rowRect(note.id) != null; i++) {
        await _nextFrame();
      }
      _show(note.id);
    }
  }

  static Future<void> _fly(
    OverlayState overlay,
    ThemeData theme,
    DuneNote note,
    Offset from,
    Offset to, {
    required bool toRow,
    bool reverse = false,
  }) {
    final done = Completer<void>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Theme(
        data: theme,
        child: _FlightChip(
          note: note,
          from: from,
          to: to,
          toRow: toRow,
          reverse: reverse,
          onDone: () {
            if (entry.mounted) entry.remove();
            if (!done.isCompleted) done.complete();
          },
        ),
      ),
    );
    overlay.insert(entry);
    return done.future;
  }

  /// Tema Dune menurut kecerahan [context], untuk catatan yang terbang di
  /// overlay akar.
  static ThemeData? themeFor(BuildContext context) {
    final tokens = DuneTokens.maybeOf(context);
    if (tokens == null) return null;
    return tokens.isDay ? DuneTheme.day : DuneTheme.night;
  }
}

class _FlightChip extends StatefulWidget {
  const _FlightChip({
    required this.note,
    required this.from,
    required this.to,
    required this.toRow,
    required this.reverse,
    required this.onDone,
  });

  final DuneNote note;
  final Offset from;
  final Offset to;
  final bool toRow;
  final bool reverse;
  final VoidCallback onDone;

  @override
  State<_FlightChip> createState() => _FlightChipState();
}

class _FlightChipState extends State<_FlightChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    _c.animateWith(SpringSimulation(DuneSprings.lentur, 0, 1, 0)).whenComplete(
      () {
        if (mounted) widget.onDone();
      },
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _c.value;
          final p = v.clamp(0.0, 1.0);
          // Lengkung naik di tengah jalan; ujungnya tepat di tujuan.
          final lift = -math.sin(p * math.pi) * (widget.toRow ? 46 : 64);
          final at = Offset.lerp(widget.from, widget.to, v)! + Offset(0, lift);
          final shrink = widget.toRow ? 0.82 : 0.38;
          final scale = 1 + (shrink - 1) * Curves.easeIn.transform(p);
          final fade = widget.reverse
              ? (1 - ((0.1 - p) / 0.1).clamp(0.0, 1.0))
              : (1 - ((p - 0.82) / 0.18).clamp(0.0, 1.0));
          return Stack(
            children: [
              Positioned(
                left: at.dx - 84,
                top: at.dy - 22,
                width: 168,
                height: 44,
                child: Opacity(
                  opacity: fade.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: scale,
                    child: _chip(context, tokens),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(BuildContext context, DuneTokens tokens) {
    final note = widget.note;
    final color = note.isIncome ? tokens.earn : tokens.accent;
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Color.lerp(tokens.background, tokens.panelTop, 0.6),
          border: Border.all(color: tokens.panelRim),
          boxShadow: [
            BoxShadow(
              color: tokens.shadow.withValues(alpha: 0.4),
              blurRadius: 18,
              spreadRadius: -6,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${note.isIncome ? '+' : '−'}${formatIdr(note.amount)}',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 15,
                    weight: FontWeight.w700,
                    height: 1.3,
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

/// Membungkus satu baris daftar supaya bisa dicari letaknya oleh
/// [DuneFlight] dan disembunyikan selama catatannya terbang. Saat muncul
/// kembali baris memantul sedikit.
class DuneFlightRow extends StatefulWidget {
  const DuneFlightRow({super.key, required this.id, required this.child});

  final int id;
  final Widget child;

  @override
  State<DuneFlightRow> createState() => _DuneFlightRowState();
}

class _DuneFlightRowState extends State<DuneFlightRow>
    with TickerProviderStateMixin {
  late final AnimationController _pop = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  /// Membuka kembali dari tinggi nol saat baris dikembalikan Urungkan.
  late final AnimationController _enter = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late bool _hidden = DuneFlight.hidden.value.contains(widget.id);
  late bool _restored = DuneFlight._restoring.remove(widget.id);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    DuneFlight._register(widget.id, context);
    DuneFlight.hidden.addListener(_onHidden);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_restored) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _enter.value = 0;
    AppHaptics.lift();
    _enter.animateWith(SpringSimulation(DuneSprings.lentur, 0, 1, 0));
  }

  void _onHidden() {
    final now = DuneFlight.hidden.value.contains(widget.id);
    if (now == _hidden || !mounted) return;
    setState(() => _hidden = now);
    if (!now && !MediaQuery.disableAnimationsOf(context)) {
      _pop.animateWith(SpringSimulation(DuneSprings.pantul, 0.93, 1, 0));
    }
  }

  @override
  void didUpdateWidget(DuneFlightRow old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      DuneFlight._unregister(old.id, context);
      DuneFlight._register(widget.id, context);
    }
  }

  @override
  void dispose() {
    DuneFlight.hidden.removeListener(_onHidden);
    DuneFlight._unregister(widget.id, context);
    _pop.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_pop, _enter]),
    child: widget.child,
    builder: (context, child) {
      Widget row = Opacity(
        opacity: _hidden ? 0 : 1,
        child: Transform.scale(scale: _pop.value, child: child),
      );
      final open = _enter.value;
      if (open < 1) {
        row = ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: open.clamp(0.0, 1.2),
            child: Opacity(opacity: open.clamp(0.0, 1.0), child: row),
          ),
        );
      }
      return row;
    },
  );
}

/// Ikon tab Transaksi yang memantul sekali saat menangkap catatan.
class DuneTabCatch extends StatefulWidget {
  const DuneTabCatch({super.key, required this.child});

  final Widget child;

  @override
  State<DuneTabCatch> createState() => _DuneTabCatchState();
}

class _DuneTabCatchState extends State<DuneTabCatch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    DuneFlight.tabBounce.addListener(_bounce);
  }

  void _bounce() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _c.animateWith(SpringSimulation(DuneSprings.pantul, 1.42, 1, 0));
  }

  @override
  void dispose() {
    DuneFlight.tabBounce.removeListener(_bounce);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: KeyedSubtree(key: DuneFlight.tabKey, child: widget.child),
    builder: (context, child) => Transform.scale(scale: _c.value, child: child),
  );
}
