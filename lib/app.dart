import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/calendar/calendar_screen.dart';
import 'features/log/log_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/timer/timer_screen.dart';
import 'providers.dart';
import 'services/widget_service.dart';
import 'theme.dart';

class FastingApp extends ConsumerStatefulWidget {
  const FastingApp({super.key});

  @override
  ConsumerState<FastingApp> createState() => _FastingAppState();
}

class _FastingAppState extends ConsumerState<FastingApp> {
  int _index = 0;

  static const _pages = <Widget>[
    TimerScreen(),
    CalendarScreen(),
    LogScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(notificationServiceProvider).requestPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep notifications and the home-screen widget in step with fast and settings changes.
    ref.listen(activeFastProvider, (_, next) {
      final fast = next.value;
      ref.read(notificationServiceProvider).rescheduleFast(fast, ref.read(settingsProvider));
      WidgetService.sync(fast);
    });
    ref.listen(settingsProvider, (_, next) {
      final fast = ref.read(activeFastProvider).value;
      ref.read(notificationServiceProvider).rescheduleFast(fast, next);
      ref.read(notificationServiceProvider).rescheduleEatingWindow(next);
    });

    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: 'Fasting',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Timer'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Calendar'),
            NavigationDestination(icon: Icon(Icons.monitor_weight_outlined), selectedIcon: Icon(Icons.monitor_weight), label: 'Log'),
            NavigationDestination(icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}
