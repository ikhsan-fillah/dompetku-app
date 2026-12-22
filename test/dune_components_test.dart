import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_assets.dart';
import 'package:dompetku_app/core/theme/dune/dune_category.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/app_button.dart';
import 'package:dompetku_app/core/widgets/app_dialog.dart';
import 'package:dompetku_app/core/widgets/app_toast.dart';
import 'package:dompetku_app/core/widgets/dune/dune_button.dart';
import 'package:dompetku_app/core/widgets/dune/dune_frames.dart';
import 'package:dompetku_app/core/widgets/dune/dune_list.dart';
import 'package:dompetku_app/core/widgets/dune/dune_motion.dart';
import 'package:dompetku_app/core/widgets/dune/dune_nav_bar.dart';
import 'package:dompetku_app/core/widgets/dune/dune_sheet.dart';
import 'package:dompetku_app/core/widgets/fab_hold_menu.dart';
import 'package:dompetku_app/features/category/utils/category_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

Widget _dune(Widget child, {bool isDay = false, bool reduceMotion = false}) =>
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: DuneScope(
            isDay: isDay,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );

void main() {
  tearDown(Get.reset);

  test('setiap ikon dan warna kategori terlihat di kedua tema', () {
    const stored = [
      0xFFE57373, 0xFF64B5F6, 0xFFBA68C8, 0xFFFFB74D, 0xFF81C784, //
      0xFF4DB6AC, 0xFFFF8A65, 0xFF90A4AE, 0xFF43A047, 0xFF00897B, //
      0xFF1E88E5, 0xFF7CB342, 0xFFD81B60, 0xFF000000, 0xFFFFFFFF, //
    ];
    for (final tokens in [DuneTokens.night, DuneTokens.day]) {
      for (final value in stored) {
        final color = DuneCategory.color(tokens, value);
        expect(
          _contrast(color, tokens.background),
          greaterThanOrEqualTo(3),
          reason: '${value.toRadixString(16)}, siang: ${tokens.isDay}',
        );
      }
    }
    final unknown = DuneCategory.icon('tidak-ada');
    for (final key in CategoryIcons.keys) {
      expect(DuneCategory.icon(key), isNot(unknown), reason: key);
    }
  });

  test('warna batang anggaran mengikuti batasnya', () {
    const tokens = DuneTokens.night;
    expect(DuneMeter.colorFor(tokens, 1.02), tokens.danger);
    expect(DuneMeter.colorFor(tokens, 1), tokens.accent);
    expect(DuneMeter.colorFor(tokens, 0.5), isNot(tokens.accent));
  });

  testWidgets('navigasi: ketuk, geser, dan tombol rempah', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      _dune(
        Align(
          alignment: Alignment.bottomCenter,
          child: DuneNavBar(
            currentIndex: 0,
            onSelect: (i) => log.add('tab $i'),
            onAdd: () => log.add('catat'),
            fabMenu: [
              FabMenuItem(
                label: 'Foto Struk',
                icon: DuneIcons.pindai,
                onSelected: () => log.add('struk'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Anggaran'));
    await tester.tap(find.byIcon(DuneIcons.tambah));
    final drag = await tester.startGesture(
      tester.getCenter(find.text('Beranda')),
    );
    await drag.moveTo(tester.getCenter(find.text('Anggaran')));
    await drag.moveTo(tester.getCenter(find.text('Profil')));
    await drag.up();
    expect(log, ['tab 2', 'catat', 'tab 3']);

    // Menu yang muncul di overlay tetap memakai warna Dune.
    final hold = await tester.startGesture(
      tester.getCenter(find.byIcon(DuneIcons.tambah)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 400));
    final item = find.text('Foto Struk');
    expect(DuneTokens.maybeOf(tester.element(item)), same(DuneTokens.night));
    await hold.moveTo(tester.getCenter(item));
    await hold.up();
    expect(log.last, 'struk');
    await tester.pumpAndSettle();
  });

  testWidgets('dialog dan sheet dari halaman Dune ikut bergaya Dune', (
    tester,
  ) async {
    late BuildContext page;
    await tester.pumpWidget(
      _dune(
        isDay: true,
        Builder(
          builder: (context) {
            page = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final answer = showAppConfirm(
      page,
      title: 'Hapus?',
      message: 'Tidak bisa diurungkan.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    await tester.pumpAndSettle();
    expect(find.byType(DuneButton), findsNWidgets(2));
    expect(find.byType(AppButton), findsNothing);
    await tester.tap(find.widgetWithText(DuneButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(await answer, isTrue);

    final sheet = showDuneSheet<void>(
      page,
      title: 'Periode',
      builder: (_) => const Text('isi'),
    );
    await tester.pumpAndSettle();
    expect(DuneTokens.of(tester.element(find.text('isi'))).isDay, isTrue);
    Navigator.of(page).pop();
    await tester.pumpAndSettle();
    await sheet;

    expect(DuneTokens.maybeOf(classicContext(page)), isNull);
  });

  testWidgets('toast mengikuti tema yang dipilih', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await service.select(Appearance.duneNight);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const Scaffold()),
    );
    AppToast.show(
      context: tester.element(find.byType(Scaffold)),
      title: 'Tersimpan',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      DuneTokens.maybeOf(tester.element(find.text('Tersimpan'))),
      same(DuneTokens.night),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Tersimpan'), findsNothing);
  });

  testWidgets('jam pasir langsung ke nilai akhir saat gerak dikurangi', (
    tester,
  ) async {
    await tester.pumpWidget(
      _dune(
        reduceMotion: true,
        const Column(
          children: [
            DuneFrames.hourglass(
              value: 0.25,
              width: 120,
              semanticLabel: 'Sisa 25%',
            ),
            DuneDrift(child: Text('latar')),
          ],
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    final asset = (image.image as ResizeImage).imageProvider as AssetImage;
    expect(asset.assetName, DuneArt.hourglass(0.25));
    expect(find.bySemanticsLabel('Sisa 25%'), findsOneWidget);
    // DuneDrift tidak menyisakan animasi yang berjalan terus.
    await tester.pumpAndSettle();
  });

  testWidgets('komponen daftar tidak meluap pada teks 200%', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _dune(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: ListView(
              children: [
                DuneSectionTitle(
                  'Transaksi terbaru',
                  action: 'Semua',
                  onAction: () {},
                ),
                const DuneRow(
                  first: true,
                  leading: DuneIconDisc(
                    icon: DuneIcons.makan,
                    color: AppColors.catFood,
                  ),
                  title: 'Nasi goreng Pak Kumis',
                  subtitle: 'Hari ini, 12.40',
                  trailing: DuneRowAmount('Rp 28.000'),
                ),
                DuneRow.link(
                  icon: DuneIcons.kategori,
                  title: 'Kategori',
                  subtitle: 'Ikon, warna, urutan, favorit',
                  onTap: () {},
                ),
                const DuneMeter(value: 0.7),
                DuneButton(label: 'Simpan perubahan', onPressed: () {}),
                DuneMessage(
                  icon: DuneIcons.transaksi,
                  title: 'Belum ada transaksi',
                  message: 'Catat pengeluaran atau pemasukan pertamamu.',
                  action: DuneButton(
                    label: 'Tambah transaksi',
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('perpindahan Dune hanya aktif saat tema Dune dipilih', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        initialRoute: '/a',
        getPages: [
          GetPage(
            name: '/a',
            page: () => const Scaffold(body: Text('A')),
          ),
          GetPage(
            name: '/b',
            customTransition: DuneDepthTransition(),
            transitionDuration: DuneDepthTransition.duration,
            page: () => const Scaffold(body: Text('B')),
          ),
        ],
      ),
    );
    for (final appearance in [Appearance.classic, Appearance.duneNight]) {
      await service.select(appearance);
      Get.toNamed<void>('/b');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      Get.back<void>();
      await tester.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);
    }
  });
}
