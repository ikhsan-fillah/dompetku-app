import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: DuneScope(
    isDay: false,
    child: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: child),
    ),
  ),
);

Widget _nav(int index, ValueChanged<int> onSelect) =>
    DuneNavBar(currentIndex: index, onSelect: onSelect, onAdd: () {});

Rect _bubble(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('nav-bubble')));

void main() {
  tearDown(Get.reset);

  testWidgets('gelembung ada di bawah tab terpilih dan meluncur saat pindah', (
    tester,
  ) async {
    var index = 0;
    late StateSetter set;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return _nav(index, (i) => index = i);
          },
        ),
      ),
    );
    final beranda = tester.getCenter(find.text('Beranda')).dx;
    expect(_bubble(tester).center.dx, closeTo(beranda, 1));
    expect(_bubble(tester).width, 62);

    set(() => index = 3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final mid = _bubble(tester).center.dx;
    final profil = tester.getCenter(find.text('Profil')).dx;
    expect(mid, greaterThan(beranda));
    expect(mid, lessThan(profil), reason: 'masih di tengah jalan');
    expect(_bubble(tester).width, greaterThan(62), reason: 'melar saat melaju');
    await tester.pumpAndSettle();
    expect(_bubble(tester).center.dx, closeTo(profil, 1));
    expect(_bubble(tester).width, closeTo(62, 0.01));
  });

  testWidgets('gelembung mengikuti jari lalu mendarat di tab terdekat', (
    tester,
  ) async {
    final log = <int>[];
    await tester.pumpWidget(_host(_nav(0, log.add)));
    final from = tester.getCenter(find.text('Beranda'));
    final g = await tester.startGesture(from);
    await g.moveBy(const Offset(40, 0));
    await g.moveBy(const Offset(40, 0));
    await tester.pump();
    final start = tester.getCenter(find.text('Beranda')).dx;
    expect(_bubble(tester).center.dx, closeTo(start + 80, 2));
    await g.moveTo(tester.getCenter(find.text('Anggaran')));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(log, [2]);
    expect(
      _bubble(tester).center.dx,
      closeTo(tester.getCenter(find.text('Anggaran')).dx, 1),
    );
  });

  testWidgets('tanpa animasi gelembung pindah langsung', (tester) async {
    var index = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _host(
          StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return _nav(index, (i) => index = i);
            },
          ),
        ),
      ),
    );
    set(() => index = 1);
    await tester.pump();
    expect(
      _bubble(tester).center.dx,
      closeTo(tester.getCenter(find.text('Transaksi')).dx, 1),
    );
  });

  testWidgets(
    'menggulir ke bawah mengecilkan navigasi, ke atas mengembalikan',
    (tester) async {
      final compact = ValueNotifier(false);
      addTearDown(compact.dispose);
      await tester.pumpWidget(
        _host(
          SizedBox(
            height: 700,
            child: Stack(
              children: [
                DuneNavScrollListener(
                  compact: compact,
                  child: ListView(
                    children: [
                      for (var i = 0; i < 40; i++)
                        SizedBox(height: 80, child: Text('baris $i')),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: DuneNavShrink(
                    compact: compact,
                    child: SizedBox(
                      key: const ValueKey('isi-nav'),
                      width: 300,
                      height: 66,
                      child: Icon(DuneIcons.beranda),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final full = tester.getRect(find.byKey(const ValueKey('isi-nav')));
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(compact.value, isTrue);
      final small = tester.getRect(find.byKey(const ValueKey('isi-nav')));
      expect(small.width, closeTo(300 * 0.82, 0.5));
      expect(small.bottom, closeTo(full.bottom + 12, 0.5));

      await tester.drag(find.byType(ListView), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(compact.value, isFalse);
      expect(
        tester.getRect(find.byKey(const ValueKey('isi-nav'))).width,
        closeTo(300, 0.01),
      );
    },
  );
}
