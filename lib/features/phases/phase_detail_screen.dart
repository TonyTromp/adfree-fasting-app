import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/fasting_phase.dart';
import '../../providers.dart';
import '../../theme.dart';

class PhaseDetailScreen extends ConsumerWidget {
  const PhaseDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fast = ref.watch(activeFastProvider).value;
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final hours = fast == null ? null : fast.elapsed(now).inMilliseconds / Duration.millisecondsPerHour;
    final current = hours == null ? null : FastingPhase.forHours(hours);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fasting phases'),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (hours != null)
            GradientCard(
              gradient: Brand.fromAccent(Color(current!.color)),
              child: Row(
                children: [
                  const Icon(Icons.timelapse, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'You are ${hours.toStringAsFixed(1)} h into your fast, in "${current.title}".',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3),
                    ),
                  ),
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Start a fast to see which phase you are in.', style: theme.textTheme.bodyLarge),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'General information only, not medical advice. Timing varies by person. '
                      'Consult a doctor before fasting, especially if you are pregnant, have diabetes, or take medication.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final phase in FastingPhase.all)
            _PhaseTile(phase: phase, isCurrent: identical(phase, current)),
        ],
      ),
    );
  }
}

class _PhaseTile extends StatelessWidget {
  const _PhaseTile({required this.phase, required this.isCurrent});

  final FastingPhase phase;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(phase.color);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isCurrent ? color : Colors.transparent, width: 2),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isCurrent,
          shape: const RoundedRectangleBorder(),
          leading: Container(
            width: 14,
            height: 44,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
          ),
          title: Text(phase.title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(
            isCurrent ? 'You are here · ${phase.rangeLabel}' : phase.rangeLabel,
            style: TextStyle(color: isCurrent ? color : null, fontWeight: isCurrent ? FontWeight.w700 : null),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(phase.summary, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _Section(icon: Icons.biotech, title: 'What your body is doing', color: color, text: phase.bodyDoing),
            const SizedBox(height: 10),
            _Section(icon: Icons.mood, title: 'What you may feel', color: color, text: phase.youMayFeel),
            const SizedBox(height: 10),
            Text('Tips', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            for (final tip in phase.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $tip'),
              ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.color, required this.text});

  final IconData icon;
  final String title;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }
}
