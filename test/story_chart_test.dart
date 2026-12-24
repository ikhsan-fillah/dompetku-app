import 'package:dompetku_app/core/i18n/en/en_recap.dart';
import 'package:dompetku_app/features/recap/widgets/dune_story_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ringkasan grafik: satu label, isi hiasan disembunyikan', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: StoryChart(
          label: 'Pengeluaran per kategori: Makan 40%, Transport 20%.',
          child: Column(
            children: const [
              Text('40%'),
              Text('dekorasi'),
              SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(
        'Pengeluaran per kategori: Makan 40%, Transport 20%.',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('dekorasi'), findsNothing);
    expect(find.bySemanticsLabel('40%'), findsNothing);
    semantics.dispose();
  });

  test('butir ringkasan digabung dengan koma', () {
    expect(StoryChart.join(['A 1%', 'B 2%']), 'A 1%, B 2%');
  });

  test('string ringkasan grafik punya terjemahan Inggris', () {
    for (final key in [
      'Pengeluaran per kategori: @items.',
      'Belanja per bulan: @items.',
      'Belum ada belanja yang tercatat.',
      'Tidak ada belanja bulan ini.',
      'Belanja per hari. Hari termahal tanggal @day sebesar @amount; @quiet hari tanpa belanja. Ketuk tanggal untuk melihat jumlahnya.',
      'Belanja harian dibanding batas @limit: @under dari @days hari di bawah batas. Geser jari untuk melihat tiap hari.',
    ]) {
      expect(enRecap[key], isNotNull, reason: key);
    }
  });
}
