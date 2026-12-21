import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/fasting_protocol.dart';
import '../../domain/manual_fast.dart';

/// A manually entered fast, before it is saved.
class ManualFastDraft {
  const ManualFastDraft({required this.protocol, required this.start, required this.end});

  final FastingProtocol protocol;
  final DateTime start;
  final DateTime end;
}

/// Form to add a finished fast by entering its start and stop date and time.
/// Form to add a finished fast, or edit one when [initialStart] and [initialEnd] are given.
Future<ManualFastDraft?> showAddFastDialog(
  BuildContext context, {
  FastingProtocol? initialProtocol,
  DateTime? initialStart,
  DateTime? initialEnd,
}) {
  return showDialog<ManualFastDraft>(
    context: context,
    builder: (_) => _AddFastDialog(
      initialProtocol: initialProtocol ?? FastingProtocol.presets[2],
      initialStart: initialStart,
      initialEnd: initialEnd,
    ),
  );
}

class _AddFastDialog extends StatefulWidget {
  const _AddFastDialog({required this.initialProtocol, this.initialStart, this.initialEnd});

  final FastingProtocol initialProtocol;
  final DateTime? initialStart;
  final DateTime? initialEnd;

  @override
  State<_AddFastDialog> createState() => _AddFastDialogState();
}

class _AddFastDialogState extends State<_AddFastDialog> {
  late FastingProtocol _protocol = widget.initialProtocol;
  late DateTime _end = widget.initialEnd ?? _roundedNow();
  late DateTime _start = widget.initialStart ?? _end.subtract(Duration(hours: widget.initialProtocol.fastHours));
  bool get _isEdit => widget.initialStart != null;

  static final _dateFmt = DateFormat('EEE d MMM yyyy');
  static final _timeFmt = DateFormat.Hm();

  static DateTime _roundedNow() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, n.hour, n.minute - n.minute % 5);
  }

  Future<void> _pick({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = validateManualFast(start: _start, end: _end, now: DateTime.now());
    final duration = _end.difference(_start);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(_isEdit ? 'Edit fast' : 'Add a fast'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<FastingProtocol>(
              initialValue: _protocol,
              decoration: const InputDecoration(labelText: 'Schedule'),
              items: [
                for (final p in FastingProtocol.presets)
                  DropdownMenuItem(value: p, child: Text('${p.label} · ${p.name}')),
              ],
              onChanged: (p) {
                if (p != null) setState(() => _protocol = p);
              },
            ),
            const SizedBox(height: 12),
            _DateTimeRow(
              icon: Icons.play_circle_outline,
              label: 'Start',
              value: '${_dateFmt.format(_start)} · ${_timeFmt.format(_start)}',
              onTap: () => _pick(isStart: true),
            ),
            _DateTimeRow(
              icon: Icons.stop_circle_outlined,
              label: 'Stop',
              value: '${_dateFmt.format(_end)} · ${_timeFmt.format(_end)}',
              onTap: () => _pick(isStart: false),
            ),
            const SizedBox(height: 12),
            Text(
              'Duration: ${(duration.inMinutes / 60).toStringAsFixed(1)} h',
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(error, style: TextStyle(color: theme.colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: error == null
              ? () => Navigator.pop(
                    context,
                    ManualFastDraft(protocol: _protocol, start: _start, end: _end),
                  )
              : null,
          child: Text(_isEdit ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      trailing: const Icon(Icons.edit_calendar_outlined),
      onTap: onTap,
    );
  }
}
