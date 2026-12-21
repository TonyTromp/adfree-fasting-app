import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/db.dart';
import '../../data/log_repository.dart';
import '../../providers.dart';
import '../../theme.dart';

class LogScreen extends ConsumerWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weights = ref.watch(weightsProvider).value ?? const [];
    final water = ref.watch(waterProvider).value ?? const [];
    final goal = ref.watch(settingsProvider).waterGoalMl;
    final today = DateTime.now();
    final todayMl = waterTotalForDay(water, today);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Log')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addWeight(context, ref),
        icon: const Icon(Icons.monitor_weight),
        label: const Text('Add weight'),
        backgroundColor: Brand.pink,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
        children: [
          _WaterCard(todayMl: todayMl, goalMl: goal, onAdd: (ml) => ref.read(logRepositoryProvider).addWater(ml)),
          const SizedBox(height: 16),
          _WeightCard(weights: weights, onDelete: (id) => ref.read(logRepositoryProvider).deleteWeight(id)),
          const SizedBox(height: 16),
          Text('Water today', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          if (water.every((w) => !_isToday(w.takenAt)))
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No water logged yet today.')))
          else
            for (final w in water.where((w) => _isToday(w.takenAt)))
              Card(
                child: ListTile(
                  leading: const Icon(Icons.water_drop, color: Brand.sky),
                  title: Text('${w.ml} ml', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(DateFormat.Hm().format(w.takenAt)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => ref.read(logRepositoryProvider).deleteWater(w.id),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  Future<void> _addWeight(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final kg = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log weight'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'kg', labelText: 'Weight'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(controller.text.replaceAll(',', '.'));
              if (v != null && v > 20 && v < 400) Navigator.pop(ctx, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (kg != null) await ref.read(logRepositoryProvider).addWeight(kg);
  }
}

class _WaterCard extends StatelessWidget {
  const _WaterCard({required this.todayMl, required this.goalMl, required this.onAdd});

  final int todayMl;
  final int goalMl;
  final ValueChanged<int> onAdd;

  @override
  Widget build(BuildContext context) {
    final progress = (todayMl / goalMl).clamp(0.0, 1.0);
    return GradientCard(
      gradient: const LinearGradient(colors: [Brand.sky, Brand.violet], begin: Alignment.topLeft, end: Alignment.bottomRight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop, size: 26),
              const SizedBox(width: 8),
              const Text('WATER', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
              const Spacer(),
              Text('${(progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${(todayMl / 1000).toStringAsFixed(2)} / ${(goalMl / 1000).toStringAsFixed(1)} L',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: Colors.white.withValues(alpha: 0.3),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final ml in const [150, 250, 500])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => onAdd(ml),
                      child: Text('+$ml ml'),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.weights, required this.onDelete});

  final List<WeightEntry> weights;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recent = weights.length > 30 ? weights.sublist(weights.length - 30) : weights;
    final latest = weights.isEmpty ? null : weights.last.kg;
    final first = weights.isEmpty ? null : weights.first.kg;
    final change = (latest != null && first != null) ? latest - first : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Weight', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (latest != null)
                  Text('${latest.toStringAsFixed(1)} kg',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: Brand.pink)),
              ],
            ),
            if (change != null)
              Text(
                '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg since first entry',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 14),
            if (recent.length < 2)
              const SizedBox(
                height: 120,
                child: Center(child: Text('Log at least two weigh-ins to see a trend.')),
              )
            else
              SizedBox(height: 180, child: _WeightChart(entries: recent)),
            const SizedBox(height: 8),
            for (final w in weights.reversed.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${w.kg.toStringAsFixed(1)} kg'),
                subtitle: Text(DateFormat.yMMMd().add_Hm().format(w.takenAt)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onDelete(w.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.entries});

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < entries.length; i++) FlSpot(i.toDouble(), entries[i].kg),
    ];
    final ys = entries.map((e) => e.kg);
    final minY = ys.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = ys.reduce((a, b) => a > b ? a : b) + 1;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.withValues(alpha: 0.2), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, _) => Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 11)),
            ),
          ),
        ),
        lineTouchData: const LineTouchData(enabled: true),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            barWidth: 4,
            gradient: Brand.gradient,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [Brand.pink.withValues(alpha: 0.25), Brand.pink.withValues(alpha: 0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
