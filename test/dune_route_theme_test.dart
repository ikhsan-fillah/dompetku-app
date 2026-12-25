import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/dune/dune_route_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Halaman yang membuka sesuatu dari `context` milik State-nya sendiri.
class _Page extends StatefulWidget {
  const _Page(this.seen);

  final List<bool> seen;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  Widget build(BuildContext _) => TextButton(
    onPressed: () => widget.seen.add(DuneTokens.maybeOf(context) != null),
    child: const Text('buka'),
  );
}

void main() {
  tearDown(Get.reset);

  testWidgets('context State memakai tema Dune hanya di tema Dune', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = Get.put(AppearanceService(SharedPrefsService()));
    final seen = <bool>[];
    await tester.pumpWidget(
      MaterialApp(home: DuneRouteTheme(child: _Page(seen))),
    );
    await tester.tap(find.text('buka'));
    final before = tester.state(find.byType(_Page));
    await service.select(Appearance.duneNight);
    await tester.pumpAndSettle();
    await tester.tap(find.text('buka'));
    expect(seen, [false, true]);
    // Mengganti tema tidak membuang keadaan halaman.
    expect(tester.state(find.byType(_Page)), same(before));
  });
}
