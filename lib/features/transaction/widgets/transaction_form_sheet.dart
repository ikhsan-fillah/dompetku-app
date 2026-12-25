import 'dart:async';
import '../../../core/widgets/dune/dune_motion.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../category/models/category_model.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/amount_input.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/new_item_signal.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/dune/dune_frames.dart';
import '../../../core/widgets/dune/dune_note_flight.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_slider.dart';
import '../../budget/widgets/dune_budget_form.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../budget/controllers/budget_form_controller.dart';
import '../../budget/models/budget_model.dart';
import '../../receipt/services/receipt_image_picker.dart';
import '../../shell/controllers/main_shell_controller.dart';
import '../../receipt/services/receipt_ocr_service.dart';
import '../../receipt/views/dune_scan_page.dart';
import '../../receipt/views/receipt_review_page.dart';
import '../controllers/transaction_form_controller.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/app_toast.dart';
import '../controllers/transaction_controller.dart';
import '../../budget/controllers/budget_controller.dart';
import '../../../core/widgets/level_shake.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../category/widgets/category_picker.dart';
import 'dune_transaction_form.dart';
import 'dune_provider_overlay.dart';
import 'payment_provider_picker.dart';

/// Membuka sheet tambah/edit transaksi. Mengembalikan true bila tersimpan.
enum FinancialInputMode { expense, income, budget }

FinancialInputMode _lastInputMode = FinancialInputMode.expense;

/// Salinan yang baru dibuat tombol Duplikat, diumumkan setelah lembar tertutup.
TransactionModel? _duplicated;

/// Kabar sesudah Duplikat. [revealCopy] diisi daftar Transaksi: salinan yang
/// tampil di sana digulir ke depan mata (di Dune mendarat dengan gerak
/// terbang) dan bisa diurungkan; yang tersaring ditawari "Lihat", yang
/// melepas saringan dan membuka Bulan ini.
void _announceDuplicate(
  BuildContext context,
  TransactionModel copy, {
  required ThemeData? dune,
  required Future<void> Function(int id)? revealCopy,
}) {
  final controller = Get.find<TransactionController>();
  final id = copy.id!;
  final message = '${copy.title} · ${formatIdr(copy.amount)}';
  final overlayContext = context.mounted ? context : null;
  if (revealCopy != null && !controller.isShown(copy)) {
    Future<void> show() async {
      controller.resetCriteria();
      await controller.setPreset(DateRangePreset.currentMonth);
      await revealCopy(id);
    }

    AppToast.show(
      context: overlayContext,
      title: 'Diduplikat ke hari ini, di luar saringan ini'.tr,
      message: message,
      kind: ToastKind.info,
      actionLabel: 'Lihat'.tr,
      onAction: () => unawaited(show()),
      duration: const Duration(seconds: 5),
    );
    return;
  }
  final note = DuneNote(
    id: id,
    title: copy.title,
    amount: copy.amount,
    isIncome: copy.type == TransactionType.income,
  );
  Future<void> remove() async {
    await controller.delete(id);
  }

  AppToast.show(
    context: overlayContext,
    title: 'Diduplikat ke hari ini'.tr,
    message: message,
    kind: ToastKind.undo,
    actionLabel: 'Urungkan'.tr,
    onAction: () {
      if (dune == null) {
        unawaited(remove());
      } else {
        unawaited(DuneFlight.takeBack(note, remove: remove, theme: dune));
      }
    },
    duration: const Duration(seconds: 5),
  );
  if (revealCopy == null) return;
  final settled = revealCopy(id);
  if (dune == null || !context.mounted) return;
  unawaited(
    DuneFlight.land(context, note, theme: dune, onList: true, after: settled),
  );
}

/// Kabar "Tercatat Rp…" dengan Urungkan lima detik, lalu (di Dune) catatan
/// terbang ke barisnya atau ditangkap tab Transaksi (W13). Urungkan memutar
/// balik terbangnya lalu menghapus catatan; tidak terikat halaman yang
/// membukanya, jadi tetap bekerja setelah pindah halaman.
void _announceCreated(
  BuildContext context,
  ({int id, String title, int amount, bool isIncome}) created, {
  required ThemeData? dune,
}) {
  final note = DuneNote(
    id: created.id,
    title: created.title,
    amount: created.amount,
    isIncome: created.isIncome,
  );
  Future<void> remove() async {
    try {
      await Get.find<TransactionRepository>().delete(note.id);
    } catch (_) {
      return;
    }
    if (Get.isRegistered<DataRefreshService>()) {
      Get.find<DataRefreshService>().bump();
    }
  }

  AppToast.show(
    context: context,
    title: dune == null
        ? (created.isIncome
              ? 'Pemasukan tersimpan'.tr
              : 'Pengeluaran tersimpan'.tr)
        : 'Tercatat @amount'.trParams({'amount': formatIdr(created.amount)}),
    message: dune == null ? null : created.title,
    kind: ToastKind.undo,
    actionLabel: 'Urungkan'.tr,
    onAction: () {
      if (dune == null) {
        unawaited(remove());
      } else {
        unawaited(DuneFlight.takeBack(note, remove: remove, theme: dune));
      }
    },
    duration: const Duration(seconds: 5),
  );
  if (dune == null) return;
  final onList =
      Get.isRegistered<MainShellController>() &&
      Get.find<MainShellController>().tabIndex.value == 1;
  unawaited(DuneFlight.land(context, note, theme: dune, onList: onList));
}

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

  /// Diisi daftar Transaksi: menggulir ke salinan hasil Duplikat.
  Future<void> Function(int id)? revealCopy,
}) async {
  _duplicated = null;
  final requestedMode = initialMode ?? _lastInputMode;
  NewItemSignal.lastCreated = null;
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
  // Dibuka dari tab Anggaran: di Dune berdiri sebagai layar "Buat anggaran".
  final budgetScreen =
      editBudget != null || initialMode == FinancialInputMode.budget;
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
      budgetScreen: budgetScreen,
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
      : await showDuneScreenSheet<bool>(
          context,
          dune: dune,
          dismissResult: false,
          scene: budgetScreen ? DuneScene.anggaran : null,
          builder: (sheetContext) => budgetScreen
              ? body(sheetContext)
              : DuneSheetSurface(translucent: true, child: body(sheetContext)),
        );
  final copy = _duplicated;
  _duplicated = null;
  if (copy != null) {
    _announceDuplicate(
      // ignore: use_build_context_synchronously
      context,
      copy,
      dune: dune,
      revealCopy: revealCopy,
    );
  }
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
    final created = edit == null && mode != FinancialInputMode.budget
        ? NewItemSignal.lastCreated
        : null;
    if (created == null) {
      AppToast.show(
        context: context,
        title: switch (mode) {
          FinancialInputMode.expense => 'Pengeluaran tersimpan'.tr,
          FinancialInputMode.income => 'Pemasukan tersimpan'.tr,
          FinancialInputMode.budget => 'Anggaran tersimpan'.tr,
        },
      );
    } else {
      _announceCreated(context, created, dune: dune);
    }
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
  const _ThousandsFormatter({this.onOverflow});

  /// Dipanggil saat isian ditolak karena melewati [AmountInput.maxDigits].
  final VoidCallback? onOverflow;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > AmountInput.maxDigits) {
      onOverflow?.call();
      // Isian lama dipertahankan: digit berlebih tidak diterima.
      return oldValue;
    }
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
    this.budgetScreen = false,
    this.autoScan,
  });

  final FinancialInputMode initialMode;
  final TransactionModel? editingTransaction;
  final BudgetModel? editingBudget;

  /// Anggaran dibuka dari tab Anggaran: Dune menampilkannya sebagai layar
  /// penuh (L17), bukan lembar Catat.
  final bool budgetScreen;

  /// Bila diisi, pemindaian struk langsung dimulai setelah lembar tampil.
  final ReceiptImageSource? autoScan;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  /// Ubin yang membuka lingkaran penyedia (tema Dune).
  final _providerAnchors = {
    PaymentMethod.eWallet: GlobalKey<DuneProviderAnchorState>(),
    PaymentMethod.bankTransfer: GlobalKey<DuneProviderAnchorState>(),
  };

  late final TransactionFormController _controller =
      Get.find<TransactionFormController>();
  late final TextEditingController _amountField;
  late final TextEditingController _titleField;
  late final TextEditingController _noteField;
  late FinancialInputMode _mode;

  /// Naik tiap kali nominal ditolak karena melewati batas digit.
  final ValueNotifier<int> _rejections = ValueNotifier(0);

  /// Naik tiap kali simpan ditolak karena isian keliru; mengguncang nominal.
  final RxInt _shake = 0.obs;

  /// Data sudah tersimpan; tombol simpan Dune memainkan centang sebelum
  /// lembar menutup. Juga menahan ketukan kedua supaya hanya satu catatan.
  final RxBool _celebrating = false.obs;
  bool _saveInFlight = false;
  late final _formatter = _ThousandsFormatter(onOverflow: _overLimit);

  /// Detail tambahan (Dune): terbuka bila sedang mengubah catatan lama.
  late bool _detailOpen =
      widget.editingTransaction != null || widget.editingBudget != null;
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

  void _overLimit() {
    _rejections.value++;
    final message = 'Nominal paling banyak @count digit.'.trParams({
      'count': '${AmountInput.maxDigits}',
    });
    if (_isBudget) {
      _budgetController?.error.value = message;
    } else {
      _controller.error.value = message;
    }
  }

  @override
  void dispose() {
    _rejections.dispose();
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
    ReceiptScanResult? picked;
    if (source == ReceiptImageSource.camera &&
        DuneTokens.maybeOf(context) != null) {
      // Dune: layar Pindai sendiri. Ditutup tanpa foto = kembali ke Catat
      // dengan isian utuh; kamera gagal = pemindai lama.
      final outcome = await showDuneScanner(context);
      if (!mounted || outcome.result == DuneScanResult.cancelled) return;
      picked = outcome.result == DuneScanResult.captured
          ? await _controller.scanReceiptFile(outcome.path!)
          : await _controller.scanReceipt(source);
    } else {
      picked = await _controller.scanReceipt(source);
    }
    final result = picked;
    if (!mounted || result == null) return;
    final saved = await Navigator.of(context).push<bool>(
      duneRoute<bool>(
        () => ReceiptReviewPage(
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
    // Ketuk dua kali cepat tidak boleh membuat dua salinan.
    if (_saveInFlight) return;
    _saveInFlight = true;
    final copy = await Get.find<TransactionController>().duplicate(transaction);
    _duplicated = copy;
    if (!mounted) return;
    Navigator.of(context).pop(false);
    if (copy == null) {
      AppToast.show(title: 'Gagal menggandakan.'.tr, kind: ToastKind.error);
    }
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
    // Ketuk dua kali cepat tidak boleh membuat dua catatan.
    if (_saveInFlight || _celebrating.value) return;
    _saveInFlight = true;
    try {
      final ok = _isBudget
          ? await _budgetController?.save() ?? false
          : await _controller.save();
      if (!mounted) return;
      if (!ok) {
        _shake.value++;
        return;
      }
      // Data sudah di database; geraknya menyusul sebelum lembar menutup.
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (Skin.of(context).isDune && !reduce) {
        _celebrating.value = true;
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (!mounted) return;
      }
      Navigator.of(context).pop(true);
    } finally {
      _saveInFlight = false;
    }
  }

  Future<void> _saveBranch(_SaveBranch branch) async {
    final ok = branch == _SaveBranch.another
        ? await _controller.saveAndAddAnother()
        : await _controller.saveAsDraft();
    if (!mounted) return;
    if (!ok) {
      _shake.value++;
      return;
    }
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

  /// "Lainnya" di lingkaran penyedia: nama ketikan sendiri.
  Future<void> _otherProvider(PaymentMethod method) async {
    final name = await PaymentProviderPicker.askName(
      context,
      method: method,
      selected: _controller.paymentMethod.value == method
          ? _controller.paymentProvider.value
          : null,
    );
    if (name != null && mounted) _controller.choosePayment(method, name);
  }

  /// Ubin metode di Catat Dune. E-wallet dan Transfer membuka lingkaran
  /// penyedia; metodenya baru tersimpan saat penyedia dipilih.
  Widget _duneMethodTile(PaymentMethod method, PaymentMethod? current) {
    Widget tile(BuildContext context, VoidCallback onTap) => DuneChoiceTile(
      tileKey: ValueKey('method-${method.name}'),
      width: double.infinity,
      height: 86,
      labelSize: 12,
      label: _paymentLabel(method),
      selected: current == method,
      glyph: _methodGlyph(context, method),
      onTap: onTap,
    );
    final anchor = _providerAnchors[method];
    if (anchor == null) {
      return Builder(
        builder: (context) =>
            tile(context, () => _controller.choosePayment(method)),
      );
    }
    return DuneProviderAnchor(
      key: anchor,
      method: method,
      selected: current == method ? _controller.paymentProvider.value : null,
      onSelect: (key) => _controller.choosePayment(method, key),
      onOther: () => _otherProvider(method),
      builder: tile,
    );
  }

  Widget _methodGlyph(BuildContext context, PaymentMethod method) {
    final tokens = DuneTokens.of(context);
    final provider = _controller.paymentProvider.value;
    final hasLogo =
        provider != null &&
        _controller.paymentMethod.value == method &&
        (method == PaymentMethod.eWallet ||
            method == PaymentMethod.bankTransfer);
    if (hasLogo) {
      final known = PaymentProvider.byKey(provider);
      return ProviderLogo(
        name: known?.name ?? provider,
        asset: known?.logoAsset,
        size: 30,
      );
    }
    return Icon(
      switch (method) {
        PaymentMethod.cash => LucideIcons.banknote300,
        PaymentMethod.qris => LucideIcons.qrCode300,
        PaymentMethod.eWallet => DuneIcons.dompet,
        PaymentMethod.bankTransfer => DuneIcons.transfer,
        PaymentMethod.debitCard ||
        PaymentMethod.creditCard => LucideIcons.creditCard300,
        PaymentMethod.other => LucideIcons.ellipsis300,
      },
      size: 22,
      color: tokens.text,
    );
  }

  /// Lembar Catat bertema Dune (L09): susunan, ubin, dan tombolnya mengikuti
  /// prototipe. Isian dan aturannya sama dengan tampilan klasik.
  Widget _buildDune(BuildContext context) {
    if (_isBudget && widget.budgetScreen && _budgetController != null) {
      return _buildDuneBudget(context);
    }
    final c = _controller;
    final skin = Skin.of(context);
    final tokens = DuneTokens.of(context);
    final screen = MediaQuery.sizeOf(context);
    final scanning = c.scanning.value;
    const pad = EdgeInsets.symmetric(horizontal: 21);
    String title() {
      // Dibaca di dalam Obx; jenis ikut menentukan judul saat mengedit.
      final type = c.type.value;
      return _isBudget
          ? (_isEditing ? 'Edit anggaran'.tr : 'Catat keuangan'.tr)
          : _isEditing
          ? type == TransactionType.income
                ? 'Edit pemasukan'.tr
                : 'Edit pengeluaran'.tr
          : 'Catat keuangan'.tr;
    }

    final canScan = !_isEditing && !_isBudget;
    // Lembar mulai di y 96; yang kosong di antara isi dan tombol simpan
    // dibiarkan, tombolnya tetap di dasar.
    return SizedBox(
      // 20 untuk pegangan lembar, lalu jarak aman bawah di luar isi.
      height:
          screen.height - 96 - 20 - MediaQuery.viewPaddingOf(context).bottom,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 10, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: pad,
                    child: Row(
                      children: [
                        Expanded(
                          child: Obx(
                            () => Semantics(
                              header: true,
                              child: Text(
                                title(),
                                style: DuneText.title(
                                  context,
                                  size: 19,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ),
                        if (canScan) ...[
                          Obx(
                            () => DuneRoundButton(
                              icon: DuneIcons.galeri,
                              tooltip: 'Dari galeri'.tr,
                              onPressed: c.scanning.value || c.saving.value
                                  ? null
                                  : () => _scanReceipt(
                                      ReceiptImageSource.gallery,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Obx(
                            () => DuneRoundButton(
                              icon: DuneIcons.pindai,
                              tooltip: 'Scan struk'.tr,
                              busy: c.scanning.value,
                              onPressed: c.scanning.value || c.saving.value
                                  ? null
                                  : () =>
                                        _scanReceipt(ReceiptImageSource.camera),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        DuneRoundButton(
                          icon: DuneIcons.tutup,
                          tooltip: 'Tutup'.tr,
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(padding: pad, child: _duneKindSwitch(context)),
                  const SizedBox(height: 22),
                  Padding(
                    padding: pad,
                    child: Obx(() {
                      final color = _isBudget
                          ? (_budgetController?.error.value == null
                                ? skin.ink
                                : skin.alert)
                          : c.type.value == TransactionType.expense
                          ? skin.spend
                          : skin.earn;
                      return ErrorShake(
                        trigger: _shake.value,
                        child: DuneAmountField(
                          controller: _amountField,
                          color: color,
                          label: _isBudget
                              ? 'Batas anggaran (IDR)'.tr
                              : 'Jumlah (IDR)'.tr,
                          inputFormatters: [_formatter],
                          rejections: _rejections,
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
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  if (_isBudget && _budgetController != null)
                    Padding(padding: pad, child: _budgetSection(context))
                  else
                    Center(
                      child: Obx(() {
                        final date = c.date.value;
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        return DuneDateChip(
                          label: date == today
                              ? 'Hari ini, @date'.trParams({
                                  'date': DateLabel.shortDay(date),
                                })
                              : DateLabel.shortDay(date),
                          onTap: _pickDate,
                        );
                      }),
                    ),
                  const SizedBox(height: 16),
                  Padding(padding: pad, child: DuneFormLabel('Kategori'.tr)),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 84,
                    child: Obx(() {
                      final options = _isBudget
                          ? _budgetController?.availableCategories.toList() ??
                                const <CategoryModel>[]
                          : c.availableCategories.toList();
                      final selected = _isBudget
                          ? _budgetController?.categoryId.value
                          : c.categoryId.value;
                      if (options.isEmpty) {
                        return Padding(
                          padding: pad,
                          child: Text(
                            'Belum ada kategori untuk jenis ini.'.tr,
                            style: DuneText.body(
                              context,
                              size: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: pad,
                        itemCount: options.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 4),
                        itemBuilder: (context, i) {
                          final category = options[i];
                          final color = DuneCategory.color(
                            tokens,
                            category.colorValue,
                          );
                          return DuneChoiceTile(
                            tileKey: ValueKey('category-choice-${category.id}'),
                            label: category.displayName,
                            selected: category.id == selected,
                            glyph: Icon(
                              DuneCategory.icon(category.iconKey),
                              size: 22,
                              color: color,
                            ),
                            onTap: () {
                              if (_isBudget) {
                                _budgetController?.setCategory(category.id!);
                              } else {
                                c.categoryId.value = category.id;
                                c.error.value = null;
                              }
                            },
                          );
                        },
                      );
                    }),
                  ),
                  if (!_isBudget) ...[
                    const SizedBox(height: 10),
                    Padding(
                      padding: pad,
                      child: Obx(() {
                        final method = c.paymentMethod.value;
                        final provider = c.paymentProvider.value;
                        final hasProvider =
                            method == PaymentMethod.eWallet ||
                            method == PaymentMethod.bankTransfer;
                        return DuneFormLabel(
                          'Metode pembayaran'.tr,
                          trailing: hasProvider
                              ? Semantics(
                                  button: true,
                                  label: 'Ganti penyedia pembayaran'.tr,
                                  excludeSemantics: true,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _providerAnchors[method]
                                        ?.currentState
                                        ?.open(),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 44,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            provider == null
                                                ? 'Pilih penyedia'.tr
                                                : (PaymentProvider.byKey(
                                                        provider,
                                                      )?.name ??
                                                      provider),
                                            style: DuneText.body(
                                              context,
                                              size: 13,
                                              weight: FontWeight.w700,
                                              color: tokens.accent,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            LucideIcons.chevronDown300,
                                            size: 16,
                                            color: tokens.accent,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        );
                      }),
                    ),
                    const SizedBox(height: 0),
                    Padding(
                      padding: pad,
                      child: Obx(() {
                        final current = c.paymentMethod.value;
                        // Metode lama (kartu, lainnya) tetap tampil bila
                        // catatannya memakainya.
                        // Urutan Dune: Tunai, QRIS, E-wallet, Transfer.
                        final methods = [
                          PaymentMethod.cash,
                          PaymentMethod.qris,
                          PaymentMethod.eWallet,
                          PaymentMethod.bankTransfer,
                          if (current != null &&
                              !_formMethods.contains(current))
                            current,
                        ];
                        // Dibaca di dalam Obx supaya logo ikut berganti.
                        c.paymentProvider.value;
                        return Row(
                          children: [
                            for (var i = 0; i < methods.length; i++) ...[
                              if (i > 0) const SizedBox(width: 4),
                              Expanded(
                                child: _duneMethodTile(methods[i], current),
                              ),
                            ],
                          ],
                        );
                      }),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Padding(
                    padding: pad,
                    child: ListenableBuilder(
                      listenable: Listenable.merge([_titleField, _noteField]),
                      builder: (context, _) {
                        final summary = [
                          _titleField.text.trim(),
                          _noteField.text.trim(),
                        ].where((e) => e.isNotEmpty).join(', ');
                        return DuneDetailCard(
                          title: 'Detail tambahan'.tr,
                          summary: summary.isEmpty
                              ? (_isBudget
                                    ? 'Nama dan catatan anggaran'.tr
                                    : 'Nama dan catatan'.tr)
                              : summary,
                          open: _detailOpen,
                          onToggle: () =>
                              setState(() => _detailOpen = !_detailOpen),
                          children: [
                            const SizedBox(height: 4),
                            DuneFieldBox(
                              controller: _titleField,
                              icon: LucideIcons.pencil300,
                              hint: _isBudget
                                  ? 'Nama anggaran (opsional)'.tr
                                  : 'Nama (opsional), contoh: Makan siang'.tr,
                              onChanged: (value) => _isBudget
                                  ? _budgetController?.name.value = value
                                  : c.title.value = value,
                            ),
                            const SizedBox(height: 10),
                            DuneFieldBox(
                              controller: _noteField,
                              icon: LucideIcons.fileText300,
                              hint: 'Catatan (opsional)'.tr,
                              action: TextInputAction.done,
                              onChanged: (value) => _isBudget
                                  ? _budgetController?.note.value = value
                                  : c.note.value = value,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (widget.editingTransaction != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: pad,
                      child: AppButton(
                        kind: AppButtonKind.outline,
                        label: 'Duplikat transaksi ini'.tr,
                        icon: LucideIcons.copy,
                        onPressed: _duplicate,
                      ),
                    ),
                  ],
                  if (widget.editingBudget != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: pad,
                      child: AppButton(
                        kind: AppButtonKind.outline,
                        label: 'Arsipkan anggaran ini'.tr,
                        icon: LucideIcons.archive,
                        onPressed: _archiveBudget,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              // Prototipe: 34 dari dasar layar; sisanya dari jarak aman sistem.
              math.max(10, 34 - MediaQuery.viewPaddingOf(context).bottom),
            ),
            child: Obx(() {
              final message = _isBudget
                  ? _budgetController?.error.value
                  : c.error.value;
              final saving = _isBudget
                  ? _budgetController?.saving.value ?? false
                  : c.saving.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: DuneText.body(
                          context,
                          size: 12,
                          weight: FontWeight.w700,
                          color: tokens.danger,
                        ),
                      ),
                    ),
                  DuneSaveBar(
                    label: _isBudget
                        ? (_isEditing
                              ? 'Simpan perubahan'.tr
                              : 'Simpan anggaran'.tr)
                        : _isEditing
                        ? 'Simpan perubahan'.tr
                        : (c.amount ?? 0) <= 0
                        ? 'Isi jumlah dulu'.tr
                        : 'Simpan transaksi'.tr,
                    loading: saving,
                    done: _celebrating.value,
                    onSave: _isBudget || !scanning ? _save : null,
                    actions: !_isEditing && !_isBudget
                        ? [
                            DuneSaveAction(
                              label: 'Simpan dan tambah lagi'.tr,
                              icon: DuneIcons.tambah,
                              actionKey: const Key('save-another'),
                              onTap: () => _saveBranch(_SaveBranch.another),
                            ),
                            DuneSaveAction(
                              label: 'Simpan sebagai draf'.tr,
                              icon: DuneIcons.draf,
                              actionKey: const Key('save-draft'),
                              onTap: () => _saveBranch(_SaveBranch.draft),
                            ),
                          ]
                        : const [],
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _duneKindSwitch(BuildContext context) {
    final skin = Skin.of(context);
    final tokens = DuneTokens.of(context);
    return DuneKindSwitch<FinancialInputMode>(
      selected: _mode,
      onChanged: _changeMode,
      options: [
        DuneKindOption(
          value: FinancialInputMode.expense,
          label: 'Pengeluaran'.tr,
          icon: DuneIcons.keluar,
          iconColor: skin.spend,
        ),
        DuneKindOption(
          value: FinancialInputMode.income,
          label: 'Pemasukan'.tr,
          icon: DuneIcons.masuk,
          iconColor: skin.earn,
        ),
        DuneKindOption(
          value: FinancialInputMode.budget,
          label: 'Anggaran'.tr,
          icon: DuneIcons.anggaran,
          iconColor: tokens.accent,
        ),
      ],
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickBudgetCategory() async {
    final budget = _budgetController;
    if (budget == null) return;
    await showSkinSheet<void>(
      context,
      (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Kategori pengeluaran'.tr,
                style: DuneText.title(sheetContext, size: 19),
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Obx(() {
                final tokens = DuneTokens.of(sheetContext);
                final selected = budget.categoryId.value;
                return ListView(
                  shrinkWrap: true,
                  children: [
                    for (final category in budget.availableCategories)
                      DunePress(
                        onTap: () {
                          budget.setCategory(category.id!);
                          Navigator.of(sheetContext).pop();
                        },
                        child: Semantics(
                          button: true,
                          selected: category.id == selected,
                          child: SizedBox(
                            height: 52,
                            child: Row(
                              children: [
                                Icon(
                                  DuneCategory.icon(category.iconKey),
                                  size: 22,
                                  color: DuneCategory.color(
                                    tokens,
                                    category.colorValue,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    category.displayName,
                                    style: DuneText.body(
                                      sheetContext,
                                      size: 16,
                                      weight: FontWeight.w600,
                                      color: tokens.text,
                                    ),
                                  ),
                                ),
                                if (category.id == selected)
                                  Icon(
                                    DuneIcons.centang,
                                    size: 20,
                                    color: tokens.accent,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// Layar "Buat anggaran" bertema Dune (L17): jam pasir kecil yang mengikuti
  /// penggeser, batas, nama, kategori, periode, dan tombol simpan di dasar.
  /// Isian dan aturannya sama dengan tampilan klasik.
  Widget _buildDuneBudget(BuildContext context) {
    final budget = _budgetController!;
    final tokens = DuneTokens.of(context);
    final mq = MediaQuery.of(context);
    // Prototipe menaruh isi di bawah bilah status setinggi 44.
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    const sliderMin = 200000;
    const sliderMax = 1000000;
    final width = mq.size.width;
    final boxWidth = (width - 40 - 10) / 2;
    return SizedBox(
      height: mq.size.height - mq.viewInsets.bottom,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: SizedBox(
                height: 800 + inset,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: 10,
                      top: 86 + inset,
                      child: Obx(() {
                        final value = (budget.amount ?? 0).clamp(0, sliderMax);
                        return DuneFrames.hourglass(
                          value: value / sliderMax,
                          width: 170,
                          semanticLabel: null,
                        );
                      }),
                    ),
                    Positioned(
                      left: 8,
                      top: 47 + inset,
                      child: DuneBackButton(
                        label: 'Kembali'.tr,
                        onTap: () => Navigator.of(context).pop(false),
                      ),
                    ),
                    Positioned(
                      left: 62,
                      top: 57 + inset,
                      right: 20,
                      child: Semantics(
                        header: true,
                        child: Text(
                          _isEditing ? 'Edit anggaran'.tr : 'Buat anggaran'.tr,
                          style: DuneText.body(
                            context,
                            size: 19,
                            weight: FontWeight.w700,
                            color: tokens.text,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      top: 172 + inset,
                      width: 206,
                      child: Obx(
                        () => DuneAmountField(
                          leading: true,
                          controller: _amountField,
                          color: budget.error.value == null
                              ? tokens.text
                              : tokens.danger,
                          label: 'Batas anggaran'.tr,
                          inputFormatters: [_formatter],
                          rejections: _rejections,
                          onChanged: (value) {
                            budget.amountDigits.value = value.replaceAll(
                              '.',
                              '',
                            );
                            budget.syncCeiling();
                            budget.error.value = null;
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      left: 36,
                      top: 273 + inset,
                      width: 182,
                      child: Obx(
                        () => DuneSlider(
                          value: budget.amount ?? sliderMin,
                          min: sliderMin,
                          max: sliderMax,
                          step: BudgetFormController.sliderStep,
                          marker: budget.previousLimit.value,
                          semanticLabel: 'Geser batas anggaran'.tr,
                          semanticValue: formatIdr(budget.amount ?? 0),
                          onChanged: (next) {
                            budget.setLimitFromSlider(next.toDouble());
                            _amountField.text = _groupDigits(
                              budget.amountDigits.value,
                            );
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      top: 343 + inset,
                      width: 206,
                      child: Obx(() {
                        final previous = budget.previousLimit.value;
                        if (previous == null) return const SizedBox.shrink();
                        final diff = (budget.amount ?? 0) - previous;
                        final text = diff == 0
                            ? 'Sama dengan bulan lalu'.tr
                            : diff > 0
                            ? '@amount di atas bulan lalu'.trParams({
                                'amount': formatIdr(diff),
                              })
                            : '@amount di bawah bulan lalu'.trParams({
                                'amount': formatIdr(-diff),
                              });
                        return Semantics(
                          button: diff != 0,
                          child: GestureDetector(
                            onTap: diff == 0
                                ? null
                                : () {
                                    budget.usePreviousLimit();
                                    _amountField.text = _groupDigits(
                                      budget.amountDigits.value,
                                    );
                                  },
                            child: Text(
                              text,
                              style: DuneText.body(
                                context,
                                size: 13,
                                weight: FontWeight.w400,
                                color: tokens.isDay
                                    ? const Color(0xFF432E1E)
                                    : const Color(0xFFD8C4A6),
                                height: 1.4,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 398 + inset,
                      child: DuneBudgetField(
                        icon: LucideIcons.pencil300,
                        label: 'Nama anggaran'.tr,
                        child: TextField(
                          controller: _titleField,
                          onChanged: (value) => budget.name.value = value,
                          textInputAction: TextInputAction.next,
                          cursorColor: tokens.accent,
                          style: DuneText.body(
                            context,
                            size: 16,
                            weight: FontWeight.w600,
                            color: tokens.text,
                            height: 1.3,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isCollapsed: true,
                            filled: false,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 470 + inset,
                      child: Obx(() {
                        final selected = budget.categoryId.value;
                        final category = budget.availableCategories
                            .where((c) => c.id == selected)
                            .firstOrNull;
                        return DuneBudgetField(
                          icon: category == null
                              ? DuneIcons.anggaran
                              : DuneCategory.icon(category.iconKey),
                          iconColor: category == null
                              ? null
                              : DuneCategory.color(tokens, category.colorValue),
                          label: 'Kategori pengeluaran'.tr,
                          onTap: _pickBudgetCategory,
                          trailing: Icon(
                            LucideIcons.chevronDown300,
                            size: 20,
                            color: tokens.textSoft,
                          ),
                          child: Text(
                            category?.displayName ?? 'Pilih kategori'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 16,
                              weight: FontWeight.w600,
                              color: tokens.text,
                              height: 1.3,
                            ),
                          ),
                        );
                      }),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 556 + inset,
                      child: Obx(
                        () => DuneBudgetSection(
                          'Periode'.tr,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DuneBudgetLink(
                                label: 'Bulan ini'.tr,
                                selected:
                                    budget.selectedPreset.value ==
                                    BudgetPeriodPreset.currentMonth,
                                onTap: () => budget.setPreset(
                                  BudgetPeriodPreset.currentMonth,
                                ),
                              ),
                              DuneBudgetLink(
                                label: 'Bulan depan'.tr,
                                selected:
                                    budget.selectedPreset.value ==
                                    BudgetPeriodPreset.nextMonth,
                                onTap: () => budget.setPreset(
                                  BudgetPeriodPreset.nextMonth,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 585 + inset,
                      child: Obx(
                        () => Row(
                          children: [
                            SizedBox(
                              width: boxWidth,
                              child: DuneBudgetDateBox(
                                label: 'Mulai'.tr,
                                value: _fmtDate(budget.startDate.value),
                                onTap: () => _pickBudgetDate(true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: boxWidth,
                              child: DuneBudgetDateBox(
                                label: 'Selesai'.tr,
                                value: _fmtDate(budget.endDate.value),
                                onTap: () => _pickBudgetDate(false),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 665 + inset,
                      child: DuneBudgetField(
                        icon: LucideIcons.fileText300,
                        label: 'Catatan (opsional)'.tr,
                        child: TextField(
                          controller: _noteField,
                          onChanged: (value) => budget.note.value = value,
                          textInputAction: TextInputAction.done,
                          cursorColor: tokens.accent,
                          style: DuneText.body(
                            context,
                            size: 16,
                            weight: FontWeight.w600,
                            color: tokens.text,
                            height: 1.3,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isCollapsed: true,
                            filled: false,
                          ),
                        ),
                      ),
                    ),
                    if (widget.editingBudget != null)
                      Positioned(
                        left: 20,
                        right: 20,
                        top: 735 + inset,
                        child: Center(
                          child: DuneBudgetLink(
                            label: 'Arsipkan anggaran ini'.tr,
                            onTap: _archiveBudget,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              math.max(10, 26 - mq.viewPadding.bottom),
            ),
            child: Obx(() {
              final message = budget.error.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: DuneText.body(
                          context,
                          size: 12,
                          weight: FontWeight.w700,
                          color: tokens.danger,
                        ),
                      ),
                    ),
                  DuneSaveBar(
                    label: 'Simpan'.tr,
                    loading: budget.saving.value,
                    done: _celebrating.value,
                    onSave: _save,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Penggeser batas, periode, dan tanggal anggaran. Dipakai kedua tema.
  Widget _budgetSection(BuildContext context) {
    final budgetC = _budgetController!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() {
          final budget = budgetC;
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
                    _amountField.text = _groupDigits(budget.amountDigits.value);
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
            selected: budgetC.selectedPreset.value,
            onSelect: budgetC.setPreset,
          ),
        ),
        const SizedBox(height: 10),
        Obx(
          () => _BudgetDates(
            start: budgetC.startDate.value,
            end: budgetC.endDate.value,
            onPickStart: () => _pickBudgetDate(true),
            onPickEnd: () => _pickBudgetDate(false),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final skin = Skin.of(context);
    if (skin.isDune) return _buildDune(context);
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
              return ErrorShake(
                trigger: _shake.value,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: TextField(
                    controller: _amountField,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [_formatter],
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
                      prefixStyle: skin.display(
                        context,
                        size: 36,
                        color: color,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            if (_isBudget && _budgetController != null)
              _budgetSection(context)
            else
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
