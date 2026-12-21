/// Checks a manually entered fast. Returns an error message, or null if it is valid.
String? validateManualFast({
  required DateTime start,
  required DateTime end,
  required DateTime now,
}) {
  if (!end.isAfter(start)) return 'End must be after the start.';
  if (end.difference(start) < const Duration(minutes: 1)) return 'A fast must last at least a minute.';
  if (start.isAfter(now)) return 'Start can\'t be in the future.';
  if (end.isAfter(now)) return 'End can\'t be in the future.';
  return null;
}
