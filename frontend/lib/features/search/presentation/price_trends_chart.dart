import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

class PriceTrendsChart extends StatelessWidget {
  const PriceTrendsChart({
    super.key,
    required this.listings,
    this.currency = 'USD',
    this.zwgRate = 13.5,
  });

  final List<ListingModel> listings;
  final String currency;
  final double zwgRate;

  @override
  Widget build(BuildContext context) {
    if (listings.isEmpty) {
      return const Center(child: Text('No data for price trends'));
    }

    final byTown = <String, List<double>>{};
    for (final l in listings) {
      final price = currency == 'ZWG' ? l.price * zwgRate : l.price;
      byTown.putIfAbsent(l.town, () => []).add(price);
    }
    final towns = byTown.keys.toList()..sort();
    final spots = <FlSpot>[];
    for (var i = 0; i < towns.length; i++) {
      final prices = byTown[towns[i]]!;
      final avg = prices.reduce((a, b) => a + b) / prices.length;
      spots.add(FlSpot(i.toDouble(), avg));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Average rent by town',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: true),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i < 0 || i >= towns.length) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            towns[i],
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 48),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: true),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Theme.of(context).colorScheme.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
