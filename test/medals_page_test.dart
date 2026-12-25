import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/medals/data/medal_repository.dart';
import 'package:dompetku_app/features/medals/models/medal.dart';
import 'package:dompetku_app/features/medals/pages/medals_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Medals implements MedalRepository {
  _Medals(this.earned, {this.fail = false});
  final List<EarnedMedal> earned;
  final bool fail;

  @override
  Future<List<EarnedMedal>> getAll() async {
    if (fail) throw StateError('x');
    return earned;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  Future<void> open(
    WidgetTester tester,
    MedalRepository repository, {
    Appearance appearance = Appearance.classic,
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put<MedalRepository>(repository);
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const MedalsPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final earned = [
    EarnedMedal(key: MedalKey.tikusGurun, earnedAt: DateTime(2026, 12, 20)),
    EarnedMedal(key: MedalKey.tetesAir, earnedAt: DateTime(2026, 12, 21)),
  ];

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '$appearance @ $scale: dua dari semua medali, tanpa overflow',
        (tester) async {
          await open(
            tester,
            _Medals(earned),
            appearance: appearance,
            textScale: scale,
          );
          expect(
            tester.widget<Text>(find.byKey(const Key('medals-count'))).data,
            // Dune menulis ringkas ("2 dari 12"), klasik memakai kata "medali".
            appearance == Appearance.classic
                ? '2 dari ${MedalKey.values.length} medali'
                : '2 dari ${MedalKey.values.length}',
          );
          if (appearance == Appearance.classic) {
            expect(find.text('Belum diraih'), findsWidgets);
            expect(find.textContaining('Diraih 20'), findsOneWidget);
          } else {
            // Dune menaruh status di label semantik koin, bukan teks kasat mata.
            final semantics = tester.ensureSemantics();
            await tester.pumpAndSettle();
            expect(find.bySemanticsLabel(RegExp('Belum diraih')), findsWidgets);
            expect(find.bySemanticsLabel(RegExp('Diraih 20')), findsWidgets);
            semantics.dispose();
          }
          expect(tester.takeException(), isNull);
          // Gulir sampai medali terakhir tanpa overflow.
          await tester.drag(find.byType(ListView), const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('gagal memuat menampilkan pesan', (tester) async {
    await open(tester, _Medals(const [], fail: true));
    expect(find.text('Gagal memuat medali.'), findsOneWidget);
  });
}
