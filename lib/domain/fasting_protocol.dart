/// A fasting schedule, expressed as hours fasted per day (eating window = 24 - fastHours).
class FastingProtocol {
  const FastingProtocol({
    required this.id,
    required this.name,
    required this.fastHours,
  });

  final String id;
  final String name;
  final int fastHours;

  int get eatHours => 24 - fastHours;

  /// Label like "16:8".
  String get label => '$fastHours:$eatHours';

  Duration get goal => Duration(hours: fastHours);

  static const custom = 'custom';

  static const presets = <FastingProtocol>[
    FastingProtocol(id: '12_12', name: 'Beginner', fastHours: 12),
    FastingProtocol(id: '14_10', name: 'Relaxed', fastHours: 14),
    FastingProtocol(id: '16_8', name: 'Popular', fastHours: 16),
    FastingProtocol(id: '18_6', name: 'Advanced', fastHours: 18),
    FastingProtocol(id: '20_4', name: 'Warrior', fastHours: 20),
    FastingProtocol(id: '23_1', name: 'OMAD', fastHours: 23),
  ];

  static FastingProtocol byId(String id) => presets.firstWhere(
        (p) => p.id == id,
        orElse: () => presets[2],
      );

  /// A custom protocol with any fast length between 1 and 23 hours (e.g. 16 for a 16:8 style).
  static FastingProtocol customHours(int hours) {
    assert(hours >= 1 && hours <= 23);
    return FastingProtocol(id: custom, name: 'Custom', fastHours: hours);
  }
}
