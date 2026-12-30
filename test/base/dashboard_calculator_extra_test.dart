import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_calculator.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Pruebas propias del Hito 4b — cálculo del panel financiero.
///
/// Cubren casos no ejercitados por la aceptación: orden mensual entre años,
/// filtro de tipo que excluye todo, mes con solo egresos e importe cero.
void main() {
  group('H4 · cálculo financiero (propias)', () {
    test('ordena la serie mensual de forma ascendente a través de años', () {
      final data = DashboardCalculator.calculate(<Movement>[
        Movement(
          id: '1',
          title: 'Diciembre',
          category: 'Trabajo',
          amount: 100,
          type: MovementType.income,
          date: DateTime(2025, 12, 5),
        ),
        Movement(
          id: '2',
          title: 'Enero',
          category: 'Trabajo',
          amount: 200,
          type: MovementType.income,
          date: DateTime(2026, 1, 5),
        ),
        Movement(
          id: '3',
          title: 'Febrero',
          category: 'Trabajo',
          amount: 50,
          type: MovementType.income,
          date: DateTime(2026, 2, 5),
        ),
      ]);

      expect(
        data.monthlyBalance.map((item) => '${item.year}-${item.month}').toList(),
        <String>['2025-12', '2026-1', '2026-2'],
      );
    });

    test('devuelve vacío cuando el filtro de tipo excluye todo', () {
      final data = DashboardCalculator.calculate(
        <Movement>[
          Movement(
            id: '1',
            title: 'Sueldo',
            category: 'Trabajo',
            amount: 1000,
            type: MovementType.income,
            date: DateTime(2026, 11, 2),
          ),
        ],
        filter: const DashboardFilter(type: MovementType.expense),
      );

      expect(data.isEmpty, isTrue);
      expect(data.count, 0);
      expect(data.expensesByCategory, isEmpty);
      expect(data.monthlyBalance, isEmpty);
    });

    test('un mes solo de egresos produce balance negativo', () {
      final data = DashboardCalculator.calculate(<Movement>[
        Movement(
          id: '1',
          title: 'Renta',
          category: 'Vivienda',
          amount: 320,
          type: MovementType.expense,
          date: DateTime(2026, 11, 1),
        ),
        Movement(
          id: '2',
          title: 'Luz',
          category: 'Servicios',
          amount: 90,
          type: MovementType.expense,
          date: DateTime(2026, 11, 7),
        ),
      ]);

      expect(data.income, 0);
      expect(data.expenses, 410);
      expect(data.balance, -410);
      expect(data.monthlyBalance.single.balance, -410);
      expect(data.expensesByCategory.first.category, 'Vivienda');
    });

    test('un importe cero no rompe la agrupación por categoría', () {
      final data = DashboardCalculator.calculate(<Movement>[
        Movement(
          id: '1',
          title: 'Regalo',
          category: 'Otros',
          amount: 0,
          type: MovementType.expense,
          date: DateTime(2026, 11, 1),
        ),
        Movement(
          id: '2',
          title: 'Café',
          category: 'Alimentación',
          amount: 7,
          type: MovementType.expense,
          date: DateTime(2026, 11, 2),
        ),
      ]);

      expect(data.expenses, 7);
      expect(data.expensesByCategory, hasLength(2));
      expect(data.expensesByCategory.first.category, 'Alimentación');
    });
  });
}
