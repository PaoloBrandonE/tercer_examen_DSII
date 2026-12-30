import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica circular de gastos por categoría.
///
/// Usa `PieChart` de `fl_chart` con una sección por categoría, porcentaje y
/// leyenda con categoría y monto. Si no hay datos, muestra el estado vacío.
class CategoryChart extends StatelessWidget {
  const CategoryChart({super.key, required this.data});

  final List<CategoryTotal> data;

  static const List<Color> _palette = <Color>[
    Color(0xFF6750A4),
    Color(0xFFB58392),
    Color(0xFF9A82DB),
    Color(0xFF7F67BE),
    Color(0xFFE57373),
    Color(0xFF4DB6AC),
    Color(0xFFFFB74D),
    Color(0xFF7986CB),
  ];

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (sum, item) => sum + item.amount);
    if (data.isEmpty || total <= 0) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: Text('Sin gastos para el filtro seleccionado.'),
        ),
      );
    }

    final sections = <PieChartSectionData>[
      for (var i = 0; i < data.length; i++)
        PieChartSectionData(
          color: _palette[i % _palette.length],
          value: data[i].amount,
          title: '${(data[i].amount / total * 100).toStringAsFixed(0)}%',
          radius: 56,
          titleStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            key: const ValueKey('category-chart'),
            PieChartData(
              sections: sections,
              centerSpaceRadius: 36,
              sectionsSpace: 2,
              startDegreeOffset: -90,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (var i = 0; i < data.length; i++)
              _LegendItem(
                color: _palette[i % _palette.length],
                category: data[i].category,
                amount: data[i].amount,
              ),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.category,
    required this.amount,
  });

  final Color color;
  final String category;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$category · ${MoneyFormat.soles(amount)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
