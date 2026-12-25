import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_round_button.dart';
import '../../transaction/pages/dune_transaction_list_page.dart'
    show DunePanel48;

/// Baris atas Kategori di tema Dune (W14 `cari`): chip jenis di kiri dan
/// lambang cari 46 px di kanan. Saat diketuk lambang itu melebar dengan pegas
/// `lentur` menutupi chip menjadi kolom cari; kolom yang kosong dan kehilangan
/// fokus menguncup lagi. Penyaringan dilakukan pemanggil lewat [onChanged].
class DuneCategorySearchBar extends StatefulWidget {
  const DuneCategorySearchBar({
    super.key,
    required this.chips,
    required this.onChanged,
  });

  /// Chip jenis yang tampil selagi kolom cari menguncup.
  final Widget chips;

  /// Dipanggil tiap kali teks cari berubah; kosong bila ditutup.
  final ValueChanged<String> onChanged;

  @override
  State<DuneCategorySearchBar> createState() => _DuneCategorySearchBarState();
}

class _DuneCategorySearchBarState extends State<DuneCategorySearchBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _text.text.isEmpty && _open) _setOpen(false);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _setOpen(bool value) {
    if (_open == value) return;
    AppHaptics.sel();
    setState(() => _open = value);
    if (value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _open) _focus.requestFocus();
      });
    }
  }

  void _close() {
    _text.clear();
    widget.onChanged('');
    _focus.unfocus();
    _setOpen(false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: DuneSpringBuilder(
        target: _open ? 1 : 0,
        spring: DuneSprings.lentur,
        builder: (context, raw, _) {
          final v = raw.clamp(0.0, 1.0);
          return LayoutBuilder(
            builder: (context, box) {
              const icon = 46.0;
              final width = icon + (box.maxWidth - icon) * v;
              return Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: _open,
                      child: Opacity(
                        opacity: (1 - v * 1.6).clamp(0.0, 1.0),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          // Sisakan tempat untuk lambang cari; chip yang
                          // terlalu lebar (teks besar) mengecil, bukan luber.
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: box.maxWidth - icon - 8,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: widget.chips,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SizedBox(
                      width: width,
                      height: icon,
                      child: v < 0.02
                          ? DuneRoundButton(
                              icon: DuneIcons.cari,
                              label: 'Cari'.tr,
                              onTap: () => _setOpen(true),
                            )
                          : _field(context, v, box.maxWidth),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _field(BuildContext context, double v, double full) {
    final tokens = DuneTokens.of(context);
    return DunePanel48(
      height: 46,
      child: ClipRect(
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          minWidth: 0,
          maxWidth: full,
          child: SizedBox(
            width: full,
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(DuneIcons.cari, size: 20, color: tokens.text),
                const SizedBox(width: 10),
                Expanded(
                  child: Opacity(
                    opacity: ((v - 0.3) / 0.7).clamp(0.0, 1.0),
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      onChanged: widget.onChanged,
                      textInputAction: TextInputAction.search,
                      cursorColor: tokens.accent,
                      style: DuneText.body(context, size: 15, height: 1.3),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        hintText: 'Cari kategori'.tr,
                        hintStyle: DuneText.body(
                          context,
                          size: 15,
                          weight: FontWeight.w400,
                          color: tokens.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Tutup pencarian'.tr,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _close,
                    child: SizedBox.square(
                      dimension: 44,
                      child: Icon(
                        DuneIcons.tutup,
                        size: 20,
                        color: tokens.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
