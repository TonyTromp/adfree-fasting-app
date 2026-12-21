/// Summary numbers for the calendar header. Pure functions over (start, end, goal) records.
class FastRecord {
  const FastRecord({required this.start, required this.end, required this.goal});

  final DateTime start;

  /// Null for an active fast.
  final DateTime? end;
  final Duration goal;

  Duration get elapsed => (end ?? DateTime.now()).difference(start);
  bool get goalMet => end != null && elapsed >= goal;
}

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Consecutive days (ending today, or yesterday if today has none yet) on which a
/// completed fast met its goal.
int currentStreak(List<FastRecord> fasts, DateTime now) {
  final goalDays = {for (final f in fasts) if (f.goalMet) dayOf(f.start)};
  var day = dayOf(now);
  if (!goalDays.contains(day)) day = day.subtract(const Duration(days: 1));
  var streak = 0;
  while (goalDays.contains(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Longest run of consecutive goal-met days in the whole history.
int longestStreak(List<FastRecord> fasts) {
  final days = ({for (final f in fasts) if (f.goalMet) dayOf(f.start)}).toList()..sort();
  var best = 0;
  var run = 0;
  DateTime? prev;
  for (final d in days) {
    run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}

/// Average duration of completed fasts, or null if none.
Duration? averageCompleted(List<FastRecord> fasts) {
  final done = fasts.where((f) => f.end != null).toList();
  if (done.isEmpty) return null;
  final totalMs = done.fold<int>(0, (s, f) => s + f.elapsed.inMilliseconds);
  return Duration(milliseconds: totalMs ~/ done.length);
}
