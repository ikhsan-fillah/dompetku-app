import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/skin.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/skin_card.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_bar_icon_button.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/category_icon_box.dart';
import '../controllers/category_controller.dart';
import '../models/category_model.dart';
import '../widgets/category_form_sheet.dart';
import 'dune_category_manage.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/widgets/swipe_actions.dart';

/// Halaman kelola kategori: filter tipe, favorit (maks. 4, selalu di atas),
/// urutan, dan hapus.
class CategoryManagePage extends StatefulWidget {
  const CategoryManagePage({super.key});

  @override
  State<CategoryManagePage> createState() => _CategoryManagePageState();
}

class _CategoryManagePageState extends State<CategoryManagePage> {
  late final CategoryController _controller = Get.find<CategoryController>();

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  static final _segmentStyle = SegmentedButton.styleFrom(
    backgroundColor: AppColors.paper2,
    foregroundColor: AppColors.mut,
    selectedBackgroundColor: AppColors.card,
    selectedForegroundColor: AppColors.ink,
    side: const BorderSide(color: AppColors.line),
    textStyle: AppText.body(size: 12.5, weight: FontWeight.w700),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.smallButton),
    ),
  );

  void _showError() {
    final message =
        _controller.lastError.value ??
        _controller.state.value.message ??
        'Terjadi kesalahan.'.tr;
    AppToast.show(context: context, title: message, kind: ToastKind.error);
  }

  Future<void> _toggleFavorite(CategoryModel category) async {
    final ok = await _controller.toggleFavorite(category);
    if (!mounted || ok) return;
    _showError();
  }

  Future<void> _move(int oldIndex, int newIndex) async {
    final ok = await _controller.moveWithinType(oldIndex, newIndex);
    if (!mounted || ok) return;
    _showError();
  }

  Future<void> _showAddOrEditForm([CategoryModel? category]) async {
    final ok = await showCategorySheet(context, category: category);
    if (!mounted || !ok) return;
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    if (!await _askDelete(category)) return;
    await _delete(category);
  }

  Future<bool> _askDelete(CategoryModel category) async {
    if (category.id == null || category.isFallback) return false;
    return showAppConfirm(
      context,
      title: 'Hapus kategori?'.tr,
      message:
          '"@name" dihapus permanen. Transaksinya dipindah ke kategori @other, dan anggaran khusus kategori ini ikut dihapus.'
              .trParams({
                'name': category.displayName,
                'other': CategoryModel.fallbackName.tr,
              }),
      confirmLabel: 'Hapus'.tr,
      danger: true,
    );
  }

  Future<bool> _delete(CategoryModel category) async {
    final ok = await _controller.delete(category.id!);
    if (!ok && mounted) _showError();
    return ok;
  }

  Widget _message(String text, {bool retry = false}) {
    final skin = Skin.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: skin.body(context, size: 13, color: skin.ink2),
          ),
          if (retry) ...[
            const SizedBox(height: 14),
            AppButton(
              label: 'Coba lagi'.tr,
              expand: false,
              onPressed: () => _controller.load(),
            ),
          ],
        ],
      ),
    );
  }

  /// "Bawaan · 12 transaksi": jenis kategori lalu jumlah transaksinya, bila
  /// jumlahnya sudah dimuat.
  String _subtitle(CategoryModel category, Map<int, int> counts) {
    final kind = category.isFallback
        ? 'Bawaan · penampung, tidak bisa dihapus'.tr
        : category.isDefault
        ? 'Bawaan'.tr
        : 'Kustom'.tr;
    final count = counts[category.id];
    if (count == null) return kind;
    final used = count == 1
        ? '1 transaksi'.tr
        : '@count transaksi'.trParams({'count': '$count'});
    return '$kind · $used';
  }

  /// Subjudul baris Dune: hanya jumlah transaksi ("14 transaksi"), atau
  /// "Belum dipakai" bila nol. Sebelum jumlahnya termuat: jenis kategori.
  String _duneSubtitle(CategoryModel category, Map<int, int> counts) {
    // Kategori tanpa transaksi tidak ada di [counts]; kosong berarti belum
    // termuat.
    if (counts.isEmpty) return _subtitle(category, counts);
    final count = counts[category.id] ?? 0;
    if (count == 0) return 'Belum dipakai'.tr;
    return count == 1
        ? '1 transaksi'.tr
        : '@count transaksi'.trParams({'count': '$count'});
  }

  Widget _favoriteIcon(BuildContext context, CategoryModel category) {
    final skin = Skin.of(context);
    final tokens = DuneTokens.maybeOf(context);
    final IconData icon;
    if (tokens != null) {
      icon = tokens.isDay
          ? (category.isFavorite ? DuneIcons.favsiangIsi : DuneIcons.favsiang)
          : (category.isFavorite ? DuneIcons.favmalamIsi : DuneIcons.favmalam);
    } else {
      icon = category.isFavorite
          ? Icons.star_rounded
          : Icons.star_outline_rounded;
    }
    return PopOnChange(
      trigger: category.isFavorite,
      child: Icon(
        icon,
        key: ValueKey(category.isFavorite),
        size: 24,
        color: category.isFavorite
            ? (skin.isDune ? skin.accent : AppColors.favorite)
            : skin.mut,
      ),
    );
  }

  Widget _buildList() {
    final state = _controller.state.value;
    final items = _controller.visibleCategories;
    final counts = Map<int, int>.of(_controller.counts);
    final skin = Skin.of(context);

    if (state.status == ResourceStatus.loading ||
        state.status == ResourceStatus.idle) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ResourceStatus.error) {
      return _message(
        state.message ?? 'Gagal memuat kategori.'.tr,
        retry: true,
      );
    }
    if (items.isEmpty) {
      return _message('Belum ada kategori.'.tr);
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      buildDefaultDragHandles: false,
      itemCount: items.length,
      onReorderItem: (oldIndex, newIndex) {
        _move(oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final category = items[index];
        return Padding(
          key: ValueKey(category.id),
          padding: const EdgeInsets.only(bottom: 10),
          child: SwipeActions(
            groupTag: 'categories',
            onEdit: () => _showAddOrEditForm(category),
            onDelete: category.isFallback
                ? null
                : () => _confirmDelete(category),
            child: SkinCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: () => Get.toNamed(
                  AppRoutes.categoryDetail,
                  arguments: {'categoryId': category.id},
                ),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        child: Icon(
                          LucideIcons.gripVertical,
                          color: skin.isDune ? skin.mut : AppColors.line,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CategoryIconBox.category(
                      iconKey: category.iconKey,
                      color: CategoryStyle.color(category.colorValue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: skin.body(
                              context,
                              size: 13,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitle(category, counts),
                            key: Key('category-sub-${category.id}'),
                            style: skin.body(
                              context,
                              size: 10.5,
                              color: skin.mut,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: category.isFavorite
                          ? 'Hapus dari favorit'.tr
                          : 'Jadikan favorit'.tr,
                      onPressed: () => _toggleFavorite(category),
                      icon: _favoriteIcon(context, category),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _typeSwitch(BuildContext context) {
    final skin = Skin.of(context);
    return Obx(() {
      final selected = _controller.selectedType.value;
      if (skin.isDune) {
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppChip(
              label: 'Pengeluaran'.tr,
              selected: selected == TransactionType.expense,
              onTap: () => _controller.setType(TransactionType.expense),
            ),
            AppChip(
              label: 'Pemasukan'.tr,
              selected: selected == TransactionType.income,
              onTap: () => _controller.setType(TransactionType.income),
            ),
          ],
        );
      }
      return SizedBox(
        width: double.infinity,
        child: SegmentedButton<TransactionType>(
          showSelectedIcon: false,
          style: _segmentStyle,
          segments: [
            ButtonSegment<TransactionType>(
              value: TransactionType.expense,
              label: Text('Pengeluaran'.tr),
            ),
            ButtonSegment<TransactionType>(
              value: TransactionType.income,
              label: Text('Pemasukan'.tr),
            ),
          ],
          selected: {selected},
          onSelectionChanged: (selection) =>
              _controller.setType(selection.first),
        ),
      );
    });
  }

  Widget _content(BuildContext context) {
    final skin = Skin.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: _typeSwitch(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            10,
            AppSpacing.page,
            10,
          ),
          child: Obx(() {
            _controller.state.value;
            final count = _controller.favoriteCount(
              _controller.selectedType.value,
            );
            return Row(
              children: [
                Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: skin.isDune ? skin.accent : AppColors.favorite,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '@count dari @max favorit · tampil di Beranda'.trParams({
                      'count': '$count',
                      'max': '${CategoryController.maxFavorites}',
                    }),
                    style: skin.body(context, size: 11.5, color: skin.ink2),
                  ),
                ),
              ],
            );
          }),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Obx(_buildList),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(
              builder: (context) => DunePage(
                title: 'Kategori'.tr,
                action: DuneIconButton(
                  icon: DuneIcons.tambah,
                  label: 'Tambah kategori'.tr,
                  onPressed: () => _showAddOrEditForm(),
                ),
                child: DuneCategoryManageView(
                  controller: _controller,
                  onEdit: _showAddOrEditForm,
                  confirmDelete: _askDelete,
                  onDelete: _delete,
                  onFavorite: _toggleFavorite,
                  onMove: _move,
                  subtitle: _duneSubtitle,
                ),
              ),
            ),
          )
        : Scaffold(
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTitleBar(
                    title: 'Daftar kategori'.tr,
                    action: AppBarIconButton(
                      tooltip: 'Tambah kategori'.tr,
                      icon: LucideIcons.plus,
                      onPressed: () => _showAddOrEditForm(),
                    ),
                  ),
                  Expanded(child: _content(context)),
                ],
              ),
            ),
          ),
  );
}
