import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/i18n/app_translations.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_image_picker.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/widgets/transaction_form_sheet.dart';
import 'package:dompetku_app/core/i18n/app_translations.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/receipt/services/receipt_sight.dart';
import 'package:dompetku_app/features/receipt/services/scan_camera.dart';
import 'package:dompetku_app/features/receipt/views/dune_scan_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/fake_scan_camera.dart';

DuneScanOutcome? _outcome;

class _Transactions implements TransactionRepository {
  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    CategoryModel(
      id: 1,
      name: 'Makanan',
      type: TransactionType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFE57373,
      isDefault: false,
      isFavorite: false,
      sortOrder: 1,
      isArchived: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recognizer implements ReceiptTextRecognizer {
  @override
  Future<String> recognize(String imagePath) async => '';

  @override
  Future<void> dispose() async {}
}

/// Pemindai lama: gagal seperti izin kamera ditolak.
class _DeniedPicker implements ReceiptImagePicker {
  int picks = 0;

  @override
  Future<String?> pick(ReceiptImageSource source) async {
    picks++;
    throw Exception('izin ditolak');
  }

  @override
  Future<String?> recoverLostImage() async => null;
}

Future<void> _open(
  WidgetTester tester,
  FakeScanCamera camera, {
  bool day = false,
  double scale = 1,
  Future<String?> Function()? gallery,
}) async {
  _outcome = null;
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  duneScanCameraFactory = () => camera;
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('id', 'ID'),
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: Theme(
        data: day ? DuneTheme.day : DuneTheme.night,
        child: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async => _outcome = await showDuneScanner(
                  context,
                  pickGallery: gallery ?? () async => '/tmp/galeri.jpg',
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  for (final day in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'tata letak lengkap tanpa meluap (${day ? 'Siang' : 'Malam'}, teks ${(scale * 100).round()}%)',
        (tester) async {
          final camera = FakeScanCamera(sight: ReceiptSight.steady);
          await _open(tester, camera, day: day, scale: scale);
          expect(find.text('Pindai struk'), findsOneWidget);
          expect(find.byTooltip('Tutup pemindai'), findsOneWidget);
          expect(find.byTooltip('Ambil dari galeri'), findsOneWidget);
          expect(find.byTooltip('Lampu kilat'), findsOneWidget);
          expect(find.byTooltip('Isi sendiri'), findsOneWidget);
          expect(find.text('Struk terlihat jelas'), findsOneWidget);
          expect(
            find.text('Tahan sebentar, foto diambil otomatis'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('tanpa deteksi, tidak menjanjikan foto otomatis', (tester) async {
    final camera = FakeScanCamera(autoDetect: false);
    await _open(tester, camera);
    expect(find.text('Arahkan ke struk, lalu ketuk tombol'), findsOneWidget);
    expect(find.textContaining('otomatis'), findsNothing);
    // Walau "jelas", tanpa deteksi tidak ada foto sendiri.
    camera.emit(sight: ReceiptSight.steady);
    await tester.pump();
    expect(camera.captures, 0);
  });

  testWidgets('deteksi aktif tapi belum jelas: arahkan dulu', (tester) async {
    final camera = FakeScanCamera();
    await _open(tester, camera);
    expect(find.text('Arahkan ke struk'), findsOneWidget);
    expect(find.text('Struk terlihat jelas'), findsNothing);
  });

  testWidgets('struk jelas dan diam: foto diambil otomatis', (tester) async {
    final camera = FakeScanCamera();
    await _open(tester, camera);
    camera.emit(sight: ReceiptSight.steady, progress: 1);
    await tester.pumpAndSettle();
    expect(camera.captures, 1);
    expect(_outcome?.result, DuneScanResult.captured);
    expect(_outcome?.path, '/tmp/struk.jpg');
  });

  testWidgets('rana manual mengambil foto', (tester) async {
    final camera = FakeScanCamera(autoDetect: false);
    await _open(tester, camera);
    await tester.tap(find.byTooltip('Ambil foto'));
    await tester.pumpAndSettle();
    expect(camera.captures, 1);
    expect(_outcome?.result, DuneScanResult.captured);
  });

  testWidgets('tutup kembali tanpa foto', (tester) async {
    final camera = FakeScanCamera();
    await _open(tester, camera);
    await tester.tap(find.byTooltip('Tutup pemindai'));
    await tester.pumpAndSettle();
    expect(_outcome?.result, DuneScanResult.cancelled);
    expect(camera.captures, 0);
  });

  testWidgets('Isi sendiri juga kembali tanpa foto', (tester) async {
    await _open(tester, FakeScanCamera());
    await tester.tap(find.byTooltip('Isi sendiri'));
    await tester.pumpAndSettle();
    expect(_outcome?.result, DuneScanResult.cancelled);
  });

  testWidgets('galeri mengembalikan path pilihan', (tester) async {
    await _open(tester, FakeScanCamera());
    await tester.tap(find.byTooltip('Ambil dari galeri'));
    await tester.pumpAndSettle();
    expect(_outcome?.result, DuneScanResult.captured);
    expect(_outcome?.path, '/tmp/galeri.jpg');
  });

  testWidgets('galeri dibatalkan: tetap di pemindai', (tester) async {
    await _open(tester, FakeScanCamera(), gallery: () async => null);
    await tester.tap(find.byTooltip('Ambil dari galeri'));
    await tester.pumpAndSettle();
    expect(find.text('Pindai struk'), findsOneWidget);
    expect(_outcome, isNull);
  });

  testWidgets('lampu kilat menyala dan mati', (tester) async {
    final camera = FakeScanCamera();
    await _open(tester, camera);
    await tester.tap(find.byTooltip('Lampu kilat'));
    await tester.pump();
    expect(camera.torchOn, isTrue);
    await tester.tap(find.byTooltip('Lampu kilat'));
    await tester.pump();
    expect(camera.torchOn, isFalse);
  });

  testWidgets('kamera gagal dibuka: jalur lama (fallback)', (tester) async {
    await _open(tester, FakeScanCamera(state: ScanCameraState.failed));
    expect(_outcome?.result, DuneScanResult.fallback);
  });

  testWidgets('foto gagal: tetap di pemindai dengan pesan', (tester) async {
    final camera = FakeScanCamera(autoDetect: false)..capturePath = null;
    await _open(tester, camera);
    await tester.tap(find.byTooltip('Ambil foto'));
    await tester.pumpAndSettle();
    expect(find.text('Pindai struk'), findsOneWidget);
    expect(_outcome, isNull);
  });

  Future<TransactionFormController> openCatat(
    WidgetTester tester,
    FakeScanCamera camera, {
    ReceiptImagePicker? picker,
  }) async {
    duneScanCameraFactory = () => camera;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put(
      TransactionFormController(
        _Transactions(),
        _Categories(),
        ocr: ReceiptOcrService(_Recognizer()),
        imagePicker: picker,
      ),
    );
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('id', 'ID'),
        theme: DuneTheme.night,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showTransactionSheet(
                  context,
                  autoScan: ReceiptImageSource.camera,
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('Batal di Pindai kembali ke Catat dan isian tetap dipakai', (
    tester,
  ) async {
    final camera = FakeScanCamera();
    final controller = await openCatat(tester, camera);
    expect(find.text('Pindai struk'), findsOneWidget);
    controller.pressKey('5');
    await tester.tap(find.byTooltip('Tutup pemindai'));
    await tester.pumpAndSettle();
    expect(find.text('Pindai struk'), findsNothing);
    expect(find.text('Catat keuangan'), findsOneWidget);
    expect(controller.amountDigits.value, '5');
    expect(controller.scanning.value, isFalse);
  });

  testWidgets('kamera gagal: jalur lama dengan pesan kesalahan yang sama', (
    tester,
  ) async {
    final picker = _DeniedPicker();
    final controller = await openCatat(
      tester,
      FakeScanCamera(state: ScanCameraState.failed),
      picker: picker,
    );
    expect(picker.picks, 1);
    expect(controller.error.value, 'Tidak dapat membuka kamera atau galeri.');
    expect(find.text('Catat keuangan'), findsOneWidget);
  });
}
