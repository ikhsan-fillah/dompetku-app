import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/payment_provider.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import 'payment_provider_picker.dart';

/// Satu butir di lingkaran: penyedia, atau "Lainnya" bila [provider] kosong.
class _Slot {
  const _Slot(this.provider);

  final PaymentProvider? provider;
}

/// Lingkaran logo e-wallet dan bank (W24). Logo 58 px melingkar rapat di
/// sekeliling tombol X, jari-jari 97; bila butirnya lebih dari 6, jari-jari
/// 108 dan logo 50 px. Mulai dari bawah, searah jarum jam.
///
/// Bisa diketuk, atau ditahan 0,24 detik lalu digeser dan dilepas di logo.
/// Saat ditahan, nama logo yang disentuh tampil di tengah. Logo terpilih
/// diberi cincin rempah. Ketuk X melepas pilihan (atau menutup bila belum ada
/// pilihan).
class DuneProviderRing extends StatefulWidget {
  const DuneProviderRing({
    super.key,
    required this.providers,
    required this.selected,
    required this.onSelect,
    required this.onOther,
    this.customName,
  });

  final List<PaymentProvider> providers;

  /// Kunci penyedia terpilih, atau nama ketikan sendiri.
  final String? selected;
  final String? customName;
  final ValueChanged<String?> onSelect;

  /// Membuka isian nama untuk "Lainnya".
  final VoidCallback onOther;

  @override
  State<DuneProviderRing> createState() => _DuneProviderRingState();
}

class _DuneProviderRingState extends State<DuneProviderRing> {
  int? _hover;

  List<_Slot> get _slots => [
    for (final p in widget.providers) _Slot(p),
    const _Slot(null),
  ];

  double get _radius => _slots.length > 6 ? 108 : 97;
  double get _logo => _slots.length > 6 ? 50 : 58;

  Offset _center(Size size) => Offset(size.width / 2, size.height / 2 - 10);

  Offset _at(int i, Size size, double spread) {
    final n = _slots.length;
    // Mulai dari bawah (y ke bawah), lalu searah jarum jam.
    final angle = math.pi / 2 + i * 2 * math.pi / n;
    return _center(size) +
        Offset(math.cos(angle), math.sin(angle)) * (_radius * spread);
  }

  int? _hit(Offset local, Size size) {
    for (var i = 0; i < _slots.length; i++) {
      final at = _at(i, size, 1);
      if ((at - local).distance <= _logo / 2 + 6) return i;
      // Nama di bawah logo ikut bisa diketuk.
      final label = Rect.fromLTWH(
        at.dx - 36,
        at.dy + _logo / 2,
        72,
        24,
      );
      if (label.contains(local)) return i;
    }
    return null;
  }

  void _choose(int i) {
    final slot = _slots[i];
    final provider = slot.provider;
    AppHaptics.sel();
    if (provider == null) {
      widget.onOther();
      return;
    }
    widget.onSelect(widget.selected == provider.key ? null : provider.key);
  }

  void _centerTap() {
    if (widget.selected != null) {
      widget.onSelect(null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final side = 2 * _radius + _logo + 44;
    return Center(
      child: SizedBox(
        width: side,
        height: side,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                TapGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                      TapGestureRecognizer.new,
                      (g) => g.onTapUp = (d) {
                        final hit = _hit(d.localPosition, size);
                        if (hit != null) {
                          _choose(hit);
                        } else if ((d.localPosition - _center(size)).distance <
                            30) {
                          _centerTap();
                        }
                      },
                    ),
                LongPressGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      LongPressGestureRecognizer
                    >(
                      () => LongPressGestureRecognizer(
                        duration: const Duration(milliseconds: 240),
                      ),
                      (g) {
                        g.onLongPressStart = (d) {
                          AppHaptics.tick();
                          setState(() => _hover = _hit(d.localPosition, size));
                        };
                        g.onLongPressMoveUpdate = (d) {
                          final hit = _hit(d.localPosition, size);
                          if (hit != _hover) {
                            if (hit != null) AppHaptics.sel();
                            setState(() => _hover = hit);
                          }
                        };
                        g.onLongPressEnd = (d) {
                          final hit = _hit(d.localPosition, size);
                          setState(() => _hover = null);
                          if (hit != null) _choose(hit);
                        };
                        g.onLongPressCancel = () => setState(() => _hover = null);
                      },
                    ),
              },
              child: DuneSpringBuilder(
                target: 1,
                initial: 0,
                spring: DuneSprings.lentur,
                builder: (context, spread, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: size.width / 2 - 26,
                      top: size.height / 2 - 26 - 10,
                      width: 52,
                      height: 52,
                      child: _Center(
                        tokens: tokens,
                        hasSelection: widget.selected != null,
                      ),
                    ),
                    for (var i = 0; i < _slots.length; i++)
                      Positioned(
                        left: _at(i, size, spread).dx - 44,
                        top: _at(i, size, spread).dy - _logo / 2,
                        width: 88,
                        height: _logo + 24,
                        child: AnimatedScale(
                          scale: _hover == i ? 1.12 : 1,
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          child: Column(
                            children: [
                              SizedBox(
                                width: _logo,
                                height: _logo,
                                child: _logoFor(context, _slots[i], tokens),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _label(_slots[i]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DuneText.body(
                                  context,
                                  size: 13,
                                  weight: FontWeight.w500,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _label(_Slot slot) =>
      slot.provider?.name ?? widget.customName ?? 'Lainnya'.tr;

  Widget _logoFor(BuildContext context, _Slot slot, DuneTokens tokens) {
    final provider = slot.provider;
    if (provider == null) {
      final custom = widget.customName;
      if (custom != null) {
        return Semantics(
          button: true,
          selected: true,
          label: custom,
          excludeSemantics: true,
          child: ProviderLogo(name: custom, size: _logo, selected: true),
        );
      }
      return Semantics(
        button: true,
        label: 'Lainnya'.tr,
        excludeSemantics: true,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.panelTop,
            border: Border.all(color: tokens.controlRim),
          ),
          child: Icon(DuneIcons.tambah, size: 22, color: tokens.text),
        ),
      );
    }
    final isSelected = widget.selected == provider.key;
    return Semantics(
      button: true,
      selected: isSelected,
      label: provider.name,
      excludeSemantics: true,
      child: isSelected
          ? Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.accent, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: tokens.accent.withValues(alpha: 0.45),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(5),
                  child: ProviderLogo(
                    name: provider.name,
                    asset: provider.logoAsset,
                    size: _logo - 10,
                  ),
                ),
              ],
            )
          : ProviderLogo(
              name: provider.name,
              asset: provider.logoAsset,
              size: _logo,
            ),
    );
  }
}

class _Center extends StatelessWidget {
  const _Center({required this.tokens, required this.hasSelection});

  final DuneTokens tokens;
  final bool hasSelection;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: hasSelection ? 'Lepas pilihan'.tr : 'Tutup'.tr,
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFFFC482), Color(0xFFE8862F)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE8862F).withValues(alpha: 0.4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Center(
        child: const Icon(DuneIcons.tutup, size: 22, color: Color(0xFF1A0F08)),
      ),
    ),
  );
}
