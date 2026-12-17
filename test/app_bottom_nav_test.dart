import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Widget _host(AppBottomNav nav) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: nav),
  ),
);

void main() {
  navDragTests();
  testWidgets('mengetuk tab memanggil onSelect dengan indeks yang benar', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 0,
          onSelect: (index) => selected = index,
          onAdd: () {},
        ),
      ),
    );

    await tester.tap(find.text('Transaksi'));
    expect(selected, 1);
    await tester.tap(find.text('Anggaran'));
    expect(selected, 2);
    await tester.tap(find.text('Profil'));
    expect(selected, 3);
    await tester.tap(find.text('Beranda'));
    expect(selected, 0);
  });

  testWidgets('tombol tambah di tengah memanggil onAdd', (tester) async {
    var added = false;
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 0,
          onSelect: (_) {},
          onAdd: () => added = true,
        ),
      ),
    );

    await tester.tap(find.byIcon(LucideIcons.plus));
    expect(added, isTrue);
  });
}

void navDragTests() {
  group('navTabIndexForX', () {
    // Lebar 374: slot (374-74)/4 = 75; celah FAB 150..224.
    test('memetakan x ke empat tab', () {
      expect(navTabIndexForX(10, 374, 74), 0);
      expect(navTabIndexForX(80, 374, 74), 1);
      expect(navTabIndexForX(230, 374, 74), 2);
      expect(navTabIndexForX(360, 374, 74), 3);
    });

    test('celah FAB memilih tab terdekat', () {
      expect(navTabIndexForX(160, 374, 74), 1);
      expect(navTabIndexForX(215, 374, 74), 2);
    });

    test('x di luar nav dijepit', () {
      expect(navTabIndexForX(-20, 374, 74), 0);
      expect(navTabIndexForX(999, 374, 74), 3);
    });
  });

  testWidgets('geser di nav memilih tab di bawah jari saat dilepas', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 0,
          onSelect: (index) => selected = index,
          onAdd: () {},
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Beranda')),
    );
    await gesture.moveTo(tester.getCenter(find.text('Anggaran')));
    await tester.pump();
    expect(selected, isNull, reason: 'belum dipilih sebelum jari diangkat');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(selected, 2);
  });
}
