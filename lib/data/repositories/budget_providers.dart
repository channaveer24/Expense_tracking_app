import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../db/app_database.dart';
import '../models/expense.dart';
import 'expense_providers.dart';

const _budgetKey = 'monthly_budget';

/// Monthly spending limit in rupees, or null when none is set.
final budgetProvider = AsyncNotifierProvider<BudgetNotifier, double?>(BudgetNotifier.new);

class BudgetNotifier extends AsyncNotifier<double?> {
  @override
  Future<double?> build() async {
    try {
      return double.tryParse(await AppDatabase.instance.setting(_budgetKey) ?? '');
    } catch (_) {
      return null;
    }
  }

  Future<void> set(double? v) async {
    await AppDatabase.instance.setSetting(_budgetKey, v?.toString());
    state = AsyncData(v);
  }
}

/// Where this month's money went, up to today.
class MonthInsights {
  final double wants;
  final double total;

  /// The "want" bought for the most money this month.
  final String? topWant;
  final double topWantAmount;
  final int topWantCount;

  /// Spending minus last month's by the same day; null without last month's data.
  final double? vsLastMonth;

  /// Days left in the month, today included.
  final int daysLeft;

  const MonthInsights({
    required this.wants,
    required this.total,
    required this.topWant,
    required this.topWantAmount,
    required this.topWantCount,
    required this.vsLastMonth,
    required this.daysLeft,
  });

  factory MonthInsights.from(List<Expense> all, DateTime now) {
    final today = dateOnly(now);
    final last = DateTime(now.year, now.month - 1, 1);
    double wants = 0, total = 0, lastTotal = 0;
    final byName = <String, (String, double, int)>{};
    for (final e in all) {
      if (e.date.year == last.year && e.date.month == last.month && e.date.day <= now.day) lastTotal += e.amount;
      if (e.date.year != now.year || e.date.month != now.month || e.date.isAfter(today)) continue;
      total += e.amount;
      if (e.type != 'Want') continue;
      wants += e.amount;
      final key = e.description.toLowerCase().trim();
      final old = byName[key];
      byName[key] = (old?.$1 ?? e.description, (old?.$2 ?? 0) + e.amount, (old?.$3 ?? 0) + 1);
    }
    (String, double, int)? top;
    for (final v in byName.values) {
      if (top == null || v.$2 > top.$2) top = v;
    }
    return MonthInsights(
      wants: wants,
      total: total,
      topWant: top?.$1,
      topWantAmount: top?.$2 ?? 0,
      topWantCount: top?.$3 ?? 0,
      vsLastMonth: lastTotal == 0 ? null : total - lastTotal,
      daysLeft: DateTime(now.year, now.month + 1, 0).day - now.day + 1,
    );
  }
}

final insightsProvider = Provider<MonthInsights>(
    (ref) => MonthInsights.from(ref.watch(expensesProvider).value ?? const [], DateTime.now()));
