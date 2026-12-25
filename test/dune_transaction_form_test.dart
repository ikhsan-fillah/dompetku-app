import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/widgets/motion.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/widgets/dune_provider_ring.dart';
import 'package:dompetku_app/features/transaction/widgets/dune_transaction_form.dart';
import 'package:dompetku_app/features/transaction/widgets/payment_provider_picker.dart';
import 'package:dompetku_app/features/transaction/widgets/transaction_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:dompetku_app/core/widgets/dune/dune_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 12, 19, 12);

class _Transactions implements TransactionRepository {
  final inserted = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    inserted.add(transaction);
    return 1;
  }

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name, TransactionType type) => CategoryModel(
  id: id,
  name: name,
  type: type,
  iconKey: 'restaurant',
  colorValue: 0xFFE57373,
  isDefault: false,
  isFavorite: false,
  sortOrder: id,
  isArchived: false,
  createdAt: _now,
  updatedAt: _now,
);

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(1, 'Makanan', TransactionType.expense),
    _cat(2, 'Transportasi', TransactionType.expense),
    _cat(3, 'Gaji', TransactionType.income),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ocr implements ReceiptTextRecognizer {
  @override
  Future<String> recognize(String imagePath) async => '';

  @override
  Future<void> dispose() async {}
}

Future<_Transactions> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Appearance appearance = Appearance.duneNight,
  bool animate = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  await Get.put(AppearanceService(SharedPrefsService())).select(appearance);
  final repository = _Transactions();
  Get.put(
    TransactionFormController(
      repository,
      _Categories(),
      ocr: ReceiptOcrService(_Ocr()),
    ),
  );
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: !animate,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showTransactionSheet(context),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _inRing(String name) => find.descendant(
  of: find.byType(DuneProviderRing),
  matching: find.text(name),
);

/// Menahan ubin sampai lingkaran penyedia mekar.
Future<TestGesture> _hold(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final gesture = await tester.startGesture(tester.getCenter(finder));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  return gesture;
}

/// Menggeser jari yang sama dalam beberapa langkah.
Future<void> _dragTo(
  WidgetTester tester,
  TestGesture gesture,
  Offset target,
) async {
  var at =
      tester.getCenter(find.byType(DuneProviderRing)) - const Offset(0, 10);
  final step = (target - at) / 5;
  for (var i = 0; i < 4; i++) {
    at += step;
    await gesture.moveTo(at);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.moveTo(target);
  await tester.pump(const Duration(milliseconds: 16));
}

/// Angka yang terlihat (RollingText), bukan teks transparan di TextField.
Finder _shown(String text) =>
    find.descendant(of: find.byType(RollingText), matching: find.text(text));

void main() {
  tearDown(Get.reset);

  testWidgets('susunan mengikuti acuan: kepala, jenis, jumlah, ubin', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Catat keuangan'), findsOneWidget);
    expect(find.byTooltip('Dari galeri'), findsOneWidget);
    expect(find.byTooltip('Scan struk'), findsOneWidget);
    expect(find.byTooltip('Tutup'), findsOneWidget);
    for (final label in ['Pengeluaran', 'Pemasukan', 'Anggaran']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Jumlah (IDR)'), findsOneWidget);
    expect(find.textContaining('Hari ini, '), findsOneWidget);

    // Lembar mulai di y 96 dan tombol simpan di dasar.
    expect(tester.getTopLeft(find.byType(DuneSaveBar)).dy, greaterThan(700));
    for (final label in ['Tunai', 'QRIS', 'E-wallet', 'Transfer']) {
      expect(find.text(label), findsOneWidget);
    }
    final first = tester.getRect(
      find.byKey(const ValueKey('category-choice-1')),
    );
    expect(first.size, const Size(76, 84));
    final tunai = tester.getRect(find.byKey(const ValueKey('method-cash')));
    expect(tunai.height, 86);
    expect(tunai.width, closeTo(84, 1));
    // Detail tambahan tertutup saat baru.
    expect(find.text('Nama (opsional), contoh: Makan siang'), findsNothing);
    expect(find.text('Nama dan catatan'), findsOneWidget);
  });

  testWidgets('mengetik nominal, simpan menyimpan dan menutup lembar', (
    tester,
  ) async {
    final repository = await _open(tester);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '5000',
    );
    await tester.pump();
    expect(_shown('5.000'), findsOneWidget);
    await tester.tap(find.text('Simpan transaksi'));
    await tester.pumpAndSettle();
    expect(repository.inserted.single.amount, 5000);
    expect(find.text('Catat keuangan'), findsNothing);
  });

  testWidgets('jumlah nol tidak bisa disimpan', (tester) async {
    final repository = await _open(tester);
    // Jumlah kosong: tombol meminta mengisi dulu, dan mengetuknya tetap
    // menampilkan pesan (sambil mengguncang nominal).
    await tester.tap(find.text('Isi jumlah dulu'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal harus lebih dari nol.'), findsOneWidget);
    expect(repository.inserted, isEmpty);
  });

  testWidgets('sepuluh digit ditolak dan pesan batas tampil', (tester) async {
    await _open(tester);
    final field = find.byKey(const ValueKey('dune-amount-input'));
    await tester.enterText(field, '123456789');
    await tester.pump();
    expect(_shown('123.456.789'), findsOneWidget);
    await tester.enterText(field, '1234567890');
    await tester.pump();
    expect(_shown('123.456.789'), findsOneWidget);
    expect(
      Get.find<TransactionFormController>().amountDigits.value,
      '123456789',
    );
    expect(find.text('Nominal paling banyak 9 digit.'), findsOneWidget);
  });

  testWidgets('ganti jenis tidak menghapus jumlah', (tester) async {
    await _open(tester);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '25000',
    );
    await tester.pump();
    await tester.tap(find.text('Pemasukan').first);
    await tester.pumpAndSettle();
    expect(Get.find<TransactionFormController>().amountDigits.value, '25000');
    expect(_shown('25.000'), findsOneWidget);
    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Makanan'), findsNothing);
  });

  testWidgets('e-wallet: ketuk ubin membuka lingkaran, ketuk logo memilih', (
    tester,
  ) async {
    final repository = await _open(tester);
    final controller = Get.find<TransactionFormController>();
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '12000',
    );
    await _tap(tester, find.text('E-wallet'));
    // Lapisan melayang, bukan lembar; metode belum tersimpan.
    expect(find.byType(DuneProviderRing), findsOneWidget);
    expect(find.text('Pilih e-wallet'), findsNothing);
    expect(controller.paymentMethod.value, isNot(PaymentMethod.eWallet));
    await tester.tap(_inRing('GoPay'));
    await tester.pumpAndSettle();
    expect(find.byType(DuneProviderRing), findsNothing);
    expect(controller.paymentMethod.value, PaymentMethod.eWallet);
    expect(controller.paymentProvider.value, 'gopay');
    // Nama penyedia tampil di sebelah judul metode dan bisa diganti.
    expect(find.text('GoPay'), findsOneWidget);
    await tester.tap(find.text('Simpan transaksi'));
    await tester.pumpAndSettle();
    expect(repository.inserted.single.paymentMethod, PaymentMethod.eWallet);
    expect(repository.inserted.single.paymentProvider, 'gopay');
  });

  testWidgets('tahan, geser, lepas memilih GoPay dalam satu gerakan', (
    tester,
  ) async {
    await _open(tester);
    final controller = Get.find<TransactionFormController>();
    final gesture = await _hold(tester, find.text('E-wallet'));
    expect(find.byType(DuneProviderRing), findsOneWidget);
    await _dragTo(tester, gesture, tester.getCenter(_inRing('GoPay')));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(DuneProviderRing), findsNothing);
    expect(controller.paymentMethod.value, PaymentMethod.eWallet);
    expect(controller.paymentProvider.value, 'gopay');
  });

  testWidgets('tahan-geser juga bekerja di petak Transfer yang di tepi', (
    tester,
  ) async {
    await _open(tester, size: const Size(360, 780));
    final controller = Get.find<TransactionFormController>();
    final gesture = await _hold(tester, find.text('Transfer'));
    // Seluruh lingkaran tetap di layar.
    final ring = tester.getRect(find.byType(DuneProviderRing));
    expect(ring.left, greaterThanOrEqualTo(0));
    expect(ring.right, lessThanOrEqualTo(360));
    await _dragTo(tester, gesture, tester.getCenter(_inRing('BCA')));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.paymentMethod.value, PaymentMethod.bankTransfer);
    expect(controller.paymentProvider.value, 'bca');
  });

  testWidgets('batal tidak mengubah pilihan', (tester) async {
    await _open(tester);
    final controller = Get.find<TransactionFormController>();
    await _tap(tester, find.text('QRIS'));

    void unchanged() {
      expect(find.byType(DuneProviderRing), findsNothing);
      expect(find.text('Catat keuangan'), findsOneWidget);
      expect(controller.paymentMethod.value, PaymentMethod.qris);
      expect(controller.paymentProvider.value, isNull);
    }

    // Lepas tanpa menggeser.
    var gesture = await _hold(tester, find.text('E-wallet'));
    await gesture.up();
    await tester.pumpAndSettle();
    unchanged();

    // Geser ke luar lingkaran.
    gesture = await _hold(tester, find.text('E-wallet'));
    await _dragTo(tester, gesture, const Offset(20, 40));
    await gesture.up();
    await tester.pumpAndSettle();
    unchanged();

    // Ketuk lalu X, area luar, atau tombol kembali.
    await _tap(tester, find.text('E-wallet'));
    final ring = tester.getRect(find.byType(DuneProviderRing));
    await tester.tapAt(ring.center - const Offset(0, 10));
    await tester.pumpAndSettle();
    unchanged();

    await _tap(tester, find.text('E-wallet'));
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();
    unchanged();

    await _tap(tester, find.text('E-wallet'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    unchanged();
  });

  testWidgets('tautan Pilih penyedia membuka lingkaran; Lainnya diketik', (
    tester,
  ) async {
    await _open(tester);
    final controller = Get.find<TransactionFormController>();
    controller.choosePayment(PaymentMethod.eWallet);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Pilih penyedia'));
    expect(find.byType(DuneProviderRing), findsOneWidget);
    await tester.tap(_inRing('Lainnya'));
    await tester.pumpAndSettle();
    expect(find.byType(DuneProviderRing), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(
      find.byKey(const Key('provider-custom-field')),
      'Kas Kampus',
    );
    await tester.tap(find.text('Pakai'));
    await tester.pumpAndSettle();
    expect(controller.paymentMethod.value, PaymentMethod.eWallet);
    expect(controller.paymentProvider.value, 'Kas Kampus');
  });

  testWidgets('klasik tetap: pilihan sebaris dan Lainnya lewat dialog', (
    tester,
  ) async {
    await _open(tester, appearance: Appearance.classic);
    final controller = Get.find<TransactionFormController>();
    controller.choosePayment(PaymentMethod.eWallet);
    await tester.pumpAndSettle();
    await _tap(
      tester,
      find.descendant(
        of: find.byType(PaymentProviderPicker),
        matching: find.text('Lainnya'),
      ),
    );
    expect(find.byType(DuneProviderRing), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('provider-custom-field')),
      'Kas Kampus',
    );
    await tester.tap(find.text('Pakai'));
    await tester.pumpAndSettle();
    expect(controller.paymentProvider.value, 'Kas Kampus');
  });

  testWidgets('pindah ke Tunai melepas penyedia', (tester) async {
    await _open(tester);
    await _tap(tester, find.text('E-wallet'));
    await tester.tap(_inRing('DANA'));
    await tester.pumpAndSettle();
    expect(Get.find<TransactionFormController>().paymentProvider.value, 'dana');
    await _tap(tester, find.text('Tunai'));
    expect(Get.find<TransactionFormController>().paymentProvider.value, isNull);
    expect(find.text('DANA'), findsNothing);
  });

  testWidgets('detail tambahan: buka, isi, ringkasannya tampil', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, find.text('Detail tambahan'));
    final fields = find.descendant(
      of: find.byType(DuneDetailCard),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.first, 'Nasi goreng');
    await tester.pump();
    await _tap(tester, find.text('Detail tambahan'));
    expect(find.text('Nasi goreng'), findsOneWidget);
    expect(Get.find<TransactionFormController>().title.value, 'Nasi goreng');
  });

  testWidgets('mengetuk latar di atas lembar menutupnya', (tester) async {
    await _open(tester);
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(find.text('Catat keuangan'), findsNothing);
  });

  testWidgets('pilihan simpan lain tersedia di tombol kecil', (tester) async {
    final repository = await _open(tester);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '7000',
    );
    await tester.tap(find.byKey(const Key('save-branch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan dan tambah lagi'));
    await tester.pumpAndSettle();
    expect(repository.inserted.single.amount, 7000);
    expect(find.text('Catat keuangan'), findsOneWidget);
    expect(find.text('7.000'), findsNothing);
  });

  testWidgets('layar kecil dengan teks 130% tidak meluap', (tester) async {
    await _open(tester, size: const Size(320, 640), textScale: 1.3);
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Detail tambahan'));
    expect(tester.takeException(), isNull);
    expect(find.text('Isi jumlah dulu'), findsOneWidget);
  });

  testWidgets('Siang tampil tanpa galat', (tester) async {
    await _open(tester, appearance: Appearance.duneDay);
    expect(tester.takeException(), isNull);
    expect(find.text('Catat keuangan'), findsOneWidget);
  });

  testWidgets('tulisan tombol berganti saat jumlah terisi', (tester) async {
    await _open(tester);
    expect(find.text('Isi jumlah dulu'), findsOneWidget);
    expect(find.text('Simpan transaksi'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '9000',
    );
    await tester.pumpAndSettle();
    expect(find.text('Simpan transaksi'), findsOneWidget);
    expect(find.text('Isi jumlah dulu'), findsNothing);
  });

  testWidgets('tulisan tombol berubah huruf lalu kembali ke teks biasa', (
    tester,
  ) async {
    await _open(tester, animate: true);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '9000',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    // Di tengah peralihan tulisan tujuan sudah bisa ditemukan.
    expect(find.text('Simpan transaksi'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Simpan transaksi'), findsOneWidget);
  });

  testWidgets('memilih jenis catatan mengganti pengeluaran jadi pemasukan', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(
      Get.find<TransactionFormController>().type.value,
      TransactionType.income,
    );
  });

  for (final animate in [false, true]) {
    testWidgets('ketuk simpan dua kali cepat hanya menyimpan satu catatan '
        '(animasi ${animate ? 'nyala' : 'mati'})', (tester) async {
      final repository = await _open(tester, animate: animate);
      await tester.enterText(
        find.byKey(const ValueKey('dune-amount-input')),
        '4000',
      );
      await tester.pumpAndSettle();
      final save = find.text('Simpan transaksi');
      await tester.tap(save);
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(repository.inserted, hasLength(1));
      expect(find.text('Catat keuangan'), findsNothing);
    });
  }

  testWidgets('menyimpan memainkan cincin lalu centang sebelum menutup', (
    tester,
  ) async {
    final repository = await _open(tester, animate: true);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '4000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan transaksi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // Data sudah tersimpan, lembar belum menutup.
    expect(repository.inserted, hasLength(1));
    expect(find.text('Catat keuangan'), findsOneWidget);
    expect(find.byType(DuneProgressRing), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Catat keuangan'), findsNothing);
  });

  testWidgets('tombol simpan terbelah: pilihan draf muncul dari panah', (
    tester,
  ) async {
    final repository = await _open(tester);
    await tester.enterText(
      find.byKey(const ValueKey('dune-amount-input')),
      '7000',
    );
    await tester.pumpAndSettle();
    expect(find.text('Simpan sebagai draf'), findsNothing);
    await tester.tap(find.byKey(const Key('save-branch')));
    await tester.pumpAndSettle();
    expect(find.text('Simpan sebagai draf'), findsOneWidget);
    expect(find.text('Simpan dan tambah lagi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-branch')));
    await tester.pumpAndSettle();
    expect(find.text('Simpan sebagai draf'), findsNothing);
    expect(repository.inserted, isEmpty);
  });
}
