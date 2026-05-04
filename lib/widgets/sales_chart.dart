import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class SalesChart extends StatelessWidget {
  final Map<int, double> weeklyData; // Key: 0=Senin, 6=Minggu

  const SalesChart({super.key, required this.weeklyData});

  @override
  Widget build(BuildContext context) {
    // Cari nilai tertinggi untuk skala grafik
    double maxY = 0;
    weeklyData.forEach((_, value) {
      if (value > maxY) maxY = value;
    });
    if (maxY == 0) maxY = 100000; // Default jika kosong

    return AspectRatio(
      aspectRatio: 1.7,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.2, // Kasih ruang di atas
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              // PERBAIKAN: Menghapus getTooltipColor agar kompatibel semua versi
              // Kita gunakan default styling saja
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  NumberFormat.compact(locale: 'id').format(rod.toY),
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  const style = TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  );
                  String text;
                  switch (value.toInt()) {
                    case 0:
                      text = 'Sn';
                      break;
                    case 1:
                      text = 'Sl';
                      break;
                    case 2:
                      text = 'Rb';
                      break;
                    case 3:
                      text = 'Km';
                      break;
                    case 4:
                      text = 'Jm';
                      break;
                    case 5:
                      text = 'Sb';
                      break;
                    case 6:
                      text = 'Mg';
                      break;
                    default:
                      text = '';
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(text, style: style),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: List.generate(7, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: weeklyData[index + 1] ?? 0, // index 0 mapped to day 1
                  color: AppTheme.primary,
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY * 1.2,
                    color: Colors.grey.shade100,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
