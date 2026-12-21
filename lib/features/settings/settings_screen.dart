import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/fasting_protocol.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    final schedule = EatingSchedule(startMinutes: s.eatingStartMinutes, endMinutes: s.eatingEndMinutes);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _Section(
            title: 'Appearance',
            colors: const [Brand.sky, Brand.violet],
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                      ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.phone_android)),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (v) => notifier.update((x) => x.copyWith(themeMode: v.first)),
                  ),
                ),
              ),
            ],
          ),
          _Section(
            title: 'Notifications',
            colors: const [Brand.violet, Brand.pink],
            children: [
              SwitchListTile(
                title: const Text('Fasting alerts'),
                subtitle: const Text('Phase changes and goal reached during a fast'),
                value: s.notificationsEnabled,
                onChanged: (v) => notifier.update((x) => x.copyWith(notificationsEnabled: v)),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Send a test notification'),
                onTap: () async {
                  await ref.read(notificationServiceProvider).requestPermissions();
                  await ref.read(notificationServiceProvider).showTest();
                },
              ),
            ],
          ),
          _Section(
            title: 'Eating-window schedule',
            colors: const [Brand.mint, Brand.sky],
            children: [
              SwitchListTile(
                title: const Text('Follow a daily eating window'),
                subtitle: Text(s.scheduleEnabled
                    ? 'Fast for ${schedule.fastHours} h outside the window'
                    : 'Off: you start and stop fasts manually'),
                value: s.scheduleEnabled,
                onChanged: (v) => notifier.update((x) => x.copyWith(scheduleEnabled: v)),
              ),
              ListTile(
                enabled: s.scheduleEnabled,
                leading: const Icon(Icons.restaurant),
                title: const Text('Eating window opens'),
                trailing: Text(s.eatingStart.format(context), style: theme.textTheme.titleMedium),
                onTap: () => _pickTime(context, ref, s.eatingStart, isStart: true),
              ),
              ListTile(
                enabled: s.scheduleEnabled,
                leading: const Icon(Icons.bedtime),
                title: const Text('Eating window closes'),
                trailing: Text(s.eatingEnd.format(context), style: theme.textTheme.titleMedium),
                onTap: () => _pickTime(context, ref, s.eatingEnd, isStart: false),
              ),
            ],
          ),
          _Section(
            title: 'Defaults',
            colors: const [Brand.sun, Brand.pink],
            children: [
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('Default schedule'),
                trailing: DropdownButton<String>(
                  value: FastingProtocol.presets.any((p) => p.id == s.defaultProtocolId)
                      ? s.defaultProtocolId
                      : '16_8',
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final p in FastingProtocol.presets)
                      DropdownMenuItem(value: p.id, child: Text('${p.label} · ${p.name}')),
                  ],
                  onChanged: (v) {
                    if (v != null) notifier.update((x) => x.copyWith(defaultProtocolId: v));
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.water_drop),
                title: const Text('Daily water goal'),
                subtitle: Slider(
                  min: 1000,
                  max: 4000,
                  divisions: 12,
                  label: '${(s.waterGoalMl / 1000).toStringAsFixed(2)} L',
                  value: s.waterGoalMl.toDouble(),
                  onChanged: (v) => notifier.update((x) => x.copyWith(waterGoalMl: v.round())),
                ),
                trailing: Text('${(s.waterGoalMl / 1000).toStringAsFixed(2)} L'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Fasting Companion stores all data on this device only. It gives general information, not medical advice. '
                'Check with a doctor before fasting, especially if you are pregnant, have diabetes, or take medication.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref, TimeOfDay initial, {required bool isStart}) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final current = ref.read(settingsProvider);
    final start = isStart ? picked : current.eatingStart;
    final end = isStart ? current.eatingEnd : picked;
    await ref.read(settingsProvider.notifier).setEatingWindow(start, end);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.colors, required this.children});

  final String title;
  final List<Color> colors;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: ShaderMask(
              shaderCallback: (r) => LinearGradient(colors: colors).createShader(r),
              child: Text(
                title.toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 12),
              ),
            ),
          ),
          Card(child: Column(children: children)),
        ],
      ),
    );
  }
}
