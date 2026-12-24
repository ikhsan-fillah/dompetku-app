import 'package:dompetku_app/core/motion/dune_spring.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host({
  required double target,
  DuneSpringDescription spring = DuneSprings.halus,
  bool reduce = false,
  required ValueChanged<double> onValue,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduce),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: DuneSpringBuilder(
      target: target,
      initial: 0,
      spring: spring,
      builder: (context, value, _) {
        onValue(value);
        return const SizedBox();
      },
    ),
  ),
);

void main() {
  group('lima pegas dari prototipe', () {
    test('konstanta k dan c sesuai inti.js', () {
      expect(DuneSprings.sigap.stiffness, 584);
      expect(DuneSprings.sigap.damping, 48.3);
      expect(DuneSprings.halus.stiffness, 247);
      expect(DuneSprings.halus.damping, 28.3);
      expect(DuneSprings.lentur.stiffness, 224);
      expect(DuneSprings.lentur.damping, 21.5);
      expect(DuneSprings.pantul.stiffness, 187);
      expect(DuneSprings.pantul.damping, 14.2);
      expect(DuneSprings.berat.stiffness, 103);
      expect(DuneSprings.berat.damping, 16.6);
      for (final s in DuneSprings.all) {
        expect(s.mass, 1);
      }
    });

    for (final entry in {
      'sigap': DuneSprings.sigap,
      'halus': DuneSprings.halus,
      'lentur': DuneSprings.lentur,
      'pantul': DuneSprings.pantul,
      'berat': DuneSprings.berat,
    }.entries) {
      test('${entry.key} sampai target dan berhenti', () {
        final sim = SpringSimulation(entry.value, 0, 1, 0);
        expect(sim.isDone(6), isTrue);
        expect(sim.x(6), closeTo(1, 0.01));
        expect(sim.dx(6).abs(), lessThan(0.01));
      });
    }

    test('pantul melewati target sebelum tenang, halus tidak', () {
      double peak(SpringDescription s) {
        final sim = SpringSimulation(s, 0, 1, 0);
        var max = 0.0;
        for (var t = 0.0; t < 3; t += 0.005) {
          max = sim.x(t) > max ? sim.x(t) : max;
        }
        return max;
      }

      expect(peak(DuneSprings.pantul), greaterThan(1.05));
      expect(peak(DuneSprings.halus), lessThan(1.03));
    });
  });

  group('DuneSpringBuilder', () {
    testWidgets('bergerak ke target lalu tenang', (tester) async {
      var value = -1.0;
      await tester.pumpWidget(_host(target: 0, onValue: (v) => value = v));
      expect(value, 0);
      await tester.pumpWidget(_host(target: 1, onValue: (v) => value = v));
      await tester.pump(const Duration(milliseconds: 50));
      expect(value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(value, closeTo(1, 0.001));
    });

    testWidgets('dipotong di tengah: lanjut dari posisi sekarang', (
      tester,
    ) async {
      var value = 0.0;
      await tester.pumpWidget(_host(target: 0, onValue: (v) => value = v));
      await tester.pumpWidget(_host(target: 1, onValue: (v) => value = v));
      await tester.pump(const Duration(milliseconds: 120));
      final mid = value;
      expect(mid, greaterThan(0.1));
      // Balik arah: tidak melompat ke 0 atau 1, mulai dari mid.
      await tester.pumpWidget(_host(target: 0, onValue: (v) => value = v));
      expect(value, closeTo(mid, 0.02));
      await tester.pumpAndSettle();
      expect(value, closeTo(0, 0.001));
    });

    testWidgets('versi diam: satu pump sudah di keadaan akhir', (tester) async {
      var value = 0.0;
      await tester.pumpWidget(
        _host(target: 0, reduce: true, onValue: (v) => value = v),
      );
      await tester.pumpWidget(
        _host(target: 1, reduce: true, onValue: (v) => value = v),
      );
      await tester.pump();
      expect(value, 1);
    });
  });
}
