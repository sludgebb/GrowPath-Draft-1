import 'package:flutter/material.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import 'package:intl/intl.dart';

class HabitHeatmap extends StatelessWidget {
  final String habitId;

  const HabitHeatmap({super.key, required this.habitId});

  @override
  Widget build(BuildContext context) {
    // Mock data for demonstration
    final Map<DateTime, int> datasets = {
      // Last 30 days of sample data
      for (int i = 0; i < 30; i++)
        DateTime.now().subtract(Duration(days: i)): (i % 3 == 0) ? 1 : 0,
    };

    return Container(
      height: 120,
      child: HeatMap(
        datasets: datasets,
        scrollMode: ScrollMode.horizontal,
        size: 20,
        colorMode: ColorMode.color,
        showColorTip: false,
        showText: false,
        borderRadius: 4,
        defaultColor: Colors.grey[200]!,
        colors: [
          Colors.green[100]!,
          Colors.green[300]!,
          Colors.green[500]!,
          Colors.green[700]!,
        ],
        onClick: (date) {
          final formattedDate = DateFormat('MMM dd, yyyy').format(date);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Date: $formattedDate')),
          );
        },
      ),
    );
  }
}
