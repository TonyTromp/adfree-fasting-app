import 'package:home_widget/home_widget.dart';

import '../data/fast_repository.dart';
import '../domain/fasting_phase.dart';

/// Pushes the current fast into the Android home-screen widget.
class WidgetService {
  static const _androidWidget = 'FastingWidgetProvider';

  static Future<void> sync(Fast? fast) async {
    final phaseStarts = FastingPhase.all.map((p) => p.startHour.isInfinite ? 9999 : p.startHour).join(',');
    final phaseTitles = FastingPhase.all.map((p) => p.title).join('|');
    await HomeWidget.saveWidgetData<String>('phaseStarts', phaseStarts);
    await HomeWidget.saveWidgetData<String>('phaseTitles', phaseTitles);
    await HomeWidget.saveWidgetData<String>(
      'startMillis',
      fast == null ? '0' : fast.startTime.millisecondsSinceEpoch.toString(),
    );
    await HomeWidget.saveWidgetData<String>('goalHours', (fast?.goalHours ?? 16).toString());
    await HomeWidget.updateWidget(qualifiedAndroidName: 'com.tony.fasting_app.$_androidWidget');
  }
}
