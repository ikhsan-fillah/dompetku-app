import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../budget/controllers/budget_form_controller.dart';
import '../../budget/models/budget_model.dart';
import '../../receipt/services/receipt_image_picker.dart';
import '../../receipt/services/receipt_ocr_service.dart';
import '../../receipt/views/receipt_review_page.dart';
import '../controllers/transaction_form_controller.dart';
import '../models/transaction_model.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/app_toast.dart';
import '../controllers/transaction_controller.dart';
import '../../budget/controllers/budget_controller.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../category/widgets/category_picker.dart';
import 'payment_provider_picker.dart';

/// Membuka sheet tambah/edit transaksi. Mengembalikan true bila tersimpan.
enum FinancialInputMode { expense, income, budget }

FinancialInputMode _lastInputMode = FinancialInputMode.expense;

Future<bool> showTransactionSheet(
  BuildContext context, {
  TransactionModel? edit,
  BudgetModel? editBudget,
  FinancialInputMode? initialMode,
  TransactionPrefill? prefill,

  /// Langsung membuka pemindaian struk begitu lembar terbuka.
  ReceiptImageSource? autoScan,

  /// Metode yang sudah terpilih saat lembar terbuka (mis. Transfer dari menu
  /// tombol tambah). Hanya untuk catatan baru.
  PaymentMethod? paymentMethod,
}) async {
  final requestedMode = initialMode ?? _lastInputMode;
  final controller = Get.find<TransactionFormController>();
  final budgetController = Get.isRegistered<BudgetFormController>()
      ? Get.find<BudgetFormController>()
      : null;
  if (editBudget != null) {
    if (budgetController == null) return false;
    await budgetController.startEdit(editBudget);
  } else if (edit != null) {
    await controller.startEdit(edit);
  } else {
    if (requestedMode == FinancialInputMode.budget) {
      if (budgetController == null) return false;
      await budgetController.startNew();
    } else {
      await controller.startNew(
        initialType: requestedMode == FinancialInputMode.income
            ? TransactionType.income
            : TransactionType.expense,
        prefill: prefill,
      );
      if (paymentMethod != null) controller.choosePayment(paymentMethod);
    }
  }
  if (!context.mounted) return false;
  // Dune bila halaman pemanggil sudah Dune, atau (dari tombol + di cangkang)
  // bila pengguna memilih tema Dune.
  ThemeData? dune;
  if (DuneTokens.maybeOf(context) != null) {
    dune = Theme.of(context);
  } else if (Get.isRegistered<AppearanceService>()) {
    final appearance = Get.find<AppearanceService>().current;
    if (appearance.isDune) {
      dune = appearance == Appearance.duneDay ? DuneTheme.day : DuneTheme.night;
    }
  }
  Widget body(BuildContext sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: TransactionFormSheet(
      initialMode: editBudget != null
          ? FinancialInputMode.budget
          : edit != null
          ? edit.type == TransactionType.income
                ? FinancialInputMode.income
                : FinancialInputMode.expense
          : requestedMode,
      editingTransaction: edit,
      editingBudget: editBudget,
      autoScan: autoScan,
    ),
  );
  final saved = dune == null
      ? await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          backgroundColor: AppColors.card,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
            side: BorderSide(color: AppColors.line),
          ),
          builder: body,
        )
      : await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          barrierColor: const Color(0xA6100A06),
          builder: (sheetContext) => Theme(
            data: dune!,
            child: DuneSheetSurface(child: body(sheetContext)),
          ),
        );
  if (saved == true && edit == null && editBudget == null) {
    _lastInputMode = requestedMode;
  }
  if (saved == true && context.mounted) {
    final mode = editBudget != null
        ? FinancialInputMode.budget
        : edit != null
        ? (edit.type == TransactionType.income
              ? FinancialInputMode.income
              : FinancialInputMode.expense)
        : requestedMode;
    AppToast.show(
      context: context,
      title: switch (mode) {
        FinancialInputMode.expense => 'Pengeluaran tersimpan'.tr,
        FinancialInputMode.income => 'Pemasukan tersimpan'.tr,
        FinancialInputMode.budget => 'Anggaran tersimpan'.tr,
      },
    );
  }
  return saved == true;
}

/// Metode yang bisa dipilih di form. Kartu debit, kartu kredit, dan lainnya
/// tidak ditawarkan lagi, tetapi catatan lama yang memakainya tetap utuh.
const _formMethods = [
  PaymentMethod.cash,
  PaymentMethod.eWallet,
  PaymentMethod.qris,
  PaymentMethod.bankTransfer,
];

String _paymentLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => 'Tunai'.tr,
  PaymentMethod.eWallet => 'E-wallet'.tr,
  PaymentMethod.qris => 'QRIS'.tr,
  PaymentMethod.bankTransfer => 'Transfer'.tr,
  PaymentMethod.debitCard => 'Kartu debit'.tr,
  PaymentMethod.creditCard => 'Kartu kredit'.tr,
  PaymentMethod.other => 'Lainnya'.tr,
};

String _groupDigits(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Memformat input angka dengan pemisah ribuan (1.250.000).
class _ThousandsFormatter extends TextInputFormatter {
  const _ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = _groupDigits(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    required this.initialMode,
    this.editingTransaction,
    this.editingBudget,
    this.autoScan,
  });

  final FinancialInputMode initialMode;
  final TransactionModel? editingTransaction;
  final BudgetModel? editingBudget;

  /// Bila diisi, pemindaian struk langsung dimulai setelah lembar tampil.
  final ReceiptImageSource? autoScan;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  late final TransactionFormController _controller =
      Get.find<TransactionFormController>();
  late final TextEditingController _amountField;
  late final TextEditingController _titleField;
  late final TextEditingController _noteField;
  late FinancialInputMode _mode;
  late final BudgetFormController? _budgetController =
      Get.isRegistered<BudgetFormController>()
      ? Get.find<BudgetFormController>()
      : null;

  bool get _isEditing =>
      widget.editingTransaction != null || widget.editingBudget != null;
  bool get _isBudget => _mode == FinancialInputMode.budget;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final amountDigits = _isBudget
        ? _budgetController?.amountDigits.value ?? ''
        : _controller.amountDigits.value;
    final title = _isBudget
        ? _budgetController?.name.value ?? ''
        : _controller.title.value;
    final note = _isBudget
        ? _budgetController?.note.value ?? ''
        : _controller.note.value;
    _amountField = TextEditingController(text: _groupDigits(amountDigits));
    _titleField = TextEditingController(text: title);
    _noteField = TextEditingController(text: note);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final result = await _controller.recoverLostReceipt();
      if (!mounted || result == null) return;
      _applyOcrResult(result);
    });
    final autoScan = widget.autoScan;
    if (autoScan != null && !_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scanReceipt(autoScan));
      });
    }
  }

  @override
  void dispose() {
    _amountField.dispose();
    _titleField.dispose();
    _noteField.dispose();
    super.dispose();
  }

  void _changeMode(FinancialInputMode mode) {
    if (_isEditing || mode == _mode) return;
    final budget = _budgetController;
    final amount = _isBudget
        ? budget?.amountDigits.value ?? ''
        : _controller.amountDigits.value;
    final title = _isBudget
        ? budget?.name.value ?? ''
        : _controller.title.value;
    final note = _isBudget ? budget?.note.value ?? '' : _controller.note.value;
    if (mode == FinancialInputMode.budget) {
      if (budget == null) return;
      budget.amountDigits.value = amount;
      budget.name.value = title;
      budget.note.value = note;
      budget.error.value = null;
      // Lembar bisa dibuka dari tab Pengeluaran, jadi kategori anggaran belum
      // tentu pernah dimuat.
      budget.ensureCategories();
    } else {
      _controller.amountDigits.value = amount;
      _controller.title.value = title;
      _controller.note.value = note;
      _controller.setType(
        mode == FinancialInputMode.income
            ? TransactionType.income
            : TransactionType.expense,
      );
    }
    setState(() {
      _mode = mode;
      _amountField.text = _groupDigits(amount);
      _titleField.text = title;
      _noteField.text = note;
    });
  }

  Future<void> _pickDate() async {
    if (_isBudget) return;
    final picked = await showAppDatePicker(
      context,
      initialDate: _controller.date.value,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) _controller.setDate(picked);
  }

  /// Tanggal mulai dan selesai anggaran dipilih bersama di kalender rentang,
  /// sama seperti periode kustom di Beranda. [start] menentukan kolom aktif.
  Future<void> _pickBudgetDate(bool start) async {
    final budget = _budgetController;
    if (budget == null) return;
    final picked = await showAppDateRangePicker(
      context,
      initialRange: DateTimeRange(
        start: budget.startDate.value,
        end: budget.endDate.value,
      ),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      editEnd: !start,
      title: 'Periode anggaran'.tr,
    );
    if (picked != null) {
      budget.setDates(start: picked.start, end: picked.end);
    }
  }

  Future<void> _scanReceipt(ReceiptImageSource source) async {
    final result = await _controller.scanReceipt(source);
    if (!mounted || result == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReceiptReviewPage(
          scanResult: result,
          initialMerchant: result.receipt?.merchant,
          initialDate: result.receipt?.date,
          initialTotal: result.receipt?.total,
          onRetake: () => _scanReceipt(ReceiptImageSource.camera),
        ),
      ),
    );
    if (saved == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _applyOcrResult(ReceiptScanResult result) {
    if (!result.isSuccess) return;
    _amountField.text = _groupDigits(_controller.amountDigits.value);
    _titleField.value = TextEditingValue(
      text: _controller.title.value,
      selection: TextSelection.collapsed(
        offset: _controller.title.value.length,
      ),
    );
    AppToast.show(
      context: context,
      title: result.receipt!.isComplete
          ? 'Data struk terisi. Periksa sebelum menyimpan.'.tr
          : 'Sebagian data struk terisi. Lengkapi dan periksa kembali.'.tr,
      kind: ToastKind.info,
    );
  }

  /// Aksi ketiga transaksi (selain Edit dan Hapus) ada di lembar Edit.
  Future<void> _duplicate() async {
    final transaction = widget.editingTransaction;
    if (transaction == null || !Get.isRegistered<TransactionController>()) {
      return;
    }
    final ok = await Get.find<TransactionController>().duplicate(transaction);
    if (!mounted) return;
    Navigator.of(context).pop(false);
    AppToast.show(
      title: ok
          ? 'Transaksi diduplikat ke hari ini'.tr
          : 'Gagal menggandakan.'.tr,
      kind: ok ? ToastKind.success : ToastKind.error,
    );
  }

  /// Aksi ketiga anggaran: arsipkan, dengan Urungkan.
  Future<void> _archiveBudget() async {
    final budget = widget.editingBudget;
    final id = budget?.id;
    if (id == null || !Get.isRegistered<BudgetController>()) return;
    final controller = Get.find<BudgetController>();
    final ok = await controller.archive(id);
    if (!mounted) return;
    Navigator.of(context).pop(false);
    if (!ok) return;
    AppToast.show(
      title: 'Anggaran diarsipkan'.tr,
      message: budget!.name,
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => controller.restore(id),
      duration: const Duration(seconds: 4),
    );
  }

  Future<void> _save() async {
    final ok = _isBudget
        ? await _budgetController?.save() ?? false
        : await _controller.save();
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _saveBranch(_SaveBranch branch) async {
    final ok = branch == _SaveBranch.another
        ? await _controller.saveAndAddAnother()
        : await _controller.saveAsDraft();
    if (!ok || !mounted) return;
    if (branch == _SaveBranch.draft) {
      Navigator.of(context).pop(false);
      AppToast.show(title: 'Disimpan sebagai draf'.tr, kind: ToastKind.success);
      return;
    }
    setState(() {
      _amountField.clear();
      _titleField.clear();
      _noteField.clear();
    });
    AppToast.show(
      context: context,
      title: 'Tersimpan. Lanjut catat'.tr,
      kind: ToastKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final skin = Skin.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isBudget
                        ? (_isEditing
                              ? 'Edit anggaran'.tr
                              : 'Catat Keuangan'.tr)
                        : _isEditing
                        ? c.type.value == TransactionType.income
                              ? 'Edit pemasukan'.tr
                              : 'Edit pengeluaran'.tr
                        : 'Catat Keuangan'.tr,
                    style: skin.display(context, size: 19),
                  ),
                ),
                if (!_isEditing && !_isBudget)
                  Obx(
                    () => IconButton(
                      tooltip: 'Dari galeri'.tr,
                      onPressed: c.scanning.value || c.saving.value
                          ? null
                          : () => _scanReceipt(ReceiptImageSource.gallery),
                      icon: const Icon(LucideIcons.image, size: 18),
                      color: skin.ink,
                    ),
                  ),
                if (!_isEditing && !_isBudget)
                  Obx(
                    () => IconButton(
                      tooltip: 'Scan struk'.tr,
                      onPressed: c.scanning.value || c.saving.value
                          ? null
                          : () => _scanReceipt(ReceiptImageSource.camera),
                      icon: c.scanning.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.scanLine, size: 18),
                      color: skin.ink,
                    ),
                  ),
                IconButton(
                  tooltip: 'Tutup'.tr,
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(LucideIcons.x, size: 18),
                  color: skin.ink,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _ModeToggle(mode: _mode, onChanged: _changeMode),
            const SizedBox(height: 16),
            Obx(() {
              final color = _isBudget
                  ? (_budgetController?.error.value == null
                        ? skin.ink
                        : skin.alert)
                  : c.type.value == TransactionType.expense
                  ? skin.spend
                  : skin.earn;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextField(
                  controller: _amountField,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: const [_ThousandsFormatter()],
                  onChanged: (value) {
                    final digits = value.replaceAll('.', '');
                    if (_isBudget) {
                      _budgetController?.amountDigits.value = digits;
                      _budgetController?.syncCeiling();
                      _budgetController?.error.value = null;
                    } else {
                      c.amountDigits.value = digits;
                      c.error.value = null;
                    }
                  },
                  style: skin.display(context, size: 36, color: color),
                  decoration: InputDecoration(
                    labelText: _isBudget
                        ? 'Batas anggaran (IDR)'.tr
                        : 'Jumlah (IDR)'.tr,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    floatingLabelAlignment: FloatingLabelAlignment.center,
                    labelStyle: skin.body(context, size: 11, color: skin.mut),
                    hintText: '0',
                    hintStyle: skin.display(
                      context,
                      size: 36,
                      color: skin.line,
                    ),
                    prefixText: 'Rp ',
                    prefixStyle: skin.display(context, size: 36, color: color),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            if (_isBudget && _budgetController != null) ...[
              Obx(() {
                final budget = _budgetController;
                final value = (budget.amount ?? 0).clamp(
                  0,
                  budget.limitCeiling.value,
                );
                final previous = budget.previousLimit.value;
                return Column(
                  children: [
                    Semantics(
                      label: 'Geser batas anggaran'.tr,
                      child: Slider(
                        value: value.toDouble(),
                        max: budget.limitCeiling.value.toDouble(),
                        divisions:
                            budget.limitCeiling.value ~/
                            BudgetFormController.sliderStep,
                        onChanged: (next) {
                          budget.setLimitFromSlider(next);
                          _amountField.text = _groupDigits(
                            budget.amountDigits.value,
                          );
                        },
                      ),
                    ),
                    if (previous != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppChip(
                          label: 'Sama dengan bulan lalu (@amount)'.trParams({
                            'amount': formatIdr(previous),
                          }),
                          selected: budget.amount == previous,
                          onTap: () {
                            budget.usePreviousLimit();
                            _amountField.text = _groupDigits(
                              budget.amountDigits.value,
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 10),
                  ],
                );
              }),
              Obx(
                () => _PeriodSegment(
                  selected: _budgetController.selectedPreset.value,
                  onSelect: _budgetController.setPreset,
                ),
              ),
              const SizedBox(height: 10),
              Obx(
                () => _BudgetDates(
                  start: _budgetController.startDate.value,
                  end: _budgetController.endDate.value,
                  onPickStart: () => _pickBudgetDate(true),
                  onPickEnd: () => _pickBudgetDate(false),
                ),
              ),
            ] else
              Obx(() => _DateRow(date: c.date.value, onTap: _pickDate)),
            _Label('Kategori'.tr),
            Obx(
              () => CategoryPicker(
                // toList() membaca isinya di dalam Obx supaya daftar ikut
                // diperbarui begitu kategori selesai dimuat.
                options: _isBudget
                    ? _budgetController?.availableCategories.toList() ??
                          const []
                    : c.availableCategories.toList(),
                selected: _isBudget
                    ? _budgetController?.categoryId.value
                    : c.categoryId.value,
                onSelect: (id) {
                  if (_isBudget) {
                    _budgetController?.setCategory(id);
                  } else {
                    c.categoryId.value = id;
                    c.error.value = null;
                  }
                },
              ),
            ),
            if (!_isBudget) ...[
              _Label('Metode pembayaran'.tr),
              Obx(() {
                final current = c.paymentMethod.value;
                // Metode lama (kartu, lainnya) tetap tampil bila catatannya
                // memakainya, supaya tidak berubah diam-diam saat diedit.
                final methods = [
                  ..._formMethods,
                  if (current != null && !_formMethods.contains(current))
                    current,
                ];
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      for (final method in methods)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: AppChip(
                            label: _paymentLabel(method),
                            selected: current == method,
                            onTap: () => c.choosePayment(method),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              Obx(() {
                final method = c.paymentMethod.value;
                if (method != PaymentMethod.eWallet &&
                    method != PaymentMethod.bankTransfer) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: PaymentProviderPicker(
                    method: method!,
                    selected: c.paymentProvider.value,
                    onSelect: (key) => c.choosePayment(method, key),
                  ),
                );
              }),
            ],
            const SizedBox(height: 4),
            Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                initiallyExpanded: _isEditing,
                title: Text(
                  'Detail tambahan'.tr,
                  style: skin.body(context, size: 13, weight: FontWeight.w700),
                ),
                subtitle: Text(
                  _isBudget
                      ? 'Nama dan catatan anggaran'.tr
                      : 'Nama dan catatan'.tr,
                  style: skin.body(context, size: 10.5, color: skin.mut),
                ),
                children: [
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _titleField,
                    hint: _isBudget
                        ? 'Nama anggaran (opsional)'.tr
                        : 'Nama (opsional), contoh: Makan siang'.tr,
                    prefixIcon: LucideIcons.pencil,
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => _isBudget
                        ? _budgetController?.name.value = value
                        : c.title.value = value,
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: _noteField,
                    hint: 'Catatan (opsional)'.tr,
                    prefixIcon: LucideIcons.fileText,
                    textInputAction: TextInputAction.done,
                    onChanged: (value) => _isBudget
                        ? _budgetController?.note.value = value
                        : c.note.value = value,
                  ),
                ],
              ),
            ),
            Obx(() {
              final message = _isBudget
                  ? _budgetController?.error.value
                  : c.error.value;
              if (message == null) return const SizedBox(height: 8);
              return Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                child: Text(
                  message,
                  style: skin.body(
                    context,
                    size: 12,
                    weight: FontWeight.w700,
                    color: skin.alert,
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Obx(
                    () => AppButton(
                      label: _isBudget
                          ? (_isEditing
                                ? 'Simpan perubahan'.tr
                                : 'Simpan anggaran'.tr)
                          : (_isEditing
                                ? 'Simpan perubahan'.tr
                                : 'Simpan transaksi'.tr),
                      icon: LucideIcons.check,
                      loading: _isBudget
                          ? _budgetController?.saving.value ?? false
                          : c.saving.value,
                      onPressed: _isBudget
                          ? _save
                          : c.scanning.value
                          ? null
                          : _save,
                    ),
                  ),
                ),
                if (!_isEditing && !_isBudget) ...[
                  const SizedBox(width: 8),
                  PopupMenuButton<_SaveBranch>(
                    key: const Key('save-branch'),
                    tooltip: 'Pilihan simpan lain'.tr,
                    position: PopupMenuPosition.over,
                    onSelected: _saveBranch,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _SaveBranch.another,
                        child: Text('Simpan dan tambah lagi'.tr),
                      ),
                      PopupMenuItem(
                        value: _SaveBranch.draft,
                        child: Text('Simpan sebagai draf'.tr),
                      ),
                    ],
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        border: Border.all(color: skin.line),
                      ),
                      child: Icon(
                        LucideIcons.chevronUp,
                        size: 18,
                        color: skin.ink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (widget.editingTransaction != null) ...[
              const SizedBox(height: 10),
              AppButton(
                kind: AppButtonKind.outline,
                label: 'Duplikat transaksi ini'.tr,
                icon: LucideIcons.copy,
                onPressed: _duplicate,
              ),
            ],
            if (widget.editingBudget != null) ...[
              const SizedBox(height: 10),
              AppButton(
                kind: AppButtonKind.outline,
                label: 'Arsipkan anggaran ini'.tr,
                icon: LucideIcons.archive,
                onPressed: _archiveBudget,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _SaveBranch { another, draft }

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Text(text.toUpperCase(), style: Skin.of(context).label(context)),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final FinancialInputMode mode;
  final ValueChanged<FinancialInputMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return LiftSegmented<FinancialInputMode>(
      selected: mode,
      onChanged: onChanged,
      activeLabelColor: skin.isDune ? const Color(0xFF1A0F08) : Colors.white,
      inactiveLabelColor: skin.mut,
      segments: [
        LiftSegment(
          value: FinancialInputMode.expense,
          label: 'Pengeluaran'.tr,
          color: skin.spend,
        ),
        LiftSegment(
          value: FinancialInputMode.income,
          label: 'Pemasukan'.tr,
          color: skin.earn,
        ),
        LiftSegment(
          value: FinancialInputMode.budget,
          label: 'Anggaran'.tr,
          color: skin.isDune ? skin.ink : AppColors.ink,
        ),
      ],
    );
  }
}

/// Pilihan periode anggaran: dua segmen sama lebar (bulan ini / bulan depan).
/// Tidak ada yang menyala bila tanggal diubah manual.
class _PeriodSegment extends StatelessWidget {
  const _PeriodSegment({required this.selected, required this.onSelect});

  final BudgetPeriodPreset? selected;
  final ValueChanged<BudgetPeriodPreset> onSelect;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final thumb = skin.isDune ? skin.line : AppColors.card;
    return LiftSegmented<BudgetPeriodPreset>(
      selected: selected,
      onChanged: onSelect,
      minHeight: 40,
      verticalPadding: 0,
      labelSize: 13,
      activeLabelColor: skin.ink,
      inactiveLabelColor: skin.ink2,
      inactiveWeight: FontWeight.w600,
      thumbRadius: AppRadius.field - 3,
      thumbBorderColor: skin.line,
      segments: [
        LiftSegment(
          value: BudgetPeriodPreset.currentMonth,
          label: 'Bulan ini'.tr,
          color: thumb,
        ),
        LiftSegment(
          value: BudgetPeriodPreset.nextMonth,
          label: 'Bulan depan'.tr,
          color: thumb,
        ),
      ],
    );
  }
}

/// Tanggal mulai dan selesai dalam satu kartu, masing-masing bisa diketuk.
class _BudgetDates extends StatelessWidget {
  const _BudgetDates({
    required this.start,
    required this.end,
    required this.onPickStart,
    required this.onPickEnd,
  });

  final DateTime start;
  final DateTime end;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Container(
      decoration: BoxDecoration(
        color: skin.card,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: skin.line),
      ),
      child: Row(
        children: [
          Expanded(child: _cell(context, 'Mulai'.tr, start, onPickStart)),
          Icon(LucideIcons.arrowRight, size: 16, color: skin.mut),
          Expanded(child: _cell(context, 'Selesai'.tr, end, onPickEnd)),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    String label,
    DateTime date,
    VoidCallback onTap,
  ) => Semantics(
    button: true,
    label: 'Pilih tanggal, @date'.trParams({
      'date': '$label ${DateLabel.day(date)}',
    }),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.field),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Skin.of(
                context,
              ).body(context, size: 10.5, color: Skin.of(context).ink2),
            ),
            const SizedBox(height: 2),
            Text(
              DateLabel.day(date),
              style: Skin.of(
                context,
              ).body(context, size: 13, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateLabel = date == today
        ? 'Hari ini · @date'.trParams({'date': DateLabel.day(date)})
        : DateLabel.day(date);
    final skin = Skin.of(context);
    return Align(
      alignment: Alignment.center,
      child: Semantics(
        button: true,
        label: 'Pilih tanggal, @date'.trParams({'date': dateLabel}),
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            side: BorderSide(color: skin.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.calendar, size: 14, color: skin.ink),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      dateLabel,
                      textAlign: TextAlign.center,
                      style: skin.body(
                        context,
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: skin.ink,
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
