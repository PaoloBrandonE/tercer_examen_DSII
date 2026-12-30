import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica de barras del saldo mensual.
///
/// Usa `BarChart` de `fl_chart` con una barra por mes: valores positivos sobre
/// el eje cero y negativos por debajo, con etiquetas cortas (`nov 26`). Si no
/// hay datos, muestra el estado vacío.
class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.data});

  final List<MonthlyBalance> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: Text('Sin movimientos para el periodo seleccionado.'),
        ),
      );
    }

    final theme = Theme.of(context);
    final maxAbs = data
        .map((item) => item.balance.abs())
        .reduce((a, b) => a > b ? a : b);
    final maxY = maxAbs <= 0 ? 1.0 : maxAbs * 1.25;
    final positiveColor = Colors.green.shade600;
    final negativeColor = theme.colorScheme.error;

    return SizedBox(
      height: 220,
      child: BarChart(
        key: const ValueKey('monthly-chart'),
        BarChartData(
          maxY: maxY,
          minY: -maxY,
          alignment: BarChartAlignment.spaceAround,
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: data[i].balance,
                    color: data[i].balance >= 0 ? positiveColor : negativeColor,
                    width: 18,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= data.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      data[index].label,
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(enabled: false),
        ),
      ),
    );
  }
}
