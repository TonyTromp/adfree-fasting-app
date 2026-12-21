/// One stage of a fast, keyed by hours since the last meal.
///
/// Descriptions are general educational information based on commonly cited
/// physiology. They are not medical advice, and individual responses vary.
class FastingPhase {
  const FastingPhase({
    required this.startHour,
    required this.endHour,
    required this.title,
    required this.summary,
    required this.bodyDoing,
    required this.youMayFeel,
    required this.tips,
    required this.color,
  });

  final double startHour;

  /// Exclusive upper bound. The last phase uses double.infinity.
  final double endHour;
  final String title;
  final String summary;
  final String bodyDoing;
  final String youMayFeel;
  final List<String> tips;

  /// Accent colour (ARGB) used across the UI for this phase.
  final int color;

  bool contains(double hours) => hours >= startHour && hours < endHour;

  String get rangeLabel {
    final end = endHour.isInfinite ? '' : '${_fmt(endHour)}h';
    return endHour.isInfinite ? '${_fmt(startHour)}h+' : '${_fmt(startHour)}–$end';
  }

  static String _fmt(double h) => h == h.roundToDouble() ? h.toInt().toString() : h.toString();

  static const all = <FastingPhase>[
    FastingPhase(
      startHour: 0,
      endHour: 4,
      title: 'Fed state',
      summary: 'Your body is still digesting your last meal.',
      bodyDoing:
          'Blood sugar and insulin are elevated while food is absorbed. Your body uses glucose from the meal for energy.',
      youMayFeel: 'Normal energy. Possibly full or sleepy after eating.',
      tips: ['Drink water.', 'Keep the first hours easy: no need to force anything.'],
      color: 0xFFFF9F1C,
    ),
    FastingPhase(
      startHour: 4,
      endHour: 8,
      title: 'Post-absorptive',
      summary: 'Digestion is finishing and insulin starts to drop.',
      bodyDoing:
          'Insulin falls and blood glucose settles. Your body begins drawing on liver glycogen (stored glucose).',
      youMayFeel: 'Hunger may come in waves. Energy is usually stable.',
      tips: ['Water, black coffee, or plain tea are fine.', 'Hunger waves pass; try a short walk.'],
      color: 0xFFFFBE0B,
    ),
    FastingPhase(
      startHour: 8,
      endHour: 12,
      title: 'Glycogen use',
      summary: 'Your body increasingly relies on stored fuel.',
      bodyDoing:
          'Insulin is low. Liver glycogen is being used up, and fat stores start to supply more of your energy.',
      youMayFeel: 'Some hunger, possibly mild headache or low energy if you usually snack.',
      tips: ['Electrolytes (a pinch of salt in water) can help.', 'Keep busy; hunger often fades.'],
      color: 0xFF06D6A0,
    ),
    FastingPhase(
      startHour: 12,
      endHour: 16,
      title: 'Fat burning',
      summary: 'Fat is now a major energy source.',
      bodyDoing:
          'Glycogen is largely depleted. Fatty acids are released from fat tissue and used for fuel, and ketone production begins to rise.',
      youMayFeel: 'Hunger may ease. Some people feel focused; others feel tired.',
      tips: ['Stay hydrated.', 'Light activity is usually well tolerated.'],
      color: 0xFF00B4D8,
    ),
    FastingPhase(
      startHour: 16,
      endHour: 24,
      title: 'Ketosis begins',
      summary: 'Ketone bodies become a significant fuel for the brain and body.',
      bodyDoing:
          'Ketone levels increase. Insulin stays low. Some research suggests autophagy (cellular cleanup) increases during longer fasts.',
      youMayFeel: 'Mental clarity for many people. Hunger is often lower than expected.',
      tips: ['Break your fast gently with a balanced meal.', 'Electrolytes matter more as fasts get longer.'],
      color: 0xFF7B2FF7,
    ),
    FastingPhase(
      startHour: 24,
      endHour: 48,
      title: 'Deep ketosis',
      summary: 'Ketosis deepens and fasting-related hormones rise.',
      bodyDoing:
          'Ketones are a major fuel. Growth hormone levels rise. Your body conserves protein and continues fat use.',
      youMayFeel: 'Possible lightheadedness or fatigue. Medical supervision is advisable for fasts this long.',
      tips: ['Check with a doctor before extended fasts.', 'Stop if you feel unwell.'],
      color: 0xFFF72585,
    ),
    FastingPhase(
      startHour: 48,
      endHour: double.infinity,
      title: 'Extended fast',
      summary: 'A prolonged fast. Only attempt with medical guidance.',
      bodyDoing:
          'Ketosis is sustained. Your body continues to rely on fat and ketones, and muscle protein breakdown is a growing concern.',
      youMayFeel: 'Weakness, dizziness, or other symptoms are possible.',
      tips: ['Seek medical supervision.', 'Refeed carefully when you stop.'],
      color: 0xFFE63946,
    ),
  ];

  /// Returns the phase for [elapsed] hours since the last meal.
  static FastingPhase forHours(double hours) {
    final h = hours < 0 ? 0.0 : hours;
    return all.lastWhere((p) => h >= p.startHour);
  }

  static int indexOf(FastingPhase phase) => all.indexOf(phase);
}
