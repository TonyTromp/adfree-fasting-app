import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/app_settings.dart';
import '../../data/fast_repository.dart';
import '../../domain/fasting_phase.dart';
import '../../domain/fasting_protocol.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../phases/phase_detail_screen.dart';

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeFastProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Fasting')),
      body: active.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (fast) => fast == null ? const _IdleView() : _ActiveView(fast: fast),
      ),
    );
  }
}

class _IdleView extends ConsumerWidget {
  const _IdleView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedProtocolProvider);
    final settings = ref.watch(settingsProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (settings.scheduleEnabled) _ScheduleCard(settings: settings, now: now),
        const SizedBox(height: 8),
        Text('Choose a schedule', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in FastingProtocol.presets)
              _ProtocolChip(
                label: '${p.label} · ${p.name}',
                selected: selected.id == p.id,
                onTap: () => ref.read(selectedProtocolProvider.notifier).select(p),
              ),
            _ProtocolChip(
              label: selected.id == FastingProtocol.custom ? 'Custom ${selected.fastHours}h' : 'Custom',
              selected: selected.id == FastingProtocol.custom,
              onTap: () async {
                final hours = await _pickCustomHours(context, selected.fastHours);
                if (hours != null) {
                  ref.read(selectedProtocolProvider.notifier).select(FastingProtocol.customHours(hours));
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        Center(
          child: _RingTimer(
            progress: 0,
            color: Brand.violet,
            centerLabel: '00:00:00',
            subLabel: 'Goal ${selected.fastHours} h',
            milestones: _milestonesFor(selected.fastHours, 0),
          ),
        ),
        const SizedBox(height: 12),
        _MilestoneLegend(milestones: _milestonesFor(selected.fastHours, 0)),
        const SizedBox(height: 24),
        _GradientButton(
          icon: Icons.play_arrow_rounded,
          label: 'Start fasting',
          onPressed: () => ref.read(fastRepositoryProvider).start(selected),
        ),
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.settings, required this.now});

  final AppSettings settings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final schedule = EatingSchedule(
      startMinutes: settings.eatingStartMinutes,
      endMinutes: settings.eatingEndMinutes,
    );
    final eating = schedule.isEating(now);
    final next = eating ? schedule.nextFastStart(now) : schedule.nextEatingStart(now);
    final until = next.difference(now);

    return GradientCard(
      gradient: Brand.fromAccent(eating ? Brand.sun : Brand.sky),
      child: Row(
        children: [
          Icon(eating ? Icons.restaurant : Icons.bedtime, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eating
                      ? 'Eating window · closes ${_clock(settings.eatingEndMinutes)}'
                      : 'Fasting window · eating ${_clock(settings.eatingStartMinutes)}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  '${eating ? 'Fast begins' : 'Eating opens'} in ${_hm(until)} · ${schedule.fastHours}h fast',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveView extends ConsumerWidget {
  const _ActiveView({required this.fast});

  final Fast fast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild every second; elapsed is always derived from timestamps.
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final elapsed = fast.elapsed(now);
    final hours = elapsed.inMilliseconds / Duration.millisecondsPerHour;
    final phase = FastingPhase.forHours(hours);
    final color = Color(phase.color);
    final goalProgress = (elapsed.inSeconds / fast.goal.inSeconds).clamp(0.0, 1.0);
    final remaining = fast.goal - elapsed;
    final theme = Theme.of(context);
    final fmt = DateFormat('EEE d MMM · HH:mm');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Center(
          child: _RingTimer(
            progress: goalProgress,
            color: color,
            centerLabel: _hms(elapsed),
            subLabel: remaining.isNegative ? 'Goal reached 🎉' : '${_hms(remaining)} left',
            milestones: _milestonesFor(fast.goalHours, hours),
            markerFraction: goalProgress,
          ),
        ),
        const SizedBox(height: 12),
        _MilestoneLegend(milestones: _milestonesFor(fast.goalHours, hours)),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Started ${fmt.format(fast.startTime)} · ${fast.protocol.label}',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PhaseDetailScreen()),
          ),
          child: GradientCard(
            gradient: Brand.fromAccent(color),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 20),
                    const SizedBox(width: 8),
                    Text('CURRENT PHASE · ${phase.rangeLabel}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
                    const Spacer(),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                const SizedBox(height: 10),
                Text(phase.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(phase.summary, style: const TextStyle(fontSize: 14, height: 1.3)),
                const SizedBox(height: 14),
                _PhaseTimeline(currentHours: hours),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.edit_calendar),
                label: const Text('Edit start'),
                onPressed: () => _editStart(context, ref),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Stop'),
                onPressed: () => ref.read(fastRepositoryProvider).stop(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _editStart(BuildContext context, WidgetRef ref) async {
    final initial = fast.startTime;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    final newStart = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (newStart.isAfter(DateTime.now())) return;
    await ref.read(fastRepositoryProvider).editStart(fast.id, newStart);
  }
}

/// Horizontal strip showing all phases, with the current one highlighted.
class _PhaseTimeline extends StatelessWidget {
  const _PhaseTimeline({required this.currentHours});

  final double currentHours;

  @override
  Widget build(BuildContext context) {
    final current = FastingPhase.forHours(currentHours);
    return Row(
      children: [
        for (final p in FastingPhase.all)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: p == current ? 10 : 6,
              decoration: BoxDecoration(
                color: p == current
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProtocolChip extends StatelessWidget {
  const _ProtocolChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: selected ? Brand.gradient : null,
        color: selected ? null : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: Brand.gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Brand.pink.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 26),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _hms(Duration d) {
  final s = d.isNegative ? Duration.zero : d;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(s.inHours)}:${two(s.inMinutes % 60)}:${two(s.inSeconds % 60)}';
}

String _clock(int minutesAfterMidnight) {
  final h = minutesAfterMidnight ~/ 60;
  final m = minutesAfterMidnight % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String _hm(Duration d) {
  final s = d.isNegative ? Duration.zero : d;
  return '${s.inHours}h ${(s.inMinutes % 60).toString().padLeft(2, '0')}m';
}

Future<int?> _pickCustomHours(BuildContext context, int current) {
  return showDialog<int>(
    context: context,
    builder: (ctx) {
      int value = current;
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Fast length (hours)'),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                onPressed: value > 1 ? () => setState(() => value--) : null,
              ),
              Text('$value h', style: Theme.of(ctx).textTheme.headlineSmall),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: value < 23 ? () => setState(() => value++) : null,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, value), child: const Text('OK')),
          ],
        ),
      );
    },
  );
}

/// A phase boundary shown on the ring, at [fraction] of the goal.
class _Milestone {
  const _Milestone({
    required this.hours,
    required this.fraction,
    required this.color,
    required this.title,
    required this.reached,
  });

  final int hours;
  final double fraction;
  final Color color;
  final String title;
  final bool reached;
}

/// One milestone per phase start that falls inside the goal (phase 0 is skipped),
/// plus a goal marker once the goal is reached.
List<_Milestone> _milestonesFor(int goalHours, double elapsedHours) {
  return [
    for (final p in FastingPhase.all)
      if (p.startHour > 0 && p.startHour < goalHours)
        _Milestone(
          hours: p.startHour.round(),
          fraction: p.startHour / goalHours,
          color: Color(p.color),
          title: p.title,
          reached: elapsedHours >= p.startHour,
        ),
    if (elapsedHours >= goalHours)
      _Milestone(
        hours: goalHours,
        fraction: 1,
        color: Brand.pink,
        title: 'Goal reached',
        reached: true,
      ),
  ];
}

/// Colour-coded key for the milestones on the ring.
class _MilestoneLegend extends StatelessWidget {
  const _MilestoneLegend({required this.milestones});

  final List<_Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    if (milestones.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 8,
      children: [
        for (final m in milestones)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: m.reached ? m.color : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: m.color, width: 2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${m.hours}h ${m.title}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: m.reached ? FontWeight.w700 : FontWeight.w500,
                  color: m.reached ? m.color : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Circular progress ring with a gradient-tinted arc and phase milestones.
class _RingTimer extends StatelessWidget {
  const _RingTimer({
    required this.progress,
    required this.color,
    required this.centerLabel,
    required this.subLabel,
    this.milestones = const [],
    this.markerFraction,
  });

  final double progress;
  final Color color;
  final String centerLabel;
  final String subLabel;
  final List<_Milestone> milestones;

  /// Where the flame sits on the ring (0 to 1 of the goal), or null to hide it.
  final double? markerFraction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 270,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(270, 270),
            painter: _RingPainter(
              progress: progress,
              color: color,
              track: theme.colorScheme.surfaceContainerHighest,
              milestones: milestones,
              markerFraction: markerFraction,
              surface: theme.colorScheme.surface,
              outline: theme.colorScheme.outline,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerLabel,
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(subLabel, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.milestones,
    required this.markerFraction,
    required this.surface,
    required this.outline,
  });

  final double progress;
  final Color color;
  final Color track;
  final List<_Milestone> milestones;
  final double? markerFraction;
  final Color surface;
  final Color outline;

  static const _stroke = 22.0;

  /// Brand gradient that wraps around the whole circle. The arc shows the part of it up to the progress point.
  static const _ringColors = [Brand.violet, Brand.pink, Brand.sun, Brand.mint, Brand.sky, Brand.violet];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(_stroke / 2);
    final center = size.center(Offset.zero);
    final radius = arcRect.width / 2;

    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke,
    );

    if (progress > 0) {
      final sweep = math.pi * 2 * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _stroke
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 3 / 2,
          colors: _ringColors,
        ).createShader(arcRect);
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, paint);
    }

    // Milestone markers sit on the track at each phase start.
    for (final m in milestones) {
      final angle = -math.pi / 2 + math.pi * 2 * m.fraction;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawCircle(pos, 14, Paint()..color = surface);
      canvas.drawCircle(
        pos,
        m.reached ? 10 : 9,
        Paint()..color = m.reached ? m.color : surface,
      );
      canvas.drawCircle(
        pos,
        10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = m.reached ? surface : m.color,
      );
    }

    // The flame marks elapsed time on the ring.
    final f = markerFraction;
    if (f != null) {
      final angle = -math.pi / 2 + math.pi * 2 * f.clamp(0.0, 1.0);
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      _paintFlameMarker(canvas, pos, _ringColorAt(f));
    }
  }

  /// Solid colour of the ring gradient at [t] (0 to 1 around the circle).
  static Color _ringColorAt(double t) {
    final colors = _ringColors;
    final scaled = t.clamp(0.0, 1.0) * (colors.length - 1);
    final i = scaled.floor().clamp(0, colors.length - 2);
    return Color.lerp(colors[i], colors[i + 1], scaled - i)!;
  }

  /// Flame marker: white background with a border in the ring colour at this point,
  /// and a yellow-to-red flame glyph.
  static void _paintFlameMarker(Canvas canvas, Offset pos, Color background) {
    canvas.drawCircle(pos, 23, Paint()..color = background);
    canvas.drawCircle(pos, 20, Paint()..color = Colors.white);

    final icon = Icons.local_fire_department;
    const fontSize = 38.0;
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: fontSize, height: 1),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();

    // Gradient across the glyph's own bounds: yellow at the base (core), red at the tip.
    final origin = pos - Offset(tp.width / 2, tp.height / 2);
    final bounds = Rect.fromLTWH(origin.dx, origin.dy, tp.width, tp.height);
    final gradient = const LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [Color(0xFFFFEA00), Color(0xFFD50000)], // bright yellow core at the base, deep red tip
    ).createShader(bounds);

    final flame = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: fontSize,
          height: 1,
          foreground: Paint()..shader = gradient,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    flame.paint(canvas, origin);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.milestones.length != milestones.length ||
      old.markerFraction != markerFraction ||
      old.surface != surface ||
      old.outline != outline ||
      _differs(old.milestones, milestones);

  static bool _differs(List<_Milestone> a, List<_Milestone> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].reached != b[i].reached || a[i].fraction != b[i].fraction) {
        return true;
      }
    }
    return false;
  }
}
