import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_button.dart';
import 'package:dompetku_app/core/widgets/dune/dune_morph_text.dart';
import 'package:dompetku_app/core/widgets/dune/dune_progress.dart';
import 'package:dompetku_app/core/widgets/level_shake.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduce = false, double width = 320}) =>
    MaterialApp(
      theme: DuneTheme.night,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: c!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(width: width, child: child),
        ),
      ),
    );

void main() {
  group('DuneButton proses', () {
    testWidgets('loading: jadi cincin dan tidak bisa diketuk', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          DuneButton(label: 'Simpan', onPressed: () => taps++, loading: true),
          reduce: true,
        ),
      );
      expect(find.byType(DuneProgressRing), findsOneWidget);
      // Tombol selebar induk menyusut jadi 52 px.
      expect(tester.getSize(find.byType(DuneButton)).width, 320);
      final face = find.descendant(
        of: find.byType(DuneButton),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(face).width, 52);
      await tester.tap(face, warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('selesai: centang tergambar dan tombol tetap tak bisa diketuk', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          DuneButton(label: 'Simpan', onPressed: () => taps++, done: true),
          reduce: true,
        ),
      );
      expect(find.byType(DuneProgressRing), findsOneWidget);
      expect(
        tester.widget<DuneProgressRing>(find.byType(DuneProgressRing)).done,
        isTrue,
      );
      await tester.tap(find.byType(InkWell), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('menyusut dengan pegas lalu berhenti', (tester) async {
      Widget build(bool loading) => _app(
        DuneButton(label: 'Simpan', onPressed: () {}, loading: loading),
      );
      await tester.pumpWidget(build(false));
      final face = find.descendant(
        of: find.byType(DuneButton),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(face).width, 320);
      await tester.pumpWidget(build(true));
      await tester.pump(const Duration(milliseconds: 80));
      final mid = tester.getSize(face).width;
      expect(mid, lessThan(320));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.getSize(face).width, closeTo(52, 0.5));
    });

    testWidgets('tombol yang membungkus isinya tidak berubah lebar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DuneButton(label: 'Simpan', onPressed: () {}, loading: true),
            ],
          ),
          reduce: true,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DuneButton)).width, lessThan(320));
    });

    testWidgets('aman di dalam IntrinsicHeight', (tester) async {
      await tester.pumpWidget(
        _app(
          IntrinsicHeight(
            child: DuneButton(
              label: 'Simpan',
              onPressed: () {},
              loading: true,
            ),
          ),
          reduce: true,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('DuneMorphText', () {
    testWidgets('berganti: tulisan baru langsung ditemukan, lalu teks biasa', (
      tester,
    ) async {
      Widget build(String text) => _app(
        DuneMorphText(text, style: const TextStyle(fontSize: 16)),
      );
      await tester.pumpWidget(build('Isi jumlah dulu'));
      expect(find.text('Isi jumlah dulu'), findsOneWidget);
      await tester.pumpWidget(build('Simpan transaksi'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Simpan transaksi'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Simpan transaksi'), findsOneWidget);
      expect(find.text('Isi jumlah dulu'), findsNothing);
    });

    testWidgets('versi diam: satu pump sudah menampilkan tulisan akhir', (
      tester,
    ) async {
      Widget build(String text) => _app(
        DuneMorphText(text, style: const TextStyle(fontSize: 16)),
        reduce: true,
      );
      await tester.pumpWidget(build('A'));
      await tester.pumpWidget(build('B'));
      expect(find.text('B'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('ErrorShake', () {
    testWidgets('mengguncang hanya saat pemicu naik, lalu diam', (tester) async {
      Widget build(int trigger) => _app(
        ErrorShake(trigger: trigger, child: const SizedBox(height: 40)),
      );
      Offset at() => tester.getTopLeft(find.byType(SizedBox).last);
      await tester.pumpWidget(build(0));
      final rest = at();
      await tester.pump(const Duration(milliseconds: 300));
      expect(at(), rest);
      await tester.pumpWidget(build(1));
      await tester.pump(const Duration(milliseconds: 60));
      expect(at(), isNot(rest));
      await tester.pumpAndSettle();
      expect(at(), rest);
    });

    testWidgets('versi diam: tidak bergerak', (tester) async {
      Widget build(int trigger) => _app(
        ErrorShake(trigger: trigger, child: const SizedBox(height: 40)),
        reduce: true,
      );
      await tester.pumpWidget(build(0));
      await tester.pumpWidget(build(1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
