import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });

  final String category;
  final double total;
  final int count;

  @override
  List<Object?> get props => [category, total, count];
}

class MonthlyTotal extends Equatable {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
  });

  final int year;
  final int month;
  final double income;
  final double expense;

  @override
  List<Object?> get props => [year, month, income, expense];
}

class DailyBalance extends Equatable {
  const DailyBalance({required this.day, required this.balance});

  final DateTime day;
  final double balance;

  @override
  List<Object?> get props => [day, balance];
}

class ExpenseComparison extends Equatable {
  const ExpenseComparison({
    required this.year,
    required this.month,
    required this.current,
    required this.previous,
  });

  final int year;
  final int month;
  final double current;
  final double previous;

  int get previousMonth => month == 1 ? 12 : month - 1;
  int get previousYear => month == 1 ? year - 1 : year;

  double? get changePercent =>
      previous == 0 ? null : (current - previous) * 100 / previous;

  @override
  List<Object?> get props => [year, month, current, previous];
}

class DashboardFilter extends Equatable {
  const DashboardFilter({this.type, this.from, this.to});

  final MovementType? type;
  final DateTime? from;
  final DateTime? to;

  bool get isActive => type != null || from != null || to != null;

  DashboardFilter copyWith({
    MovementType? type,
    DateTime? from,
    DateTime? to,
    bool clearType = false,
    bool clearFrom = false,
    bool clearTo = false,
  }) {
    return DashboardFilter(
      type: clearType ? null : (type ?? this.type),
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
    );
  }

  bool matches(Movement movement) {
    if (type != null && movement.type != type) return false;
    final day = _dayOf(movement.date);
    if (from != null && day.isBefore(_dayOf(from!))) return false;
    if (to != null && day.isAfter(_dayOf(to!))) return false;
    return true;
  }

  @override
  List<Object?> get props => [type, from, to];
}

class DashboardData extends Equatable {
  const DashboardData({
    required this.income,
    required this.expense,
    required this.count,
    required this.categoryType,
    required this.categories,
    required this.months,
    required this.dailyBalance,
    required this.comparison,
  });

  final double income;
  final double expense;
  final int count;
  final MovementType categoryType;
  final List<CategoryTotal> categories;
  final List<MonthlyTotal> months;
  final List<DailyBalance> dailyBalance;
  final ExpenseComparison? comparison;

  double get balance => income - expense;
  bool get isEmpty => count == 0;

  @override
  List<Object?> get props => [
        income,
        expense,
        count,
        categoryType,
        categories,
        months,
        dailyBalance,
        comparison,
      ];
}

abstract final class DashboardCalculator {
  static DashboardData build(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final active = summary.active;
    final movements = active.where(filter.matches).toList();
    var income = 0.0;
    var expense = 0.0;
    final monthIncome = <int, double>{};
    final monthExpense = <int, double>{};
    final categoryTotals = <String, double>{};
    final categoryCounts = <String, int>{};
    final pieType = filter.type ?? MovementType.expense;

    for (final m in movements) {
      final key = m.date.year * 100 + m.date.month;
      if (m.isIncome) {
        income += m.amount;
        monthIncome[key] = (monthIncome[key] ?? 0) + m.amount;
      } else {
        expense += m.amount;
        monthExpense[key] = (monthExpense[key] ?? 0) + m.amount;
      }
      if (m.type == pieType) {
        categoryTotals[m.category] = (categoryTotals[m.category] ?? 0) + m.amount;
        categoryCounts[m.category] = (categoryCounts[m.category] ?? 0) + 1;
      }
    }

    final categories = [
      for (final entry in categoryTotals.entries)
        CategoryTotal(
          category: entry.key,
          total: entry.value,
          count: categoryCounts[entry.key]!,
        ),
    ]..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.category.compareTo(b.category);
      });

    final monthKeys = {...monthIncome.keys, ...monthExpense.keys}.toList()..sort();
    final months = [
      for (final key in monthKeys)
        MonthlyTotal(
          year: key ~/ 100,
          month: key % 100,
          income: monthIncome[key] ?? 0,
          expense: monthExpense[key] ?? 0,
        ),
    ];

    return DashboardData(
      income: income,
      expense: expense,
      count: movements.length,
      categoryType: pieType,
      categories: categories,
      months: months,
      dailyBalance: _dailyBalance(movements),
      comparison: _comparison(active),
    );
  }

  static List<DailyBalance> _dailyBalance(List<Movement> movements) {
    // Agrupa primero por día y ordena solo los días distintos. Ordenar todos
    // los movimientos cuesta O(n log n), aunque el gráfico solo necesita un
    // punto por día.
    final dailyChanges = <DateTime, double>{};
    for (final movement in movements) {
      final day = _dayOf(movement.date);
      dailyChanges[day] =
          (dailyChanges[day] ?? 0) + movement.signedAmount;
    }
    final days = dailyChanges.keys.toList()..sort();
    var running = 0.0;
    return [
      for (final day in days)
        DailyBalance(
          day: day,
          balance: running += dailyChanges[day]!,
        ),
    ];
  }

  static ExpenseComparison? _comparison(List<Movement> active) {
    final byMonth = <int, double>{};
    for (final m in active) {
      if (m.isIncome) continue;
      final key = m.date.year * 100 + m.date.month;
      byMonth[key] = (byMonth[key] ?? 0) + m.amount;
    }
    if (byMonth.isEmpty) return null;
    final latest = byMonth.keys.reduce((a, b) => a > b ? a : b);
    final year = latest ~/ 100;
    final month = latest % 100;
    final previousKey = month == 1 ? (year - 1) * 100 + 12 : latest - 1;
    return ExpenseComparison(
      year: year,
      month: month,
      current: byMonth[latest]!,
      previous: byMonth[previousKey] ?? 0,
    );
  }
}
