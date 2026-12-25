import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import 'dune_provider_ring.dart';

/// Membungkus ubin E-wallet atau Transfer (tema Dune) dan membuka
/// [DuneProviderRing] sebagai lapisan melayang di atas form, tanpa lembar.
///
/// - Tahan 0,24 detik: lingkaran mekar, jari yang sama menggeser ke logo, lalu
///   lepas untuk memilih. Lepas di luar logo menutup tanpa mengubah apa pun.
/// - Ketuk (lewat `open` dari [builder]): lingkaran menetap; ketuk logo untuk
///   memilih, X atau area luar menutup.
class DuneProviderAnchor extends StatefulWidget {
  const DuneProviderAnchor({
    super.key,
    required this.method,
    required this.selected,
    required this.onSelect,
    required this.onOther,
    required this.builder,
  });

  final PaymentMethod method;

  /// Penyedia yang sedang dipakai metode ini; kosong bila belum ada.
  final String? selected;

  /// Hanya dipanggil saat penyedia benar-benar dipilih (atau dilepas dengan
  /// mengetuk logo terpilih).
  final ValueChanged<String?> onSelect;

  /// "Lainnya": isian nama sendiri.
  final VoidCallback onOther;

  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  State<DuneProviderAnchor> createState() => DuneProviderAnchorState();
}

class DuneProviderAnchorState extends State<DuneProviderAnchor> {
  /// Gerak sekecil ini belum dihitung menggeser: lingkaran bisa tergeser dari
  /// tepi layar sehingga jari yang diam sudah berada di atas sebuah logo.
  static const double _slop = 12;

  final ValueNotifier<int?> _hover = ValueNotifier<int?>(null);
  OverlayEntry? _entry;
  LocalHistoryEntry? _history;
  ModalRoute<Object?>? _route;
  Offset _center = Offset.zero;
  Offset _holdFrom = Offset.zero;
  bool _holding = false;
  bool _moved = false;

  List<PaymentProvider> get _providers => PaymentProvider.shown(widget.method);

  /// Membuka lingkaran yang menetap, berpusat di ubin ini.
  void open() => _show(holding: false);

  void _show({required bool holding}) {
    if (!mounted || _entry != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final anchor = box.localToGlobal(box.size.center(Offset.zero));
    FocusManager.instance.primaryFocus?.unfocus();
    _holding = holding;
    final overlay = Overlay.of(context, rootOverlay: true);
    _center = _fit(
      anchor,
      (overlay.context.findRenderObject()! as RenderBox).size,
    );
    // Overlay berada di luar DuneScope, jadi temanya dibawa serta.
    final themes = InheritedTheme.capture(from: context, to: overlay.context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final method = widget.method;
    final selected = widget.selected;
    _entry = OverlayEntry(
      builder: (_) => themes.wrap(
        _ProviderLayer(
          method: method,
          selected: selected,
          center: _center,
          hover: holding ? _hover : null,
          reduce: reduce,
          onSelect: (key) {
            close();
            widget.onSelect(key);
          },
          onOther: () {
            close();
            widget.onOther();
          },
          onClose: close,
        ),
      ),
    );
    overlay.insert(_entry!);

    // Tombol kembali menutup lingkaran, bukan form.
    _route = ModalRoute.of(context);
    final history = LocalHistoryEntry(
      onRemove: () {
        if (_history == null) return;
        _history = null;
        _removeEntry();
      },
    );
    _history = history;
    _route?.addLocalHistoryEntry(history);
  }

  /// Pusat di atas ubin, digeser seperlunya agar seluruh lingkaran di layar.
  Offset _fit(Offset anchor, Size screen) {
    // Tepi aman dari jendela: lembar form menghapus tepi atasnya sendiri.
    final safe = MediaQueryData.fromView(View.of(context)).padding;
    final half = DuneProviderRing.sideFor(_providers.length + 1) / 2;
    double clamp(double v, double low, double high) =>
        low > high ? (low + high) / 2 : v.clamp(low, high).toDouble();
    return Offset(
      clamp(anchor.dx, half + 4, screen.width - half - 4),
      // Kotak lingkaran 10 px lebih ke bawah daripada pusatnya.
      clamp(
        anchor.dy,
        safe.top + 8 + half - 10,
        screen.height - safe.bottom - 8 - half - 10,
      ),
    );
  }

  int? _hit(Offset global) =>
      DuneProviderRing.hitSlot(global, _providers.length + 1, _center);

  void _drag(Offset global) {
    if (!_holding) return;
    if (!_moved && (global - _holdFrom).distance < _slop) return;
    _moved = true;
    final hit = _hit(global);
    if (hit == _hover.value) return;
    _hover.value = hit;
    if (hit != null) AppHaptics.sel();
  }

  void _release(Offset global) {
    if (!_holding) return;
    _drag(global);
    final hit = _moved ? _hit(global) : null;
    close();
    if (hit == null) return;
    AppHaptics.tick();
    final providers = _providers;
    if (hit < providers.length) {
      widget.onSelect(providers[hit].key);
    } else {
      widget.onOther();
    }
  }

  /// Menutup lingkaran tanpa mengubah pilihan.
  void close() {
    final history = _history;
    _history = null;
    history?.remove();
    _removeEntry();
  }

  void _removeEntry() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _holding = false;
    _hover.value = null;
  }

  @override
  void dispose() {
    final history = _history;
    final route = _route;
    _history = null;
    if (history != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route?.isActive ?? false) history.remove();
      });
    }
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _hover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(
                duration: const Duration(milliseconds: 240),
              ),
              (g) {
                g.onLongPressStart = (d) {
                  _holdFrom = d.globalPosition;
                  _moved = false;
                  AppHaptics.press();
                  _show(holding: true);
                };
                g.onLongPressMoveUpdate = (d) => _drag(d.globalPosition);
                g.onLongPressEnd = (d) => _release(d.globalPosition);
                g.onLongPressCancel = () {
                  if (_holding) close();
                };
              },
            ),
      },
      child: widget.builder(context, open),
    );
  }
}

/// Latar redup dan buram seperti menu tombol tambah, dengan lingkaran di
/// atasnya.
class _ProviderLayer extends StatelessWidget {
  const _ProviderLayer({
    required this.method,
    required this.selected,
    required this.center,
    required this.hover,
    required this.reduce,
    required this.onSelect,
    required this.onOther,
    required this.onClose,
  });

  final PaymentMethod method;
  final String? selected;
  final Offset center;

  /// Terisi selama jari masih menahan ubin.
  final ValueNotifier<int?>? hover;
  final bool reduce;
  final ValueChanged<String?> onSelect;
  final VoidCallback onOther;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final providers = PaymentProvider.shown(method);
    final side = DuneProviderRing.sideFor(providers.length + 1);
    final custom = selected != null && PaymentProvider.byKey(selected) == null
        ? selected
        : null;
    return IgnorePointer(
      // Saat menahan, jari sudah dilacak oleh ubin di bawah.
      ignoring: hover != null,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: method == PaymentMethod.eWallet
              ? 'Pilih e-wallet'.tr
              : 'Pilih bank'.tr,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('provider-ring-barrier'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    builder: (context, fade, _) => ClipRect(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(
                          sigmaX: 7 * fade,
                          sigmaY: 7 * fade,
                        ),
                        child: ColoredBox(
                          color:
                              (tokens.isDay
                                      ? const Color(0xFFF3E4CB)
                                      : const Color(0xFF100804))
                                  .withValues(
                                    alpha: (tokens.isDay ? 0.66 : 0.78) * fade,
                                  ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: center.dx - side / 2,
                top: center.dy - (side / 2 - 10),
                width: side,
                height: side,
                child: DuneProviderRing(
                  providers: providers,
                  selected: selected,
                  customName: custom,
                  hover: hover,
                  onSelect: onSelect,
                  onOther: onOther,
                  onClose: onClose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
