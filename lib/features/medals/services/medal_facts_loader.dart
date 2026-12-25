import '../../../core/constant/domain_enums.dart';
import '../../budget/models/budget_model.dart';
import '../../calendar/services/spending_calendar_service.dart';
import '../../category/models/category_model.dart';
import '../../goals/models/goal_entry.dart';
import '../../goals/models/savings_goal.dart';
import '../../recurring/models/recurring_rule.dart';
import '../../transaction/models/transaction_model.dart';
import 'medal_service.dart';

/// Menyusun [MedalFacts] dari data aplikasi. Murni: semua masukan sudah
/// dibaca pemanggil, jadi bisa diuji tanpa basis data.
abstract final class MedalFactsBuilder {
  static MedalFacts build({
    required DateTime now,
    required List<TransactionModel> transactions,
    required Set<DateTime> noSpend,
    required List<BudgetModel> budgets,
    required List<CategoryModel> categories,
    required List<SavingsGoal> goals,
    required Map<int, List<GoalEntry>> goalEntries,
    required List<RecurringRule> rules,
    required Set<int> pendingRuleIds,
    required Set<String> recapsOpened,
    required int draftsDismissed,
    required int notificationDraftsConfirmed,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final expenses = [
      for (final t in transactions)
        if (t.type == TransactionType.expense) t,
    ];
    final open = [
      for (final g in goals)
        if (g.savedAmount < g.targetAmount) g,
    ];
    var best = 0;
    for (final g in goals) {
      if (g.targetAmount <= 0) continue;
      final percent = g.savedAmount * 100 ~/ g.targetAmount;
      if (percent > best) best = percent;
    }
    return MedalFacts(
      streak: SpendingCalendarService.streak(
        recorded: SpendingCalendarService.recordedDays(transactions, noSpend),
        now: now,
      ),
      hasDeposit: [
        for (final entries in goalEntries.values) ...entries,
      ].any((e) => e.kind == GoalEntryKind.move && e.amount > 0),
      unreachedGoals: open.length,
      bestGoalPercent: best,
      budgetResults: _budgetResults(budgets, categories, expenses, today),
      settledRecurringRules: [
        for (final r in rules)
          if (r.type == RecurringType.expense &&
              r.lastGeneratedOn != null &&
              !pendingRuleIds.contains(r.id))
            r,
      ].length,
      recapsOpened: recapsOpened,
      draftsDismissed: draftsDismissed,
      notificationDraftsConfirmed: notificationDraftsConfirmed,
      months: _months(transactions, today),
    );
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  /// Anggaran kategori yang seluruh rentangnya ada dalam satu bulan yang sudah
  /// lewat.
  static List<BudgetMonthResult> _budgetResults(
    List<BudgetModel> budgets,
    List<CategoryModel> categories,
    List<TransactionModel> expenses,
    DateTime today,
  ) {
    final byId = {
      for (final c in categories)
        if (c.id != null) c.id!: c,
    };
    final results = <BudgetMonthResult>[];
    for (final b in budgets) {
      final categoryId = b.categoryId;
      if (categoryId == null) continue;
      final start = DateTime(
        b.startDate.year,
        b.startDate.month,
        b.startDate.day,
      );
      final end = DateTime(b.endDate.year, b.endDate.month, b.endDate.day);
      if (start.year != end.year || start.month != end.month) continue;
      if (!end.isBefore(today)) continue;
      var used = 0;
      for (final t in expenses) {
        if (t.categoryId != categoryId) continue;
        final d = DateTime(
          t.transactionDate.year,
          t.transactionDate.month,
          t.transactionDate.day,
        );
        if (!d.isBefore(start) && !d.isAfter(end)) used += t.amount;
      }
      final category = byId[categoryId];
      results.add(
        BudgetMonthResult(
          categoryId: categoryId,
          month: _key(start),
          over: used > b.amountLimit,
          isTransport:
              category != null &&
              category.isDefault &&
              (category.name == 'Transportation' ||
                  category.name == 'Transportasi'),
        ),
      );
    }
    return results;
  }

  /// Bulan penuh yang sudah selesai (sebelum bulan ini), dari yang terlama.
  static List<MonthStat> _months(
    List<TransactionModel> transactions,
    DateTime today,
  ) {
    final current = _key(today);
    final income = <String, int>{};
    final expense = <String, int>{};
    final counts = <String, int>{};
    for (final t in transactions) {
      final key = _key(t.transactionDate.toLocal());
      if (key.compareTo(current) >= 0) continue;
      if (t.type == TransactionType.income) {
        income[key] = (income[key] ?? 0) + t.amount;
      } else if (t.type == TransactionType.expense) {
        expense[key] = (expense[key] ?? 0) + t.amount;
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    final keys = {...income.keys, ...expense.keys}.toList()..sort();
    return [
      for (final k in keys)
        MonthStat(
          month: k,
          income: income[k] ?? 0,
          expense: expense[k] ?? 0,
          expenseCount: counts[k] ?? 0,
        ),
    ];
  }
}
