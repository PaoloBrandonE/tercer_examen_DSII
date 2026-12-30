import 'package:wallet_unsaac/core/utils/date_format.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Cálculos del panel financiero.
///
/// Es una clase pura: no conoce Flutter, Firestore ni el bloc. Recibe la lista
/// de movimientos y un filtro, y devuelve un [DashboardData] listo para pintar.
/// Al ser pura se puede probar con casos límite sin levantar widgets.
abstract final class DashboardCalculator {
  /// Calcula los indicadores del panel.
  ///
  /// Reglas que debe cumplir la implementación completa:
  /// - aplicar [DashboardFilter.type] y el rango inclusivo [from]–[to] por día;
  /// - sumar ingresos y egresos del conjunto filtrado;
  /// - `expensesByCategory`: solo egresos, agrupados por categoría, ordenados
  ///   de mayor a menor monto (desempate alfabético);
  /// - `monthlyBalance`: suma de `signedAmount` agrupada por año-mes, ordenada
  ///   ascendentemente;
  /// - si no hay movimientos que cumplan el filtro, devolver
  ///   `DashboardData.empty()`;
  /// - si `from` es posterior a `to`, devolver vacío.
  ///
  static DashboardData calculate(
    List<Movement> movements, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final filtered = movements.where((movement) {
      if (filter.type != null && movement.type != filter.type) {
        return false;
      }
      return _isInDateRange(movement.date, filter);
    }).toList(growable: false);

    if (filtered.isEmpty) {
      return const DashboardData.empty();
    }

    final income = filtered
        .where((movement) => movement.isIncome)
        .fold<double>(0, (total, movement) => total + movement.amount);
    final expenses = filtered
        .where((movement) => !movement.isIncome)
        .fold<double>(0, (total, movement) => total + movement.amount);

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      count: filtered.length,
      expensesByCategory: _groupExpensesByCategory(filtered),
      monthlyBalance: _groupBalanceByMonth(filtered),
    );
  }

  /// Devuelve si [date] cae dentro del rango inclusivo por día del filtro.
  /// Un rango invertido (`from` posterior a `to`) excluye todo.
  static bool _isInDateRange(DateTime date, DashboardFilter filter) {
    final from = filter.from;
    final to = filter.to;
    if (from == null && to == null) return true;
    if (from != null && to != null && from.isAfter(to)) return false;

    final day = dateOnly(date);
    if (from != null && day.isBefore(dateOnly(from))) return false;
    if (to != null && day.isAfter(dateOnly(to))) return false;
    return true;
  }

  /// Agrupa los egresos por categoría, de mayor a menor monto; en empate de
  /// monto, ordena alfabéticamente por nombre.
  static List<CategoryTotal> _groupExpensesByCategory(
    List<Movement> movements,
  ) {
    final totals = <String, double>{};
    for (final movement in movements) {
      if (movement.isIncome) continue;
      totals[movement.category] =
          (totals[movement.category] ?? 0) + movement.amount;
    }

    final result = totals.entries
        .map(
          (entry) => CategoryTotal(
            category: entry.key,
            amount: entry.value,
          ),
        )
        .toList();
    result.sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      if (byAmount != 0) return byAmount;
      return a.category.compareTo(b.category);
    });
    return result;
  }

  /// Suma `signedAmount` por año-mes y ordena la serie de forma ascendente.
  static List<MonthlyBalance> _groupBalanceByMonth(List<Movement> movements) {
    final totals = <String, (int, int, double)>{};
    for (final movement in movements) {
      final key = '${movement.date.year}-${movement.date.month}';
      final current = totals[key];
      totals[key] = current == null
          ? (movement.date.year, movement.date.month, movement.signedAmount)
          : (current.$1, current.$2, current.$3 + movement.signedAmount);
    }

    final entries = totals.values.toList()
      ..sort((a, b) {
        final byYear = a.$1.compareTo(b.$1);
        if (byYear != 0) return byYear;
        return a.$2.compareTo(b.$2);
      });

    return entries
        .map(
          (entry) => MonthlyBalance(
            year: entry.$1,
            month: entry.$2,
            balance: entry.$3,
          ),
        )
        .toList(growable: false);
  }
}
