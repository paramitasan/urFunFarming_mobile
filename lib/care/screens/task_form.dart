// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../care_api.dart';
import 'care_page.dart';

/// The six activities of the model, in the website's order.
const careActivities = {
  'water': 'Water',
  'fertilize': 'Fertilize',
  'prune': 'Prune',
  'check_ph': 'Check pH',
  'harvest': 'Harvest',
  'other': 'Other'
};

const careStatuses = {
  'todo': 'To do',
  'in_progress': 'In progress',
  'completed': 'Completed'
};

/// /care/new/ and /care/<id>/edit/ in one page: a new task when [task] is
/// null, otherwise that task again.
class TaskForm extends StatefulWidget {
  const TaskForm(this.api, {this.task, super.key});
  final CareApi api;
  final CareTask? task;
  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final notes = TextEditingController();
  final date = TextEditingController();
  final time = TextEditingController();
  late Future<List<CarePlanting>> plantings;
  int? planting;
  String activity = 'water', status = 'todo', error = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    plantings = widget.api.plantings();
    final task = widget.task;
    if (task != null) {
      planting = task.planting;
      activity = task.activity;
      status = task.status;
      title.text = task.title;
      notes.text = task.notes;
      date.text = task.targetDate;
      time.text = task.targetTime ?? '';
    }
  }

  @override
  void dispose() {
    title.dispose();
    notes.dispose();
    date.dispose();
    time.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final today = DateTime.now();
    final current = DateTime.tryParse(date.text) ?? today;
    // Django keeps old tasks with any target_date, and showDatePicker asserts
    // when initialDate falls outside the range, so widen it for that task.
    final first = DateTime(today.year - 1), last = DateTime(today.year + 2);
    final picked = await showDatePicker(
        context: context,
        initialDate: current,
        firstDate: current.isBefore(first) ? current : first,
        lastDate: current.isAfter(last) ? current : last);
    if (picked != null) {
      setState(() => date.text = picked.toIso8601String().split('T').first);
    }
  }

  Future<void> pickTime() async {
    final parts = time.text.split(':');
    final picked = await showTimePicker(
        context: context,
        initialTime: parts.length == 2
            ? TimeOfDay(
                hour: int.tryParse(parts[0]) ?? 7,
                minute: int.tryParse(parts[1]) ?? 0)
            : const TimeOfDay(hour: 7, minute: 0));
    if (picked != null) {
      setState(() => time.text = '${_two(picked.hour)}:${_two(picked.minute)}');
    }
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = '';
    });
    final body = {
      'activity': activity,
      'planting': planting,
      'title': title.text.trim(),
      'target_date': date.text,
      'target_time': time.text.isEmpty ? null : time.text,
      'notes': notes.text.trim(),
      'status': status
    };
    final task = widget.task;
    // The server's own rules decide the rest, a blank title included: a 400
    // comes back as text under the form.
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (task == null) {
        await widget.api.createTask(body);
      } else {
        await widget.api.updateTask(task.id, body);
      }
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
          content: Text(task == null ? 'Task added.' : 'Task saved.')));
      Navigator.pop(context, true);
    } on CareFailure catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = careMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    return Scaffold(
        appBar:
            AppBar(title: Text(editing ? 'Edit care task' : 'Add a care task')),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: FutureBuilder<List<CarePlanting>>(
                        future: plantings,
                        builder: (context, snap) {
                          if (snap.connectionState != ConnectionState.done) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (snap.hasError) {
                            return ListView(
                                padding: const EdgeInsets.all(20),
                                children: [
                                  CareProblem(snap.error!),
                                  TextButton(
                                      onPressed: () => setState(() =>
                                          plantings = widget.api.plantings()),
                                      child: const Text('Retry'))
                                ]);
                          }
                          final options = snap.requireData;
                          if (options.isEmpty) {
                            // Like the website: a task belongs to a planting.
                            return const Padding(
                                padding: EdgeInsets.all(28),
                                child: Text(
                                    'Add a planting first. Care tasks belong '
                                    'to a planting, so add one to a garden '
                                    'and come back.'));
                          }
                          return fields(options, editing);
                        })))));
  }

  Widget fields(List<CarePlanting> options, bool editing) => Form(
      key: form,
      // Without this a message stays red after the field is filled in, until
      // the next tap on Save
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        CareChoice<String>(
            label: 'Activity',
            value: activity,
            items: careActivities,
            onChanged: (v) => setState(() => activity = v)),
        const SizedBox(height: 12),
        CareChoice<int>(
            label: 'Planting',
            // A planting that is no longer in the picker would assert, so the
            // field starts empty instead.
            value: options.any((p) => p.id == planting) ? planting : null,
            items: {for (final p in options) p.id: p.label},
            hint: 'Choose a planting',
            validator: (v) => v == null ? 'Choose a planting.' : null,
            onChanged: (v) => setState(() => planting = v)),
        const SizedBox(height: 12),
        TextFormField(
            controller: title,
            decoration: const InputDecoration(
                labelText: 'Title',
                helperText: 'Leave blank to use the activity and plant.')),
        const SizedBox(height: 12),
        TextFormField(
            controller: date,
            readOnly: true,
            onTap: pickDate,
            decoration: const InputDecoration(
                labelText: 'Completion target',
                suffixIcon: Icon(Icons.event_outlined)),
            validator: (v) =>
                (v ?? '').isEmpty ? 'Pick a completion target date.' : null),
        const SizedBox(height: 12),
        TextFormField(
            controller: time,
            readOnly: true,
            onTap: pickTime,
            decoration: InputDecoration(
                labelText: 'Time',
                helperText: 'Optional.',
                suffixIcon: time.text.isEmpty
                    ? const Icon(Icons.schedule_outlined)
                    : IconButton(
                        tooltip: 'Clear the time',
                        onPressed: () => setState(() => time.clear()),
                        icon: const Icon(Icons.close)))),
        const SizedBox(height: 12),
        TextFormField(
            controller: notes,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: 'Notes (private)',
                helperText: 'Only you can see your notes and tasks.')),
        const SizedBox(height: 12),
        CareChoice<String>(
            label: 'Status',
            value: status,
            items: careStatuses,
            onChanged: (v) => setState(() => status = v)),
        if (error.isNotEmpty) CareProblem(error),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy
                ? 'Saving…'
                : editing
                    ? 'Save changes'
                    : 'Save task')),
        const SizedBox(height: 12)
      ]));
}

String _two(int n) => '$n'.padLeft(2, '0');

/// A dropdown of [items], keeping their order. Same idea as the marketplace's
/// Choice, kept in care so the module stands on its own.
class CareChoice<T> extends StatelessWidget {
  const CareChoice(
      {super.key,
      required this.label,
      required this.value,
      required this.items,
      required this.onChanged,
      this.hint,
      this.validator});
  final String label;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  final String? hint;
  final String? Function(T?)? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
      // `initialValue` does not exist on Flutter 3.24.5, `value` does the
      // same there and here (see the team rules in README.md).
      // ignore: deprecated_member_use
      value: value,
      isExpanded: true,
      hint: hint == null ? null : Text(hint!),
      decoration: InputDecoration(labelText: label),
      validator: validator,
      items: [
        for (final item in items.entries)
          DropdownMenuItem(
              value: item.key,
              // A planting label is as long as its plant and garden names.
              child: Text(item.value,
                  maxLines: 1, overflow: TextOverflow.ellipsis))
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      });
}
