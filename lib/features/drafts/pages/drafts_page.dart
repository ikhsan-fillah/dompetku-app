import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../category/models/category_model.dart';
import '../../category/widgets/category_picker.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../controllers/draft_controller.dart';
import '../models/draft_model.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/app_compact_button.dart';

/// Lembar Ubah draf (nama, nominal, kategori) lalu konfirmasi. Dipakai dari
/// kartu draf dan dari tombol "Pilih kategori" di notifikasi.
Future<void> openEditDraft(
  BuildContext context,
  DraftController controller,
  DraftModel draft,
) async {
  final categories = await controller.expenseCategories(kind: draft.kind);
  if (!context.mounted) return;
  final result = await showSkinSheet<_DraftEdit>(
    context,
    (_) => _EditDraftSheet(draft: draft, categories: categories),
    dragHandle: true,
  );
  if (result == null || !context.mounted) return;
  final saved = await controller.editAndConfirm(
    draft,
    amount: result.amount,
    merchant: result.merchant,
    categoryId: result.categoryId,
  );
  if (!saved && context.mounted) {
    AppToast.show(
      context: context,
      title: controller.error.value ?? 'Gagal menyimpan perubahan.'.tr,
      kind: ToastKind.error,
    );
  }
}

/// Daftar draft hasil deteksi. Confirm, Edit (lewat Confirm), atau Dismiss.
/// Argumen `editDraftId` (dari notifikasi) langsung membuka Ubah draf.
class DraftsPage extends StatefulWidget {
  const DraftsPage({super.key});

  @override
  State<DraftsPage> createState() => _DraftsPageState();
}

class _DraftsPageState extends State<DraftsPage> {
  Worker? _autoEdit;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    final id = args is Map ? args['editDraftId'] as int? : null;
    if (id == null) return;
    final controller = Get.find<DraftController>();
    void open(ResourceState<List<DraftModel>> state) {
      final draft = state.data?.where((d) => d.id == id).firstOrNull;
      if (draft == null || !mounted) return;
      _autoEdit?.dispose();
      _autoEdit = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openEditDraft(context, controller, draft);
      });
    }

    if (controller.state.value.status == ResourceStatus.success) {
      open(controller.state.value);
    } else {
      _autoEdit = ever(controller.state, open);
    }
  }

  @override
  void dispose() {
    _autoEdit?.dispose();
    super.dispose();
  }

  Future<void> _confirmAll(
    BuildContext context,
    DraftController controller,
  ) async {
    final result = await controller.confirmAll();
    if (!context.mounted) return;
    AppToast.show(
      context: context,
      title: '@count draf dikonfirmasi'.trParams({
        'count': '${result.confirmed}',
      }),
      message: result.skipped == 0
          ? null
          : '@count draf belum berkategori, konfirmasi satu per satu.'.trParams(
              {'count': '${result.skipped}'},
            ),
      kind: result.skipped == 0 ? ToastKind.success : ToastKind.info,
    );
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(builder: _duneBody),
          )
        : _classicBody(context),
  );

  Widget _duneBody(BuildContext context) {
    final controller = Get.find<DraftController>();
    final tokens = DuneTokens.of(context);
    return DunePage(
      scene: DuneScene.draf,
      title: 'Draf'.tr,
      child: Obx(() {
        final state = controller.state.value;
        switch (state.status) {
          case ResourceStatus.idle:
          case ResourceStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case ResourceStatus.error:
            return Center(
              child: DuneMessage(
                icon: DuneIcons.peringatan,
                title: state.message ?? 'Gagal memuat draf.'.tr,
                action: DuneButton(
                  label: 'Coba lagi'.tr,
                  onPressed: controller.load,
                ),
              ),
            );
          case ResourceStatus.empty:
            return Center(
              child: DuneMessage(
                icon: DuneIcons.draf,
                title: 'Belum ada draf'.tr,
                message:
                    'Belum ada draf. Pembayaran yang terdeteksi akan muncul di sini.'
                        .tr,
              ),
            );
          case ResourceStatus.success:
            final items = state.data ?? const <DraftModel>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                if (items.length > 1) ...[
                  DuneButton(
                    label: 'Konfirmasi semua'.tr,
                    icon: DuneIcons.centang,
                    kind: DuneButtonKind.ghost,
                    onPressed: () => _confirmAll(context, controller),
                  ),
                  const SizedBox(height: 12),
                ],
                _DraftStack(drafts: items, controller: controller),
                const SizedBox(height: 12),
                Text(
                  'Teks notifikasi mentah tidak pernah disimpan.'.tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 12,
                    color: tokens.textMuted,
                  ),
                ),
              ],
            );
        }
      }),
    );
  }

  Widget _classicBody(BuildContext context) {
    final controller = Get.find<DraftController>();
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Obx(() {
              final count = controller.state.value.data?.length ?? 0;
              return AppTitleBar(
                title: 'Draf'.tr,
                // Setinggi tombol kembali, gaya sama dengan Konfirmasi kartu.
                action: count > 1
                    ? AppCompactButton(
                        label: 'Konfirmasi semua'.tr,
                        icon: LucideIcons.checkCheck,
                        onPressed: () => _confirmAll(context, controller),
                      )
                    : null,
              );
            }),
            Expanded(
              child: Obx(() {
                final state = controller.state.value;
                switch (state.status) {
                  case ResourceStatus.idle:
                  case ResourceStatus.loading:
                    return const Center(child: CircularProgressIndicator());
                  case ResourceStatus.error:
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.message ?? 'Gagal memuat draf.'.tr,
                            style: AppText.body(color: AppColors.spend),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Coba lagi'.tr,
                            expand: false,
                            onPressed: controller.load,
                          ),
                        ],
                      ),
                    );
                  case ResourceStatus.empty:
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Belum ada draf. Pembayaran yang terdeteksi akan muncul di sini.'
                              .tr,
                          textAlign: TextAlign.center,
                          style: AppText.body(size: 13, color: AppColors.mut),
                        ),
                      ),
                    );
                  case ResourceStatus.success:
                    final items = state.data ?? const <DraftModel>[];
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _DraftStack(drafts: items, controller: controller),
                        const SizedBox(height: 12),
                        Text(
                          'Teks notifikasi mentah tidak pernah disimpan.'.tr,
                          textAlign: TextAlign.center,
                          style: AppText.body(size: 11, color: AppColors.mut),
                        ),
                      ],
                    );
                }
              }),
            ),
          ],
        ),
      ),
    );
  }
}

/// Waktu notifikasi terbaca; tanggal ini yang dipakai transaksinya.
String _draftWhen(DraftModel draft) {
  final at = draft.detectedAt.toLocal();
  final time =
      '${at.hour.toString().padLeft(2, '0')}.'
      '${at.minute.toString().padLeft(2, '0')}';
  return '${DateLabel.relativeDay(at)} · $time';
}

/// Lembar pilih kategori (ikon + nama). Mengembalikan id, atau null bila
/// dibatalkan. Dipakai kartu draf, rantai konfirmasi, dan chip kategori.
Future<int?> pickDraftCategory(
  BuildContext context,
  DraftController controller,
  DraftModel draft,
) async {
  final categories = await controller.expenseCategories(kind: draft.kind);
  if (!context.mounted) return null;
  return showSkinSheet<int>(context, (sheetContext) {
    final skin = Skin.of(sheetContext);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.page,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih kategori'.tr,
            style: skin.display(sheetContext, size: 22),
          ),
          const SizedBox(height: 4),
          Text(
            '@amount · @when'.trParams({
              'amount': formatIdr(draft.amount),
              'when': _draftWhen(draft),
            }),
            style: skin.body(sheetContext, size: 12.5, color: skin.mut),
          ),
          const SizedBox(height: 16),
          CategoryPicker(
            options: categories,
            selected: draft.categoryId,
            wrap: true,
            onSelect: (id) => Navigator.of(sheetContext).pop(id),
          ),
        ],
      ),
    );
  }, dragHandle: true);
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft});

  final DraftModel draft;

  String get _when => _draftWhen(draft);

  void _showError(BuildContext context, String message) {
    AppToast.show(context: context, title: message, kind: ToastKind.error);
  }

  /// Draf dengan kategori terisi; meminta lewat lembar bila belum ada.
  /// Null bila pengguna membatalkan pemilihan.
  Future<DraftModel?> resolveCategory(
    BuildContext context,
    DraftController controller,
  ) async {
    if (draft.categoryId != null) return draft;
    final categoryId = await pickDraftCategory(context, controller, draft);
    return categoryId == null ? null : draft.copyWith(categoryId: categoryId);
  }

  Future<bool> _confirm(
    BuildContext context,
    DraftController controller,
  ) async {
    final target = await resolveCategory(context, controller);
    if (target == null) return false;
    final ok = await controller.confirm(target);
    if (!ok && context.mounted) {
      _showError(
        context,
        controller.error.value ?? 'Gagal mengonfirmasi. Coba lagi.'.tr,
      );
    }
    return ok;
  }

  /// Ubah nama, nominal, dan kategori dalam satu lembar bawah (seperti
  /// Catat Keuangan, bisa digeser turun untuk menutup), lalu konfirmasi.
  Future<void> _edit(BuildContext context, DraftController controller) =>
      openEditDraft(context, controller, draft);

  /// Chip kategori di kartu: ketuk untuk mengganti tanpa membuka Edit.
  Widget _categoryChip(BuildContext context, DraftController controller) =>
      Obx(() {
        final category = controller.categoryOf(draft);
        final label = category?.displayName ?? 'Belum berkategori'.tr;
        Future<void> change() async {
          final id = await pickDraftCategory(context, controller, draft);
          if (id == null || id == draft.categoryId) return;
          final ok = await controller.changeCategory(draft, id);
          if (!ok && context.mounted) {
            _showError(
              context,
              controller.error.value ?? 'Gagal menyimpan perubahan.'.tr,
            );
          }
        }

        final skin = Skin.of(context);
        return Align(
          alignment: Alignment.centerLeft,
          child: skin.isDune
              ? DuneChip(
                  key: const Key('draft-category'),
                  label: label,
                  icon: DuneIcons.kategori,
                  selected: category == null,
                  onTap: change,
                )
              : AppChip(
                  key: const Key('draft-category'),
                  label: label,
                  selected: category == null,
                  onTap: change,
                ),
        );
      });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DraftController>();
    final skin = Skin.of(context);
    final income = draft.kind == TransactionType.income;
    final sign = income ? '+' : '−';
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                draft.source.tr,
                style: skin.body(context, size: 11, color: skin.mut),
              ),
            ),
            Icon(LucideIcons.clock, size: 12, color: skin.mut),
            const SizedBox(width: 4),
            Text(_when, style: skin.mono(context, size: 11, color: skin.mut)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$sign ${formatIdr(draft.amount)}',
          style: skin.isDune
              ? DuneText.amount(
                  context,
                  size: 24,
                  color: income ? DuneTokens.of(context).earn : null,
                )
              : AppText.mono(size: 14, color: AppColors.ink),
        ),
        if (draft.merchant != null) ...[
          const SizedBox(height: 2),
          Text(draft.merchant!, style: skin.body(context, size: 13)),
        ],
        const SizedBox(height: 8),
        _categoryChip(context, controller),
        const SizedBox(height: 6),
        if (skin.isDune) ...[
          DuneButton(
            label: 'Konfirmasi'.tr,
            icon: DuneIcons.centang,
            onPressed: () => _confirm(context, controller),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DuneButton(
                  label: 'Edit'.tr,
                  icon: DuneIcons.ubah,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => _edit(context, controller),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DuneButton(
                  label: 'Abaikan'.tr,
                  icon: DuneIcons.tutup,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => dismissDraftWithUndo(controller, draft),
                ),
              ),
            ],
          ),
        ] else
          // Semua tombol berlatar dan setinggi tombol app bar: aksi utama
          // hitam, aksi pendamping abu kertas.
          Row(
            children: [
              Expanded(
                child: AppCompactButton(
                  label: 'Konfirmasi'.tr,
                  icon: LucideIcons.check,
                  expand: true,
                  onPressed: () => _confirm(context, controller),
                ),
              ),
              const SizedBox(width: 6),
              AppCompactButton(
                label: 'Edit'.tr,
                icon: LucideIcons.pencil,
                kind: AppCompactButtonKind.soft,
                onPressed: () => _edit(context, controller),
              ),
              const SizedBox(width: 6),
              AppCompactButton(
                label: 'Abaikan'.tr,
                icon: LucideIcons.x,
                kind: AppCompactButtonKind.soft,
                foreground: AppColors.ink2,
                onPressed: () => dismissDraftWithUndo(controller, draft),
              ),
            ],
          ),
      ],
    );
    if (skin.isDune) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DunePanel(child: content),
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: content,
    );
  }
}

/// Hasil lembar Ubah draf.
class _DraftEdit {
  const _DraftEdit({
    required this.merchant,
    required this.amount,
    required this.categoryId,
  });

  final String merchant;
  final int amount;
  final int categoryId;
}

/// Lembar Ubah draf: nama, nominal, dan kategori langsung di satu tempat.
/// Tombol simpan aktif setelah nominal valid dan kategori dipilih.
class _EditDraftSheet extends StatefulWidget {
  const _EditDraftSheet({required this.draft, required this.categories});

  final DraftModel draft;
  final List<CategoryModel> categories;

  @override
  State<_EditDraftSheet> createState() => _EditDraftSheetState();
}

class _EditDraftSheetState extends State<_EditDraftSheet> {
  late final _name = TextEditingController(text: widget.draft.merchant ?? '');
  late final _amount = TextEditingController(
    text: formatIdrPlain(widget.draft.amount),
  );
  late int? _categoryId = widget.draft.categoryId;

  int? get _value =>
      int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final value = _value;
    final categoryId = _categoryId;
    final valid = value != null && value > 0 && categoryId != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ubah draf'.tr, style: skin.display(context, size: 22)),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: 'Nama'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [_Thousands()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Jumlah (IDR)'.tr,
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Kategori'.tr,
            style: skin.body(
              context,
              size: 12,
              weight: FontWeight.w700,
              color: skin.ink2,
            ),
          ),
          const SizedBox(height: 8),
          CategoryPicker(
            options: widget.categories,
            selected: categoryId,
            onSelect: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  kind: AppButtonKind.outline,
                  label: 'Batal'.tr,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Simpan & konfirmasi'.tr,
                  onPressed: valid
                      ? () => Navigator.of(context).pop(
                          _DraftEdit(
                            merchant: _name.text,
                            amount: value,
                            categoryId: categoryId,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Thousands extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = formatIdrPlain(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Mengabaikan draf lalu menawarkan Urungkan 4 detik. Toast tidak terikat
/// ke kartu karena kartu sudah hilang saat daftar dimuat ulang.
Future<bool> dismissDraftWithUndo(
  DraftController controller,
  DraftModel draft,
) async {
  final ok = await controller.dismiss(draft);
  if (!ok) {
    AppToast.show(
      title: controller.error.value ?? 'Gagal mengabaikan. Coba lagi.'.tr,
      kind: ToastKind.error,
    );
    return false;
  }
  final merchant = draft.merchant;
  AppToast.show(
    title: 'Draf diabaikan'.tr,
    message: [
      if (merchant != null && merchant.isNotEmpty) merchant,
      formatIdr(draft.amount),
    ].join(' · '),
    kind: ToastKind.undo,
    actionLabel: 'Urungkan'.tr,
    onAction: () => controller.restore(draft),
    duration: const Duration(seconds: 4),
  );
  return true;
}

/// Keputusan geser kartu draf.
enum DraftSwipe { none, confirm, dismiss }

/// Jarak geser (px) yang dihitung sebagai keputusan.
const double draftSwipeThreshold = 90;

/// Kanan melewati ambang = konfirmasi, kiri = abaikan, selain itu batal.
DraftSwipe draftSwipeDecision(
  double dx, {
  double threshold = draftSwipeThreshold,
}) {
  if (dx >= threshold) return DraftSwipe.confirm;
  if (dx <= -threshold) return DraftSwipe.dismiss;
  return DraftSwipe.none;
}

/// Putaran kartu (radian) yang mengikuti jarak geser: dx/16 derajat.
double draftSwipeRotation(double dx) => dx / 16 * math.pi / 180;

/// Kekuatan cap 0..1 sebanding jarak geser terhadap ambang.
double draftSwipeProgress(
  double dx, {
  double threshold = draftSwipeThreshold,
}) => (dx.abs() / threshold).clamp(0.0, 1.0);

/// Tumpukan kartu draf. Kartu teratas bisa digeser: kanan = konfirmasi,
/// kiri = abaikan. Dua lapis di belakangnya hanya bayangan; ketuk lapisan
/// itu membawa draf berikutnya ke depan. Tombol di kartu tetap ada.
class _DraftStack extends StatefulWidget {
  const _DraftStack({required this.drafts, required this.controller});

  final List<DraftModel> drafts;
  final DraftController controller;

  @override
  State<_DraftStack> createState() => _DraftStackState();
}

class _DraftStackState extends State<_DraftStack> {
  int _front = 0;

  @override
  Widget build(BuildContext context) {
    final drafts = widget.drafts;
    final n = drafts.length;
    if (n == 0) return const SizedBox.shrink();
    final front = _front % n;
    final top = drafts[front];
    final layers = math.min(3, n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (n > 1)
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              container: true,
              button: true,
              label: 'Draf berikutnya'.tr,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _front = front + 1),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 12, top: 4),
                  child: Text(
                    'Draf @current dari @total'.trParams({
                      'current': '${front + 1}',
                      'total': '$n',
                    }),
                    textAlign: TextAlign.end,
                    style: Skin.of(context).isDune
                        ? DuneText.body(
                            context,
                            size: 12,
                            color: DuneTokens.of(context).textMuted,
                          )
                        : AppText.monoLabel(),
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: 12.0 * (layers - 1)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var k = layers - 1; k >= 1; k--)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: 10,
                  child: Transform.translate(
                    offset: Offset(0, 12.0 * k),
                    child: Transform.scale(
                      scale: 1 - 0.045 * k,
                      alignment: Alignment.bottomCenter,
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _front = front + 1),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Skin.of(context).card,
                              borderRadius: BorderRadius.circular(
                                Skin.of(context).isDune ? 24 : 10,
                              ),
                              border: Border.all(color: Skin.of(context).line),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              _SwipeableDraftCard(
                key: ValueKey('draft-${top.id}'),
                draft: top,
                controller: widget.controller,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SwipeableDraftCard extends StatefulWidget {
  const _SwipeableDraftCard({
    super.key,
    required this.draft,
    required this.controller,
  });

  final DraftModel draft;
  final DraftController controller;

  @override
  State<_SwipeableDraftCard> createState() => _SwipeableDraftCardState();
}

class _SwipeableDraftCardState extends State<_SwipeableDraftCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);
  Tween<double>? _tween;
  Curve _curve = Curves.easeOut;
  double _dx = 0;
  bool _busy = false;
  bool _past = false;

  bool get _reduce => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final tween = _tween;
      if (tween == null) return;
      setState(() => _dx = tween.transform(_curve.transform(_anim.value)));
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _moveTo(double target, Duration duration, Curve curve) async {
    if (!mounted) return;
    if (_reduce || duration == Duration.zero) {
      setState(() => _dx = target);
      return;
    }
    _tween = Tween(begin: _dx, end: target);
    _curve = curve;
    _anim.duration = duration;
    try {
      await _anim.forward(from: 0);
    } on TickerCanceled {
      // Widget dilepas di tengah animasi; tidak ada yang perlu dilakukan.
    }
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_busy) return;
    setState(() => _dx += d.delta.dx);
    final past = _dx.abs() >= draftSwipeThreshold;
    if (past && !_past) AppHaptics.lift();
    _past = past;
  }

  Future<void> _onEnd(DragEndDetails _) async {
    if (_busy) return;
    final decision = draftSwipeDecision(_dx);
    _past = false;
    if (decision == DraftSwipe.none) {
      await _moveTo(0, const Duration(milliseconds: 320), Curves.easeOutBack);
      return;
    }
    _busy = true;
    final width = MediaQuery.sizeOf(context).width;
    final side = decision == DraftSwipe.confirm ? 1.0 : -1.0;
    final card = _DraftCard(draft: widget.draft);
    if (decision == DraftSwipe.confirm) {
      // Kategori dipilih dulu selagi kartu masih di tempat.
      final target = await card.resolveCategory(context, widget.controller);
      if (!mounted) return;
      if (target == null) {
        _busy = false;
        await _moveTo(0, const Duration(milliseconds: 320), Curves.easeOutBack);
        return;
      }
      await _moveTo(
        side * width * 1.1,
        const Duration(milliseconds: 280),
        Curves.easeIn,
      );
      final ok = await widget.controller.confirm(target);
      if (ok) {
        AppHaptics.success();
        return;
      }
      AppToast.show(
        title:
            widget.controller.error.value ??
            'Gagal mengonfirmasi. Coba lagi.'.tr,
        kind: ToastKind.error,
      );
    } else {
      await _moveTo(
        side * width * 1.1,
        const Duration(milliseconds: 280),
        Curves.easeIn,
      );
      if (!mounted) return;
      final ok = await dismissDraftWithUndo(widget.controller, widget.draft);
      if (ok) return;
    }
    // Gagal: kartu kembali dari sisi tempat ia keluar.
    if (!mounted) return;
    _busy = false;
    await _moveTo(0, const Duration(milliseconds: 320), Curves.easeOutBack);
  }

  @override
  Widget build(BuildContext context) {
    final progress = draftSwipeProgress(_dx);
    final confirming = _dx > 0;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      onHorizontalDragCancel: () {
        if (!_busy) {
          _moveTo(0, const Duration(milliseconds: 320), Curves.easeOutBack);
        }
      },
      child: Transform.translate(
        offset: Offset(_dx, 0),
        child: Transform.rotate(
          angle: draftSwipeRotation(_dx),
          alignment: Alignment.bottomCenter,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _DraftCard(draft: widget.draft),
              if (progress > 0.05)
                Positioned(
                  top: 14,
                  left: confirming ? 14 : null,
                  right: confirming ? null : 14,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: progress,
                      child: Transform.rotate(
                        angle: (confirming ? -1 : 1) * 8 * math.pi / 180,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Skin.of(context).card,
                            border: Border.all(
                              color: confirming
                                  ? Skin.of(context).earn
                                  : Skin.of(context).ink2,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            (confirming ? 'Konfirmasi' : 'Abaikan').tr
                                .toUpperCase(),
                            style: AppText.monoLabel(
                              color: confirming
                                  ? Skin.of(context).earn
                                  : Skin.of(context).ink2,
                              size: 12,
                            ),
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
    );
  }
}
