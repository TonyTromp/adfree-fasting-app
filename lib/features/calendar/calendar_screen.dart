import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../data/fast_repository.dart';
import '../../domain/fasting_protocol.dart';
import '../../domain/stats.dart';
import 'add_fast_dialog.dart';
import '../../providers.dart';
import '../../theme.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  Future<void> _editFast(BuildContext context, Fast fast) async {
    final messenger = ScaffoldMessenger.of(context);
    if (fast.endTime == null) {
      messenger.showSnackBar(const SnackBar(content: Text('This fast is running. Stop it on the Timer tab to edit.')));
      return;
    }
    final draft = await showAddFastDialog(
      context,
      initialProtocol: fast.protocol,
      initialStart: fast.startTime,
      initialEnd: fast.endTime,
    );
    if (draft == null) return;
    await ref.read(fastRepositoryProvider).updateCompleted(
          fast.id,
          draft.protocol,
          start: draft.start,
          end: draft.end,
        );
    if (!mounted) return;
    setState(() {
      _selected = draft.start;
      _focused = draft.start;
    });
    messenger.showSnackBar(const SnackBar(content: Text('Fast updated')));
  }

  Future<void> _addManualFast(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final draft = await showAddFastDialog(
      context,
      initialProtocol: FastingProtocol.byId(ref.read(settingsProvider).defaultProtocolId),
    );
    if (draft == null) return;
    await ref.read(fastRepositoryProvider).addCompleted(
          draft.protocol,
          start: draft.start,
          end: draft.end,
        );
    if (!mounted) return;
    setState(() {
      _selected = draft.start;
      _focused = draft.start;
    });
    messenger.showSnackBar(const SnackBar(content: Text('Fast added')));
  }

  @override
  Widget build(BuildContext context) {
    final fasts = ref.watch(allFastsProvider).value ?? const <Fast>[];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Group by the day each fast started (a fast crossing midnight counts for its start day).
    final byDay = <DateTime, List<Fast>>{};
    for (final f in fasts) {
      (byDay[dayOf(f.startTime)] ??= []).add(f);
    }
    final selectedFasts = byDay[dayOf(_selected)] ?? const <Fast>[];

    final records = [
      for (final f in fasts) FastRecord(start: f.startTime, end: f.endTime, goal: f.goal),
    ];
    final streak = currentStreak(records, DateTime.now());
    final best = longestStreak(records);
    final avg = averageCompleted(records);
    final monthCount = fasts
        .where((f) => f.endTime != null && f.startTime.year == _focused.year && f.startTime.month == _focused.month)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addManualFast(context),
        icon: const Icon(Icons.add),
        label: const Text('Add fast'),
        backgroundColor: Brand.violet,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: _StatTile(icon: Icons.local_fire_department, label: 'Streak', value: '$streak d', colors: const [Brand.sun, Brand.pink])),
              const SizedBox(width: 10),
              Expanded(child: _StatTile(icon: Icons.emoji_events, label: 'Best', value: '$best d', colors: const [Brand.violet, Brand.sky])),
              const SizedBox(width: 10),
              Expanded(child: _StatTile(icon: Icons.timer, label: 'Average', value: avg == null ? '–' : _fmtH(avg), colors: const [Brand.mint, Brand.sky])),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: TableCalendar<Fast>(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2100, 12, 31),
                focusedDay: _focused,
                selectedDayPredicate: (d) => isSameDay(d, _selected),
                eventLoader: (d) => byDay[dayOf(d)] ?? const [],
                headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    border: Border.all(color: Brand.violet, width: 2),
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: const BoxDecoration(gradient: Brand.gradient, shape: BoxShape.circle),
                  markerSize: 0,
                ),
                calendarBuilders: CalendarBuilders<Fast>(
                  markerBuilder: (context, day, events) {
                    if (events.isEmpty) return null;
                    final met = events.any((f) => f.goalReached());
                    return Positioned(
                      bottom: 4,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: met ? Brand.mint : Brand.sun,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                ),
                onDaySelected: (selected, focused) => setState(() {
                  _selected = selected;
                  _focused = focused;
                }),
                onPageChanged: (focused) => setState(() => _focused = focused),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                _Legend(color: Brand.mint, text: 'Goal met'),
                const SizedBox(width: 14),
                _Legend(color: Brand.sun, text: 'Goal missed'),
                const Spacer(),
                Text('$monthCount this month', style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            DateFormat.yMMMMEEEEd().format(_selected),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          if (selectedFasts.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('No fasts on this day.', style: theme.textTheme.bodyMedium),
              ),
            )
          else
            for (final f in selectedFasts)
              _FastTile(fast: f, onTap: () => _editFast(context, f)),
        ],
      ),
    );
  }
}

String _fmtH(Duration d) => '${(d.inMinutes / 60).toStringAsFixed(1)} h';

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value, required this.colors});

  final IconData icon;
  final String label;
  final String value;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _FastTile extends ConsumerWidget {
  const _FastTile({required this.fast, required this.onTap});

  final Fast fast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = DateFormat.Hm();
    final elapsed = fast.elapsed();
    final met = fast.goalReached();
    final endText = fast.endTime == null ? 'in progress' : fmt.format(fast.endTime!);
    final color = met ? Brand.mint : Brand.sun;

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
          child: Icon(met ? Icons.check_rounded : Icons.timelapse, color: color),
        ),
        title: Text(
          '${fast.protocol.label} · ${_fmtH(elapsed)}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text('${fmt.format(fast.startTime)} → $endText'),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Delete',
          onPressed: () async {
            final confirmed = await _confirmDelete(context, fast);
            if (confirmed) await ref.read(fastRepositoryProvider).delete(fast.id);
          },
        ),
      ),
    );
  }
}

/// Asks before permanently deleting a fast. Returns true only if the user confirms.
Future<bool> _confirmDelete(BuildContext context, Fast fast) async {
  final fmt = DateFormat('EEE d MMM · HH:mm');
  final end = fast.endTime == null ? 'in progress' : fmt.format(fast.endTime!);
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: Theme.of(ctx).colorScheme.error, size: 36),
      title: const Text('Delete this fast?'),
      content: Text(
        '${fast.protocol.label} fast\n'
        '${fmt.format(fast.startTime)} → $end\n\n'
        'This permanently removes it from your history and cannot be undone.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result ?? false;
}
