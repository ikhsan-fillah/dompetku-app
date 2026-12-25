import '../../../core/constant/domain_enums.dart';
import '../../transaction/models/transaction_model.dart';

class PaymentGroup {
  const PaymentGroup({
    required this.method,
    required this.count,
    required this.total,
    required this.providers,
  });

  /// `null` untuk transaksi yang metodenya tidak diisi.
  final PaymentMethod? method;
  final int count;
  final int total;
  final List<({String? provider, int count, int total})> providers;
}

/// Pengeluaran per metode pembayaran, terbesar dulu. Jumlah semua kelompok
/// sama dengan total masukan.
class PaymentBreakdownService {
  const PaymentBreakdownService._();

  static List<PaymentGroup> build(Iterable<TransactionModel> expenses) {
    final byMethod = <PaymentMethod?, List<TransactionModel>>{};
    for (final t in expenses) {
      (byMethod[t.paymentMethod] ??= []).add(t);
    }
    final groups = <PaymentGroup>[];
    byMethod.forEach((method, items) {
      final byProvider = <String?, List<TransactionModel>>{};
      for (final t in items) {
        final p = t.paymentProvider?.trim();
        (byProvider[p == null || p.isEmpty ? null : p] ??= []).add(t);
      }
      final providers = [
        for (final e in byProvider.entries)
          (
            provider: e.key,
            count: e.value.length,
            total: e.value.fold<int>(0, (s, t) => s + t.amount),
          ),
      ]..sort((a, b) => b.total.compareTo(a.total));
      groups.add(
        PaymentGroup(
          method: method,
          count: items.length,
          total: items.fold<int>(0, (s, t) => s + t.amount),
          providers: providers,
        ),
      );
    });
    groups.sort((a, b) => b.total.compareTo(a.total));
    return groups;
  }
}
