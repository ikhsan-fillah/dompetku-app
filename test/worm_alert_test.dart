import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/models/worm_alert.dart';
import 'package:flutter_test/flutter_test.dart';

BudgetViewModel _item({
  int limit = 250000,
  int used = 268600,
  int? categoryId = 4,
  DateTime? end,
}) => BudgetViewModel(
  budget: BudgetModel(
    id: 1,
    name: 'Belanja',
    categoryId: categoryId,
    amountLimit: limit,
    startDate: DateTime(2026, 12, 1),
    endDate: end ?? DateTime(2026, 12, 31),
    isArchived: false,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  ),
  used: used,
);

void main() {
  group('WormAlert.from', () {
    test('menghitung lewat batas, terpakai, dan sisa hari', () {
      final alert = WormAlert.from(
        _item(),
        now: DateTime(2026, 12, 19, 22, 40),
      )!;
      expect(alert.name, 'Belanja');
      expect(alert.over, 18600);
      expect(alert.used, 268600);
      expect(alert.limit, 250000);
      expect(alert.daysLeft, 12);
      expect(alert.month, DateTime(2026, 12));
      expect(alert.categoryId, 4);
    });

    test('tepat di batas bukan tanda cacing', () {
      expect(
        WormAlert.from(_item(used: 250000), now: DateTime(2026, 12, 19)),
        isNull,
      );
      expect(
        WormAlert.from(_item(used: 100), now: DateTime(2026, 12, 19)),
        isNull,
      );
    });

    test('hari terakhir periode berarti nol hari lagi', () {
      final alert = WormAlert.from(
        _item(),
        now: DateTime(2026, 12, 31, 23, 59),
      )!;
      expect(alert.daysLeft, 0);
    });

    test('periode yang sudah berakhir ditandai dengan sisa hari kosong', () {
      final alert = WormAlert.from(_item(), now: DateTime(2027, 1, 2))!;
      expect(alert.daysLeft, isNull);
    });

    test('anggaran tanpa kategori tidak punya tautan transaksi', () {
      final alert = WormAlert.from(
        _item(categoryId: null),
        now: DateTime(2026, 12, 19),
      )!;
      expect(alert.categoryId, isNull);
    });
  });
}
