/// Jenis satu baris riwayat tabungan.
enum GoalEntryKind {
  /// Saldo awal: isi tujuan saat dibuat, atau sebelum riwayat dicatat.
  opening,

  /// Setor (positif) atau ambil (negatif) lewat tombol setor.
  move,

  /// Selisih karena jumlah terkumpul diubah langsung di form tujuan.
  adjust,
}

/// Satu baris riwayat tujuan tabungan. Jumlah semua baris satu tujuan selalu
/// sama dengan `saved_amount` tujuan itu.
class GoalEntry {
  const GoalEntry({
    this.id,
    required this.goalId,
    required this.amount,
    required this.kind,
    required this.createdAt,
  });

  final int? id;
  final int goalId;

  /// Rupiah; minus berarti diambil.
  final int amount;
  final GoalEntryKind kind;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'goal_id': goalId,
    'amount': amount,
    'kind': kind.name,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  factory GoalEntry.fromMap(Map<String, Object?> map) => GoalEntry(
    id: map['id'] as int?,
    goalId: map['goal_id'] as int,
    amount: map['amount'] as int,
    kind: GoalEntryKind.values.byName(map['kind'] as String),
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

/// Rencana sisihkan: [percent] dari rata-rata [lastIncomes] (pemasukan tiap
/// bulan penuh terakhir). `null` bila tidak ada pemasukan untuk dihitung.
/// Hanya rencana; uang tidak berpindah sendiri.
int? monthlyPlan({required int percent, required List<int> lastIncomes}) {
  if (lastIncomes.isEmpty) return null;
  final sum = lastIncomes.fold<int>(0, (a, b) => a + b);
  if (sum <= 0) return null;
  final n = lastIncomes.length;
  return (sum * percent + 50 * n) ~/ (100 * n);
}
