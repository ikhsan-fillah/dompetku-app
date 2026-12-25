import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_draw_chip.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../controllers/category_controller.dart';
import '../models/category_model.dart';
import '../widgets/dune_category_search.dart';

/// Isi halaman Kategori di tema Dune (L51): chip jenis, satu panel kaca berisi
/// semua baris, favorit berupa lambang bulan, dan garis di kanan yang ditahan
/// untuk mengurutkan. Data dan aturan sama dengan tampilan klasik; semua
/// tindakan dilakukan lewat [controller] dan panggilan balik halaman.
class DuneCategoryManageView extends StatefulWidget {
  const DuneCategoryManageView({
    super.key,
    required this.controller,
    required this.onEdit,
    required this.confirmDelete,
    required this.onDelete,
    required this.onFavorite,
    required this.onMove,
    required this.subtitle,
  });

  final CategoryController controller;
  final void Function(CategoryModel category) onEdit;
  /// Pertanyaan sebelum menghapus: transaksinya dipindah, jadi penjelasannya
  /// harus terbaca dulu.
  final Future<bool> Function(CategoryModel category) confirmDelete;
  final Future<bool> Function(CategoryModel category) onDelete;
  final void Function(CategoryModel category) onFavorite;
  final void Function(int oldIndex, int newIndex) onMove;

  /// "14 transaksi", "Belum dipakai" atau jenis kategori.
  final String Function(CategoryModel category, Map<int, int> counts) subtitle;

  @override
  State<DuneCategoryManageView> createState() => _DuneCategoryManageViewState();
}

class _DuneCategoryManageViewState extends State<DuneCategoryManageView> {
  /// Teks cari (W14); kosong berarti daftar utuh dan urutan boleh diubah.
  String _query = '';

  CategoryController get controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: DuneCategorySearchBar(
            onChanged: (value) => setState(() => _query = value.trim()),
            chips: Obx(() {
              final selected = controller.selectedType.value;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DuneDrawChip(
                    label: 'Pengeluaran'.tr,
                    selected: selected == TransactionType.expense,
                    onTap: () => controller.setType(TransactionType.expense),
                  ),
                  const SizedBox(width: 8),
                  DuneDrawChip(
                    label: 'Pemasukan'.tr,
                    selected: selected == TransactionType.income,
                    onTap: () => controller.setType(TransactionType.income),
                  ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 18),
        Obx(() => _list(context)),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 0, 0),
          child: Text(
            'Kategori favorit muncul paling depan saat mencatat. Tahan garis di kanan untuk mengurutkan.'
                .tr,
            style: DuneText.body(
              context,
              size: 13,
              weight: FontWeight.w400,
              height: 21 / 13,
              color: tokens.textMuted,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Obx(() {
            controller.state.value;
            return Text(
              '@count dari @max favorit · tampil di Beranda'.trParams({
                'count':
                    '${controller.favoriteCount(controller.selectedType.value)}',
                'max': '${CategoryController.maxFavorites}',
              }),
              style: DuneText.body(
                context,
                size: 12.5,
                weight: FontWeight.w400,
                color: tokens.textMuted,
              ),
            );
          }),
        ),
      ],
    );
  }

  /// Geser kanan ubah, geser kiri hapus; kategori penampung tidak bisa
  /// dihapus.
  Widget _swipe(CategoryModel category, {Key? key, required Widget child}) {
    final removable = !category.isFallback;
    return DuneSwipeRow(
      key: key,
      height: null,
      sandColor: DuneCategory.color(
        DuneTokens.of(context),
        category.colorValue,
      ),
      onEdit: () => widget.onEdit(category),
      confirmDelete: removable ? () => widget.confirmDelete(category) : null,
      onDelete: removable ? () => widget.onDelete(category) : null,
      child: child,
    );
  }

  Widget _list(BuildContext context) {
    final state = controller.state.value;
    final all = controller.visibleCategories;
    final needle = _query.toLowerCase();
    final items = needle.isEmpty
        ? all
        : all
              .where((c) => c.displayName.toLowerCase().contains(needle))
              .toList();
    final counts = Map<int, int>.of(controller.counts);
    if (state.status == ResourceStatus.loading ||
        state.status == ResourceStatus.idle) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: AppSpinner()),
      );
    }
    if (state.status == ResourceStatus.error) {
      return DuneMessage(
        icon: DuneIcons.peringatan,
        title: state.message ?? 'Gagal memuat kategori.'.tr,
        action: DuneButton(
          label: 'Coba lagi'.tr,
          onPressed: () => controller.load(),
        ),
      );
    }
    if (items.isEmpty) {
      return DuneMessage(
        icon: needle.isEmpty ? DuneIcons.kategori : DuneIcons.cari,
        title: needle.isEmpty
            ? 'Belum ada kategori.'.tr
            : 'Tidak ada kategori yang cocok.'.tr,
      );
    }
    if (needle.isNotEmpty) {
      // Urutan tidak boleh diubah selagi daftar tersaring: indeks barisnya
      // bukan indeks di daftar penuh.
      return DunePanel(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                _swipe(
                  items[i],
                  key: ValueKey(items[i].id),
                  child: _Row(
                    category: items[i],
                    index: i,
                    first: i == 0,
                    draggable: false,
                    subtitle: widget.subtitle(items[i], counts),
                    onFavorite: () => widget.onFavorite(items[i]),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return DunePanel(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: items.length,
          onReorderItem: widget.onMove,
          proxyDecorator: (child, index, animation) => Material(
            color: DuneTokens.of(context).background.withValues(alpha: 0.92),
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            child: child,
          ),
          itemBuilder: (context, index) {
            final category = items[index];
            return KeyedSubtree(
              key: ValueKey(category.id),
              child: _swipe(
                category,
                child: _Row(
                  category: category,
                  index: index,
                  first: index == 0,
                  subtitle: widget.subtitle(category, counts),
                  onFavorite: () => widget.onFavorite(category),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.category,
    required this.index,
    required this.first,
    required this.subtitle,
    required this.onFavorite,
    this.draggable = true,
  });

  final CategoryModel category;
  final int index;
  final bool first;
  final bool draggable;
  final String subtitle;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = DuneCategory.color(tokens, category.colorValue);
    final fav = category.isFavorite;
    final icon = tokens.isDay
        ? (fav ? DuneIcons.favsiangIsi : DuneIcons.favsiang)
        : (fav ? DuneIcons.favmalamIsi : DuneIcons.favmalam);
    return DecoratedBox(
      decoration: BoxDecoration(
        // Penutup agar baris yang diseret tidak tembus pandang.
        border: first ? null : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => Get.toNamed(
            AppRoutes.categoryDetail,
            arguments: {'categoryId': category.id},
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 65),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 0, 10),
              child: Row(
                children: [
                  DuneIconDisc(
                    icon: DuneCategory.icon(category.iconKey),
                    color: color,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.body(
                            context,
                            weight: FontWeight.w600,
                            height: 23 / 15,
                          ),
                        ),
                        Text(
                          subtitle,
                          key: Key('category-sub-${category.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.body(
                            context,
                            size: 12.5,
                            weight: FontWeight.w400,
                            height: 19 / 12.5,
                            color: tokens.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: fav ? 'Hapus dari favorit'.tr : 'Jadikan favorit'.tr,
                    excludeSemantics: true,
                    onTap: onFavorite,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onFavorite,
                      child: SizedBox.square(
                        dimension: 44,
                        child: Center(
                          child: Icon(
                            icon,
                            key: ValueKey(fav),
                            size: 26,
                            color: fav
                                ? tokens.gold
                                : tokens.textMuted.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (draggable)
                    ReorderableDelayedDragStartListener(
                      index: index,
                      child: Semantics(
                        label: 'Tahan untuk mengurutkan'.tr,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: CustomPaint(
                              size: const Size(8, 14),
                              painter: _GripPainter(
                                tokens.textMuted.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dua kolom, tiga baris titik: garis pegangan urutan.
class _GripPainter extends CustomPainter {
  const _GripPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var column = 0; column < 2; column++) {
      for (var row = 0; row < 3; row++) {
        canvas.drawCircle(Offset(1 + column * 6.0, 1 + row * 6.0), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GripPainter old) => old.color != color;
}
