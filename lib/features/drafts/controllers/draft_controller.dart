import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/state/resource_state.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../../transaction/models/transaction_model.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../models/draft_model.dart';
import '../repositories/draft_repository.dart';

class DraftController extends GetxController {
  DraftController(
    this._drafts,
    this._transactions, {
    CategoryRepository? categories,
  }) : _categories = categories;

  final DraftRepository _drafts;
  final TransactionRepository _transactions;
  final CategoryRepository? _categories;
  final state = const ResourceState<List<DraftModel>>.idle().obs;
  final error = Rxn<String>();

  /// Kategori menurut id, untuk menampilkan namanya di kartu draf.
  final categoryById = <int, CategoryModel>{}.obs;

  /// Selalu membaca [categoryById], supaya aman dipakai di dalam Obx.
  CategoryModel? categoryOf(DraftModel draft) {
    // Tanpa kategori pun peta tetap dibaca, supaya Obx punya yang diamati.
    final known = categoryById.length;
    final id = draft.categoryId;
    return id == null || known == 0 ? null : categoryById[id];
  }

  Future<void> _loadCategories() async {
    final repo =
        _categories ??
        (Get.isRegistered<CategoryRepository>()
            ? Get.find<CategoryRepository>()
            : null);
    if (repo == null) return;
    try {
      final all = await repo.getAll(includeArchived: true);
      categoryById.assignAll({
        for (final category in all)
          if (category.id != null) category.id!: category,
      });
    } catch (_) {
      // Tanpa nama kategori kartu tetap bisa dipakai.
    }
  }

  /// Mengganti kategori draf langsung dari kartunya, tanpa mengonfirmasi.
  Future<bool> changeCategory(DraftModel draft, int categoryId) async {
    try {
      await _drafts.update(draft.copyWith(categoryId: categoryId));
      await load();
      return true;
    } catch (_) {
      error.value = 'Gagal menyimpan perubahan.'.tr;
      return false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    // Muat ulang tidak mengosongkan daftar yang sudah tampil, supaya kartu
    // berikutnya langsung naik tanpa kedipan.
    if (state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      await _loadCategories();
      final items = await _drafts.getPending();
      state.value = items.isEmpty
          ? const ResourceState.empty()
          : ResourceState.success(items);
    } catch (_) {
      state.value = ResourceState.error('Gagal memuat draf.'.tr);
    }
  }

  /// Membuat transaksi dari draft, lalu menandai draft `confirmed`.
  Future<bool> confirm(DraftModel draft) async {
    final id = draft.id;
    final categoryId = draft.categoryId;
    if (id == null) return false;
    if (categoryId == null) {
      error.value = 'Pilih kategori sebelum konfirmasi.'.tr;
      return false;
    }
    error.value = null;
    try {
      await _transactions.insert(_toTransaction(draft, categoryId));
      await _drafts.setStatus(id, DraftStatus.confirmed);
      await _afterChange();
      return true;
    } catch (_) {
      error.value = 'Gagal mengonfirmasi. Coba lagi.'.tr;
      return false;
    }
  }

  /// Ubah nominal, nama, dan kategori, lalu konfirmasi. Tanggal transaksi
  /// tetap waktu notifikasi terbaca, bukan waktu konfirmasi.
  Future<bool> editAndConfirm(
    DraftModel draft, {
    required int amount,
    required String merchant,
    int? categoryId,
  }) async {
    final updated = draft.copyWith(
      amount: amount,
      merchant: merchant,
      categoryId: categoryId,
    );
    try {
      await _drafts.update(updated);
    } catch (_) {
      error.value = 'Gagal menyimpan perubahan.'.tr;
      return false;
    }
    final ok = await confirm(updated);
    if (!ok) await load();
    return ok;
  }

  Future<List<CategoryModel>> expenseCategories({
    required TransactionType kind,
  }) async {
    final repo =
        _categories ??
        (Get.isRegistered<CategoryRepository>()
            ? Get.find<CategoryRepository>()
            : null);
    if (repo == null) return const [];
    final all = await repo.getAll();
    return all.where((c) => c.type == kind && !c.isArchived).toList();
  }

  /// Mengonfirmasi semua draf yang sudah berkategori. Mengembalikan jumlah
  /// yang tercatat dan yang dilewati karena belum punya kategori.
  Future<({int confirmed, int skipped})> confirmAll() async {
    final current = state.value.data ?? const <DraftModel>[];
    var confirmed = 0;
    var skipped = 0;
    for (final draft in current) {
      if (draft.categoryId == null) {
        skipped++;
        continue;
      }
      if (await confirm(draft)) confirmed++;
    }
    return (confirmed: confirmed, skipped: skipped);
  }

  /// Baris tidak dihapus, supaya dedupe_key mencegah deteksi ulang.
  Future<bool> dismiss(DraftModel draft) async {
    final id = draft.id;
    if (id == null) return false;
    try {
      await _drafts.setStatus(id, DraftStatus.dismissed);
      await _afterChange();
      return true;
    } catch (_) {
      error.value = 'Gagal mengabaikan. Coba lagi.'.tr;
      return false;
    }
  }

  /// Mengembalikan draf yang diabaikan ke daftar menunggu (Urungkan).
  Future<bool> restore(DraftModel draft) async {
    final id = draft.id;
    if (id == null) return false;
    try {
      await _drafts.setStatus(id, DraftStatus.pending);
      await _afterChange();
      return true;
    } catch (_) {
      error.value = 'Gagal mengurungkan. Coba lagi.'.tr;
      return false;
    }
  }

  Future<void> _afterChange() async {
    if (Get.isRegistered<DataRefreshService>()) {
      Get.find<DataRefreshService>().bump();
    }
    await load();
  }

  TransactionModel _toTransaction(DraftModel draft, int categoryId) {
    final now = DateTime.now();
    final merchant = draft.merchant?.trim();
    final payment = paymentFromSource(
      draft.source,
      method: draft.paymentMethod,
    );
    return TransactionModel(
      type: draft.kind,
      title: (merchant == null || merchant.isEmpty) ? draft.source : merchant,
      amount: draft.amount,
      transactionDate: draft.detectedAt.toLocal(),
      categoryId: categoryId,
      merchantOrSource: merchant ?? draft.source,
      paymentMethod: payment.method,
      paymentProvider: draft.paymentProvider ?? payment.provider,
      note: draft.note,
      createdAt: now,
      updatedAt: now,
    );
  }
}
