import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/services/shared_prefs_service.dart';
import '../../../core/utils/new_item_signal.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/utils/amount_input.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../../drafts/models/draft_model.dart';
import '../../drafts/repositories/draft_repository.dart';
import '../../receipt/services/receipt_image_picker.dart';
import '../../receipt/services/receipt_ocr_service.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';

/// State dan aturan form tambah/edit transaksi.
/// Isian awal form Catat Keuangan.
class TransactionPrefill {
  const TransactionPrefill({
    required this.title,
    required this.amount,
    this.categoryId,
  });

  final String title;
  final int amount;
  final int? categoryId;
}

class TransactionFormController extends GetxController {
  TransactionFormController(
    this._transactions,
    this._categories, {
    ReceiptImagePicker? imagePicker,
    required ReceiptOcrService ocr,
    DraftRepository? drafts,
    SharedPrefsService? preferences,
  }) : _imagePicker = imagePicker ?? DeviceReceiptImagePicker(),
       _ocr = ocr,
       _drafts = drafts,
       _preferences = preferences;

  final SharedPrefsService? _preferences;
  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final ReceiptImagePicker _imagePicker;
  final ReceiptOcrService _ocr;
  final DraftRepository? _drafts;

  final type = TransactionType.expense.obs;
  final amountDigits = ''.obs;
  final categoryId = Rxn<int>();
  final paymentMethod = Rxn<PaymentMethod>(PaymentMethod.cash);

  /// Kunci aplikasi/bank, atau nama ketikan sendiri. Hanya berarti untuk
  /// e-wallet dan transfer; metode lain selalu `null`.
  final paymentProvider = RxnString();
  final date = _day(DateTime.now()).obs;
  final title = ''.obs;
  final note = ''.obs;
  final error = Rxn<String>();
  final saving = false.obs;
  final scanning = false.obs;
  final categories = <CategoryModel>[].obs;

  TransactionModel? _editing;

  bool get isEditing => _editing != null;

  int? get amount => AmountInput.parse(amountDigits.value);

  List<CategoryModel> get availableCategories =>
      categories.where((c) => c.type == type.value && !c.isArchived).toList();

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  void _reset(TransactionType initialType) {
    _editing = null;
    type.value = initialType;
    amountDigits.value = '';
    categoryId.value = null;
    paymentMethod.value = PaymentMethod.cash;
    paymentProvider.value = null;
    date.value = _day(DateTime.now());
    title.value = '';
    note.value = '';
    error.value = null;
    saving.value = false;
    scanning.value = false;
  }

  Future<void> _loadCategories() async {
    try {
      categories.assignAll(await _categories.getAll());
    } catch (_) {
      error.value = 'Gagal memuat kategori.'.tr;
    }
  }

  void _selectDefaultCategory() {
    final options = availableCategories;
    if (options.isEmpty) {
      categoryId.value = null;
      return;
    }
    final favorite = options.where((c) => c.isFavorite);
    categoryId.value =
        (favorite.isNotEmpty ? favorite.first : options.first).id;
  }

  /// Form baru. [prefill] mengisi judul, nominal, dan kategori (mis. dari
  /// notifikasi transaksi berulang); tanggal tetap hari ini.
  Future<void> startNew({
    TransactionType initialType = TransactionType.expense,
    TransactionPrefill? prefill,
  }) async {
    _reset(initialType);
    await _loadCategories();
    _selectDefaultCategory();
    await _restoreLastPayment();
    if (prefill == null) return;
    title.value = prefill.title;
    if (prefill.amount > 0) amountDigits.value = prefill.amount.toString();
    final category = prefill.categoryId;
    if (category != null && availableCategories.any((c) => c.id == category)) {
      categoryId.value = category;
    }
  }

  /// Memilih lagi metode (dan penyedia) dari catatan terakhir. Nilai yang
  /// tidak dikenal diabaikan, jadi metode tetap Tunai.
  Future<void> _restoreLastPayment() async {
    try {
      final saved = await _preferences?.getLastPayment();
      if (saved == null) return;
      final parts = saved.split('|');
      final method = PaymentMethod.values
          .where((m) => m.name == parts.first)
          .firstOrNull;
      if (method == null) return;
      choosePayment(
        method,
        parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null,
      );
    } catch (_) {
      // Ingatan metode hanya kemudahan; gagal membaca tidak boleh menghalangi.
    }
  }

  Future<void> _rememberPayment() async {
    try {
      await _preferences?.setLastPayment(
        '${paymentMethod.value?.name ?? ''}|${paymentProvider.value ?? ''}',
      );
    } catch (_) {}
  }

  Future<void> startEdit(TransactionModel transaction) async {
    _reset(transaction.type);
    _editing = transaction;
    amountDigits.value = transaction.amount.toString();
    categoryId.value = transaction.categoryId;
    paymentMethod.value = transaction.paymentMethod;
    paymentProvider.value = transaction.paymentProvider;
    date.value = _day(transaction.transactionDate);
    title.value = transaction.title;
    note.value = transaction.note ?? '';
    await _loadCategories();
  }

  void setType(TransactionType value) {
    if (type.value == value) return;
    type.value = value;
    error.value = null;
    _selectDefaultCategory();
  }

  /// Memilih metode. Penyedia dikosongkan bila metodenya tidak punya
  /// penyedia (Tunai, QRIS, Lainnya) atau bila tidak diberikan.
  void choosePayment(PaymentMethod method, [String? provider]) {
    paymentMethod.value = method;
    final hasProvider =
        method == PaymentMethod.eWallet || method == PaymentMethod.bankTransfer;
    final trimmed = provider?.trim();
    paymentProvider.value = hasProvider && trimmed != null && trimmed.isNotEmpty
        ? trimmed
        : null;
    error.value = null;
  }

  void pressKey(String key) {
    amountDigits.value = AmountInput.apply(amountDigits.value, key);
    error.value = null;
  }

  void setDate(DateTime value) {
    final chosen = _day(value);
    final today = _day(DateTime.now());
    date.value = chosen.isAfter(today) ? today : chosen;
    error.value = null;
  }

  /// Memilih gambar lalu mengisi kandidat OCR. Foto tidak disimpan.
  Future<ReceiptScanResult?> scanReceipt(ReceiptImageSource source) async {
    if (scanning.value || saving.value) return null;
    error.value = null;
    try {
      final path = await _imagePicker.pick(source);
      if (path == null) return null;
      return await _scanImage(path);
    } catch (_) {
      error.value = 'Tidak dapat membuka kamera atau galeri.'.tr;
      return null;
    }
  }

  /// Membaca struk dari gambar yang sudah diambil (pemindai Dune). Sama
  /// dengan [scanReceipt] setelah gambarnya dipilih.
  Future<ReceiptScanResult?> scanReceiptFile(String path) async {
    if (scanning.value || saving.value) return null;
    error.value = null;
    try {
      return await _scanImage(path);
    } catch (_) {
      error.value = 'Tidak dapat membuka kamera atau galeri.'.tr;
      return null;
    }
  }

  /// Memproses foto kamera yang tertunda bila Android menghentikan aplikasi.
  Future<ReceiptScanResult?> recoverLostReceipt() async {
    if (scanning.value || saving.value) return null;
    try {
      final path = await _imagePicker.recoverLostImage();
      if (path == null) return null;
      return await _scanImage(path);
    } catch (_) {
      return null;
    }
  }

  Future<ReceiptScanResult> _scanImage(String path) async {
    scanning.value = true;
    try {
      final result = await _ocr.scan(path);
      if (!result.isSuccess) {
        error.value = result.message;
        return result;
      }
      final receipt = result.receipt!;
      if (receipt.total != null && receipt.total! > 0) {
        amountDigits.value = receipt.total.toString();
      }
      if (receipt.date != null) setDate(receipt.date!);
      if (receipt.merchant != null && receipt.merchant!.trim().isNotEmpty) {
        title.value = receipt.merchant!.trim();
      }
      return result;
    } finally {
      scanning.value = false;
    }
  }

  String? _validate(int? value) {
    if (value == null || value <= 0) return 'Nominal harus lebih dari nol.'.tr;
    if (categoryId.value == null) return 'Pilih kategori dulu.'.tr;
    return null;
  }

  DateTime _timestampFor(DateTime chosenDay) {
    final original = _editing?.transactionDate.toLocal();
    final clock = original ?? DateTime.now();
    return DateTime(
      chosenDay.year,
      chosenDay.month,
      chosenDay.day,
      clock.hour,
      clock.minute,
    );
  }

  /// Menyimpan transaksi. Mengembalikan true bila berhasil.
  Future<bool> save() => _persist();

  /// Menyimpan transaksi baru, lalu mengosongkan jumlah, nama, dan catatan.
  /// Tanggal, jenis, dan metode tetap, untuk mencatat beberapa belanja
  /// berturut-turut.
  Future<bool> saveAndAddAnother() async {
    if (isEditing) return false;
    if (!await _persist()) return false;
    amountDigits.value = '';
    title.value = '';
    note.value = '';
    error.value = null;
    return true;
  }

  /// Menyimpan isian sebagai draf manual, tanpa syarat kategori, supaya bisa
  /// dilengkapi nanti di Draf.
  Future<bool> saveAsDraft() async {
    final drafts = _drafts;
    final value = amount;
    if (value == null || value <= 0) {
      error.value = 'Nominal harus lebih dari nol.'.tr;
      return false;
    }
    if (drafts == null || isEditing) return false;
    saving.value = true;
    try {
      final merchant = title.value.trim();
      final noteText = note.value.trim();
      final at = _timestampFor(date.value);
      await drafts.insertIfNew(
        DraftModel(
          source: 'Manual',
          kind: type.value,
          amount: value,
          merchant: merchant.isEmpty ? null : merchant,
          categoryId: categoryId.value,
          paymentMethod: paymentMethod.value,
          paymentProvider: paymentProvider.value,
          note: noteText.isEmpty ? null : noteText,
          detectedAt: at,
          dedupeKey: 'manual:${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      if (Get.isRegistered<DataRefreshService>()) {
        Get.find<DataRefreshService>().bump();
      }
      return true;
    } catch (_) {
      error.value = 'Gagal menyimpan draf.'.tr;
      return false;
    } finally {
      saving.value = false;
    }
  }

  Future<bool> _persist() async {
    final value = amount;
    final problem = _validate(value);
    if (problem != null) {
      error.value = problem;
      return false;
    }
    saving.value = true;
    try {
      var categoryName = 'Transaksi'.tr;
      for (final category in categories) {
        if (category.id == categoryId.value) {
          categoryName = category.displayName;
        }
      }
      final titleText = title.value.trim();
      final noteText = note.value.trim();
      final now = DateTime.now();
      final model = TransactionModel(
        id: _editing?.id,
        type: type.value,
        title: titleText.isEmpty ? categoryName : titleText,
        amount: value!,
        transactionDate: _timestampFor(date.value),
        categoryId: categoryId.value!,
        merchantOrSource: _editing?.merchantOrSource,
        paymentMethod: paymentMethod.value,
        paymentProvider: paymentProvider.value,
        note: noteText.isEmpty ? null : noteText,
        receiptPath: _editing?.receiptPath,
        createdAt: _editing?.createdAt ?? now,
        updatedAt: now,
      );
      if (_editing == null) {
        final newId = await _transactions.insert(model);
        NewItemSignal.markTransaction(newId);
        NewItemSignal.lastCreated = (
          id: newId,
          title: model.title,
          amount: model.amount,
          isIncome: model.type == TransactionType.income,
        );
        await _rememberPayment();
      } else {
        await _transactions.update(model);
      }
      if (Get.isRegistered<DataRefreshService>()) {
        Get.find<DataRefreshService>().bump();
      }
      return true;
    } catch (_) {
      error.value = 'Gagal menyimpan transaksi.'.tr;
      return false;
    } finally {
      saving.value = false;
    }
  }

  @override
  void onClose() {
    _ocr.dispose();
    super.onClose();
  }
}
