import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import '../app_bottom_nav.dart';
import '../fab_hold_menu.dart';
import 'dune_surface.dart';

/// Navigasi bawah tema Dune. Perilakunya sama dengan [AppBottomNav]: ketuk,
/// geser antar tab, ketuk tombol rempah untuk mencatat, tahan untuk menunya.
class DuneNavBar extends StatefulWidget {
  const DuneNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
    this.fabMenu = const [],
    this.fabHint,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final List<FabMenuItem> fabMenu;
  final Widget? fabHint;

  static const double height = 66;
  static const double fabSize = 66;
  static const double fabRise = 26;
  static const double _fabGap = 76;

  @override
  State<DuneNavBar> createState() => _DuneNavBarState();
}

class _DuneNavBarState extends State<DuneNavBar> {
  /// Tab di bawah jari saat menggeser; null bila tidak menggeser.
  int? _lifted;

  static const _tabs = [
    ('Beranda', DuneIcons.beranda),
    ('Transaksi', DuneIcons.transaksi),
    ('Anggaran', DuneIcons.anggaran),
    ('Profil', DuneIcons.profil),
  ];

  void _liftTo(double x, double width) {
    final index = navTabIndexForX(x, width, DuneNavBar._fabGap);
    if (index == _lifted) return;
    _lifted == null ? AppHaptics.lift() : AppHaptics.sel();
    setState(() => _lifted = index);
  }

  void _drop({required bool commit}) {
    final index = _lifted;
    setState(() => _lifted = null);
    if (commit && index != null && index != widget.currentIndex) {
      widget.onSelect(index);
    }
  }

  Widget _tab(int index) => Expanded(
    child: _NavTab(
      label: _tabs[index].$1.tr,
      icon: _tabs[index].$2,
      selected: index == widget.currentIndex,
      active: index == (_lifted ?? widget.currentIndex),
      onTap: () => widget.onSelect(index),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: DuneNavBar.height + DuneNavBar.fabRise,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            height: DuneNavBar.height,
            child: DuneGlass(
              radius: DuneNavBar.height / 2,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: LayoutBuilder(
                builder: (context, box) => GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (d) =>
                      _liftTo(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragUpdate: (d) =>
                      _liftTo(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragEnd: (_) => _drop(commit: true),
                  onHorizontalDragCancel: () => _drop(commit: false),
                  child: Row(
                    children: [
                      _tab(0),
                      _tab(1),
                      const SizedBox(width: DuneNavBar._fabGap),
                      _tab(2),
                      _tab(3),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: _SpiceButton(onTap: widget.onAdd, menu: widget.fabMenu),
          ),
          if (widget.fabHint != null)
            Positioned(top: 0, child: widget.fabHint!),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final color = active ? tokens.text : tokens.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: 66,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: tokens.panelRim.withValues(
                  alpha: active ? tokens.panelRim.a : 0,
                ),
              ),
              color: tokens.glassTop.withValues(
                alpha: active ? tokens.glassTop.a : 0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 21, color: color),
                const SizedBox(height: 2),
                // Lebar tab tetap, jadi huruf besar dibatasi seperti label
                // navigasi bawaan sistem.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: DuneText.body(
                      context,
                      size: 11,
                      height: 1.25,
                      weight: active ? FontWeight.w700 : FontWeight.w600,
                      color: color,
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

class _SpiceButton extends StatelessWidget {
  const _SpiceButton({required this.onTap, required this.menu});

  final VoidCallback onTap;
  final List<FabMenuItem> menu;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tambah transaksi'.tr,
    // Menu bisa dipakai tanpa gestur tahan lewat aksi semantik.
    customSemanticsActions: {
      for (final item in menu)
        CustomSemanticsAction(label: item.label): item.onSelected,
    },
    child: menu.isEmpty
        ? _button(context, onTap)
        : FabHoldMenuButton(items: menu, onTap: onTap, builder: _button),
  );

  Widget _button(BuildContext context, VoidCallback onTap) => Container(
    width: DuneNavBar.fabSize,
    height: DuneNavBar.fabSize,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.85,
        stops: [0, 0.48, 1],
        colors: [Color(0xFFFFB868), Color(0xFFE8862F), Color(0xFF9C4A12)],
      ),
      border: Border.all(
        width: 4,
        strokeAlign: BorderSide.strokeAlignOutside,
        color: DuneTokens.of(context).background.withValues(alpha: 0.55),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0xA6E8862F),
          blurRadius: 26,
          spreadRadius: -6,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Icon(DuneIcons.tambah, size: 28, color: Color(0xFF1A0F08)),
      ),
    ),
  );
}
