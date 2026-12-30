import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_calculator.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test('Panel con mil movimientos distribuidos en doce meses', () {
    final items = List.generate(
      1000,
      (i) => Movement(
        id: '$i',
        title: 'Libro',
        category: 'Grupo ${i % 7}',
        amount: 10,
        type: MovementType.expense,
        date: DateTime(2026, i % 12 + 1, 1),
      ),
    );
    final times = <int>[];
    for (var i = 0; i < 110; i++) {
      final timer = Stopwatch()..start();
      final data = DashboardCalculator.calculate(items);
      timer.stop();
      expect(data.balance, -10000);
      if (i >= 10) times.add(timer.elapsedMicroseconds);
    }
    times.sort();
    debugPrint(
      '100 muestras (us) min=${times.first} mediana=${(times[49] + times[50]) / 2} p95=${times[94]}',
    );
  });
}
