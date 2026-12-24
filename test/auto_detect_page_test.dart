import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/autodetect/pages/auto_detect_page.dart';
import 'package:dompetku_app/features/autodetect/services/auto_detect_service.dart';
import 'package:dompetku_app/features/autodetect/services/auto_detect_settings.dart';
import 'package:dompetku_app/features/drafts/models/draft_model.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'package:dompetku_app/core/widgets/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

DraftModel _draft(String source, int n) => DraftModel(
  id: n,
  source: source,
  kind: TransactionType.expense,
  amount: 1000 * n,
  detectedAt: DateTime(2026, 12, 23),
  dedupeKey: '$source$n',
);

class _Drafts implements DraftRepository {
  _Drafts(this.pending, {this.fail = false});
  final List<DraftModel> pending;
  final bool fail;

  @override
  Future<List<DraftModel>> getPending() async {
    if (fail) throw StateError('db');
    return pending;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Service extends AutoDetectService {
  _Service(super.drafts);

  @override
  Future<bool> isAccessEnabled() async => true;

  @override
  Future<Map<String, Object?>?> diagnostics() async => null;

  @override
  Future<void> openAccessSettings() async {}

  @override
  Future<void> openBatterySettings() async {}

  @override
  Future<void> openAppDetails() async {}
}

void main() {
  tearDown(Get.reset);

  test('pendingBySource menghitung draf menunggu per sumber', () async {
    final service = _Service(
      _Drafts([_draft('GoPay', 1), _draft('GoPay', 2), _draft('DANA', 3)]),
    );
    expect(await service.pendingBySource(), {'GoPay': 2, 'DANA': 1});
  });

  test('pendingBySource kosong bila draf gagal dibaca', () async {
    final service = _Service(_Drafts(const [], fail: true));
    expect(await service.pendingBySource(), isEmpty);
  });

  Future<void> open(
    WidgetTester tester,
    Appearance appearance,
    double scale, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final appearanceService = AppearanceService(SharedPrefsService());
    await appearanceService.select(appearance);
    Get.put(appearanceService);
    Get.put<AutoDetectService>(
      _Service(_Drafts([_draft('GoPay', 1), _draft('GoPay', 2)])),
    );
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: const AutoDetectPage(),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('$appearance @ $scale: sakelar per aplikasi', (tester) async {
        await open(tester, appearance, scale);
        await reveal(tester, 'source-note-GoPay');
        expect(
          tester.widget<Text>(find.byKey(const Key('source-note-GoPay'))).data,
          '2 draf menunggu',
        );
        await reveal(tester, 'source-note-DANA');
        expect(
          tester.widget<Text>(find.byKey(const Key('source-note-DANA'))).data,
          'Belum ada draf',
        );

        await reveal(tester, 'source-switch-DANA');
        await tester.tap(find.byKey(const Key('source-switch-DANA')));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
        expect(await AutoDetectSettings().getOffSources(), {'DANA'});
        expect(
          tester.widget<Text>(find.byKey(const Key('source-note-DANA'))).data,
          'Dimatikan',
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('sumber yang sudah dimatikan tampil mati', (tester) async {
    await open(
      tester,
      Appearance.classic,
      1,
      prefs: {AutoDetectSettings.offSourcesKey: 'OVO,GoPay'},
    );
    await reveal(tester, 'source-note-OVO');
    expect(
      tester.widget<Text>(find.byKey(const Key('source-note-OVO'))).data,
      'Dimatikan',
    );
    expect(
      tester
          .widget<AppSwitch>(find.byKey(const Key('source-switch-OVO')))
          .value,
      isFalse,
    );
  });
}
