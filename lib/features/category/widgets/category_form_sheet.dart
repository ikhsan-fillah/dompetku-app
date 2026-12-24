import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import 'dune_category_form.dart';
import '../controllers/category_controller.dart';
import '../models/category_model.dart';
import '../utils/category_icons.dart';
import '../../../core/widgets/app_switch.dart';

Future<bool> showCategorySheet(
  BuildContext context, {
  CategoryModel? category,
}) async {
  // Dune: lembar berdiri seperti satu layar dengan gurun senja di belakang
  // dan pratinjau ikon di atasnya.
  final dune = DuneTokens.maybeOf(context) != null ? Theme.of(context) : null;
  if (dune != null) {
    final saved = await showDuneScreenSheet<bool>(
      context,
      dune: dune,
      dismissResult: false,
      scene: duneCategoryFormScene,
      builder: (_) => CategoryFormSheet(category: category),
    );
    return saved == true;
  }
  final saved = await showSkinSheet<bool>(
    context,
    (_) => CategoryFormSheet(category: category),
    dragHandle: true,
  );
  return saved == true;
}

class CategoryFormSheet extends StatefulWidget {
  const CategoryFormSheet({super.key, this.category});

  final CategoryModel? category;

  @override
  State<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<CategoryFormSheet> {
  static const _colorPalette = <int>[
    0xFF0E5E55,
    0xFF2E6B3C,
    0xFF4C7A3F,
    0xFF6F8A2E,
    0xFF3F7A9E,
    0xFF4E6A8F,
    0xFF8A5A3B,
    0xFF9A5A6A,
    0xFFC4892A,
    0xFFC9743A,
    0xFFB2556A,
    0xFF5B7B6A,
    0xFF9A6A12,
    0xFF64748B,
    0xFF90A4AE,
  ];

  late final TextEditingController _nameController;
  late TransactionType _type;
  late String _iconKey;
  int? _pickedColor;

  /// Warna terpilih; sebelum dipilih, warna awal mengikuti tema.
  int get _colorValue =>
      _pickedColor ??
      (Skin.of(context).isDune ? _dunePalette[4] : _colorPalette.first);

  late bool _isFavorite;
  String? _error;

  @override
  void initState() {
    super.initState();
    final controller = Get.find<CategoryController>();
    _type = widget.category?.type ?? controller.selectedType.value;
    _iconKey = widget.category?.iconKey ?? CategoryIcons.keys.first;
    _pickedColor = widget.category?.colorValue;
    _isFavorite = widget.category?.isFavorite ?? false;
    _nameController = TextEditingController(
      text: widget.category?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Nama kategori wajib diisi.'.tr);
      return;
    }

    final controller = Get.find<CategoryController>();
    final categories = controller.state.value.data ?? const <CategoryModel>[];
    final duplicate = categories.any(
      (item) =>
          item.type == _type &&
          item.id != widget.category?.id &&
          item.displayName.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      setState(() => _error = 'Nama kategori sudah dipakai.'.tr);
      return;
    }
    final nextSortOrder =
        categories.where((item) => item.type == _type).fold<int>(-1, (
          current,
          item,
        ) {
          return item.sortOrder > current ? item.sortOrder : current;
        }) +
        1;
    final category = CategoryModel(
      id: widget.category?.id,
      name:
          (widget.category?.isDefault ?? false) &&
              trimmed == widget.category!.displayName
          ? widget.category!.name
          : trimmed,
      type: _type,
      iconKey: _iconKey,
      colorValue: _colorValue,
      isDefault: widget.category?.isDefault ?? false,
      isFavorite: _isFavorite,
      sortOrder: widget.category?.sortOrder ?? nextSortOrder,
      isArchived: widget.category?.isArchived ?? false,
      createdAt: widget.category?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final ok = await controller.save(category);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _error =
          controller.lastError.value ??
          controller.state.value.message ??
          'Gagal menyimpan kategori.'.tr;
    });
  }

  /// Urutan ikon di tema Dune: sama dengan acuan untuk delapan pertama, sisanya
  /// mengikuti urutan bawaan. Kuncinya tetap kunci yang sama dengan tema klasik.
  static const _duneIconOrder = <String>[
    'restaurant',
    'directions_car',
    'shopping_bag',
    'receipt_long',
    'movie',
    'health_and_safety',
    'payments',
    'school',
  ];

  /// Warna tema Dune, urutan seperti acuan. Disimpan apa adanya; warna
  /// kategori lama yang tidak ada di sini ditandai yang paling dekat.
  static const _dunePalette = <int>[
    0xFFE8862F,
    0xFFD9B26A,
    0xFFC9A06A,
    0xFFB5C46A,
    0xFF7FC8A9,
    0xFF5BB8A6,
    0xFF5AB4E8,
    0xFF7D98E0,
    0xFFB98BD6,
    0xFFE06C9F,
    0xFFEE8460,
    0xFFD9675A,
    0xFFB08A6C,
    0xFFA8A39B,
    0xFF8FA6B5,
  ];

  List<String> get _duneIconKeys => [
    ..._duneIconOrder.where(CategoryIcons.keys.contains),
    ...CategoryIcons.keys.where((key) => !_duneIconOrder.contains(key)),
  ];

  Widget _buildDune(BuildContext context) => DuneCategoryForm(
    title: widget.category == null
        ? 'Tambah kategori'.tr
        : 'Edit kategori'.tr,
    saveLabel: widget.category == null
        ? 'Simpan kategori'.tr
        : 'Perbarui kategori'.tr,
    type: _type,
    onType: widget.category == null
        ? (value) => setState(() => _type = value)
        : null,
    nameController: _nameController,
    error: _error,
    onNameChanged: (_) {
      if (_error != null) setState(() => _error = null);
    },
    isFavorite: _isFavorite,
    onFavorite: (value) => setState(() => _isFavorite = value),
    iconKeys: _duneIconKeys,
    iconKey: _iconKey,
    onIcon: (key) => setState(() => _iconKey = key),
    iconOf: DuneCategory.icon,
    palette: _dunePalette,
    colorValue: _colorValue,
    onColor: (value) => setState(() => _pickedColor = value),
    onSave: _save,
    onClose: () => Navigator.of(context).pop(false),
  );

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    if (skin.isDune) return _buildDune(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.category == null
                        ? 'Tambah kategori'.tr
                        : 'Edit kategori'.tr,
                    style: skin.display(context, size: 19),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup'.tr,
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(LucideIcons.x, color: skin.ink),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<TransactionType>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                backgroundColor: skin.well,
                foregroundColor: skin.mut,
                selectedBackgroundColor: skin.pick,
                selectedForegroundColor: skin.onInk,
                side: BorderSide(color: skin.line),
                textStyle: skin.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.smallButton),
                ),
              ),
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
              selected: {_type},
              onSelectionChanged: widget.category == null
                  ? (selection) => setState(() => _type = selection.first)
                  : null,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _nameController,
              label: 'Nama kategori'.tr,
              hint: 'Contoh: Makan siang'.tr,
              prefixIcon: LucideIcons.tag,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Favorit'.tr,
                    style: skin.body(
                      context,
                      size: 13,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                AppSwitch(
                  value: _isFavorite,
                  onChanged: (value) => setState(() => _isFavorite = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Ikon'.tr, style: skin.label(context)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1,
              children: [
                for (final iconKey in CategoryIcons.keys)
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.smallButton),
                    onTap: () => setState(() => _iconKey = iconKey),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _iconKey == iconKey ? skin.pick : skin.card,
                        borderRadius: BorderRadius.circular(
                          AppRadius.smallButton,
                        ),
                        border: Border.all(
                          color: _iconKey == iconKey ? skin.pick : skin.line,
                        ),
                      ),
                      child: Icon(
                        CategoryIcons.of(iconKey),
                        size: 20,
                        color: _iconKey == iconKey ? skin.onInk : skin.ink,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Warna'.tr, style: skin.label(context)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1,
              children: [
                for (final value in _colorPalette)
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.smallButton),
                    onTap: () => setState(() => _pickedColor = value),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Color(value),
                        borderRadius: BorderRadius.circular(
                          AppRadius.smallButton,
                        ),
                        border: Border.all(
                          color: _colorValue == value
                              ? skin.ink
                              : Colors.transparent,
                          width: _colorValue == value ? 2 : 0,
                        ),
                      ),
                      child: _colorValue == value
                          ? const Icon(
                              LucideIcons.check,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: skin.body(
                  context,
                  size: 12,
                  weight: FontWeight.w700,
                  color: skin.alert,
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppButton(
              label: widget.category == null
                  ? 'Simpan kategori'.tr
                  : 'Perbarui kategori'.tr,
              icon: LucideIcons.check,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
