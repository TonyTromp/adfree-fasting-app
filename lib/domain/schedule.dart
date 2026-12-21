/// Daily eating-window schedule. Outside the window you are fasting.
///
/// Minutes are minutes after midnight. The window may wrap past midnight
/// (e.g. 20:00 to 04:00).
class EatingSchedule {
  const EatingSchedule({required this.startMinutes, required this.endMinutes});

  final int startMinutes;
  final int endMinutes;

  /// Length of the fast implied by this window, in whole hours (rounded).
  int get fastHours {
    var fastMin = startMinutes - endMinutes;
    if (fastMin < 0) fastMin += 24 * 60;
    return (fastMin / 60).round();
  }

  bool isEating(DateTime now) {
    final m = now.hour * 60 + now.minute;
    if (startMinutes <= endMinutes) {
      return m >= startMinutes && m < endMinutes;
    }
    return m >= startMinutes || m < endMinutes;
  }

  /// Next moment strictly after [now] when the given minute-of-day occurs.
  static DateTime nextOccurrence(int minutes, DateTime now) {
    var candidate = DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
    if (!candidate.isAfter(now)) candidate = candidate.add(const Duration(days: 1));
    return candidate;
  }

  /// When the next fast begins (the end of the eating window).
  DateTime nextFastStart(DateTime now) => nextOccurrence(endMinutes, now);

  /// When the next eating window opens.
  DateTime nextEatingStart(DateTime now) => nextOccurrence(startMinutes, now);
}
