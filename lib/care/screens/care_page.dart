// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import '../care_api.dart';
import 'task_form.dart';

/// The status tabs of the website, in its order. The counts come from the
/// `totals` of the task list, which always counts every task.
const careStatusFilters = {
  'todo': 'To do',
  'in_progress': 'In progress',
  'completed': 'Completed',
  'all': 'All'
};

/// The website's sort order select.
const careSorts = {
  'soonest': 'Soonest first',
  'latest': 'Latest first',
  'plant': 'Plant A-Z',
  'newest': 'Recently added'
};

/// Plant care, the app's side of /care/: the weather card for today, the
/// grower's limits, and the task list with its filters.
class CarePage extends StatefulWidget {
  const CarePage({super.key, required this.api});
  final CareApi api;
  @override
  State<CarePage> createState() => _CarePageState();
}

class _CarePageState extends State<CarePage> {
  String status = 'todo', sort = 'soonest';
  int page = 1;
  Map<String, int> totals = {};
  late Future<CareTaskPage> pending;
  late Future<CareWeather> weather;
  late Future<CareLimits> limits;

  @override
  void initState() {
    super.initState();
    pending = fetch();
    weather = widget.api.weather();
    limits = widget.api.limits();
  }

  Future<CareTaskPage> fetch() async {
    final data = await widget.api.tasks(status: status, sort: sort, page: page);
    // The tab counts belong to the whole list, so they outlive the filter.
    if (mounted) setState(() => totals = data.totals);
    return data;
  }

  void refresh({bool first = false}) => setState(() {
        if (first) page = 1;
        pending = fetch();
      });

  // The limits decide which forecast slots are green, so the card reloads too.
  void refreshLimits() => setState(() {
        limits = widget.api.limits();
        weather = widget.api.weather();
      });

  void note(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> open({CareTask? task}) async {
    final saved = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => TaskForm(widget.api, task: task)));
    if (saved == true && mounted) refresh(first: task == null);
  }

  Future<void> mark(CareTask task, String next) async {
    try {
      await widget.api.setStatus(task.id, next);
      if (mounted) {
        note('Marked ${careStatuses[next]!.toLowerCase()}.');
        refresh();
      }
    } on CareFailure catch (e) {
      if (mounted) note(e.message);
    }
  }

  Future<void> remove(CareTask task) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Delete this task?'),
                content: Text('“${task.title}”, ${dueLine(task)}, will '
                    'be removed. This can’t be undone.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep it')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete task'))
                ]));
    if (yes != true || !mounted) return;
    try {
      await widget.api.deleteTask(task.id);
      if (mounted) {
        note('Task deleted.');
        refresh();
      }
    } on CareFailure catch (e) {
      if (mounted) note(e.message);
    }
  }

  Future<void> editLimits(CareLimits current) async {
    final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        barrierColor: AppColors.forest.withAlpha(115), // 45%
        shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadii.lg))),
        builder: (_) => _LimitsSheet(widget.api, current));
    if (saved == true && mounted) {
      note('Limits saved.');
      refreshLimits();
    }
  }

  Widget empty(TextTheme text, ColorScheme colors) {
    // Two cases, as on the website: no tasks at all, or none with this filter.
    final none = (totals['all'] ?? 0) == 0;
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(children: [
          Text(none ? 'No tasks yet' : 'No tasks with this status',
              style: text.titleMedium),
          const SizedBox(height: 6),
          Text(
              none
                  ? 'Add one for each planting. New tasks start as “To do”.'
                  : 'Pick another filter to see the rest.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant)),
          const SizedBox(height: 12),
          if (none)
            FilledButton(
                onPressed: open, child: const Text('Add your first task'))
          else
            TextButton(
                onPressed: () {
                  status = 'all';
                  refresh(first: true);
                },
                child: const Text('Show all tasks'))
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
        onRefresh: () async {
          refresh();
          refreshLimits();
          try {
            await pending;
          } on CareFailure {/* shown in the body */}
        },
        child: ListView(
            // The bars float over the bottom of the list, as on Home.
            padding: EdgeInsets.fromLTRB(
                20, 8, 20, 20 + MediaQuery.paddingOf(context).bottom),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('CHECK THE WEATHER, PLAN YOUR CARE',
                          style: text.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              letterSpacing: 1.1)),
                      Text('Plant care', style: text.titleLarge),
                      Text('Keep a to-do list for each planting.',
                          style: TextStyle(color: colors.onSurfaceVariant))
                    ])),
                const SizedBox(width: 12),
                FilledButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.add),
                    label: const Text('Add task'))
              ]),
              const SizedBox(height: 14),
              _WeatherCard(weather),
              const SizedBox(height: 10),
              _LimitsRow(pending: limits, onEdit: editLimits),
              const SizedBox(height: 16),
              Text('Plant care tasks', style: text.titleMedium),
              Text('Only you can see your tasks and notes.',
                  style: TextStyle(color: colors.onSurfaceVariant)),
              const SizedBox(height: 12),
              CareChoice<String>(
                  label: 'Sort tasks',
                  value: sort,
                  items: careSorts,
                  onChanged: (v) {
                    sort = v;
                    refresh(first: true);
                  }),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final filter in careStatusFilters.entries)
                  ChoiceChip(
                      label: Text(totals.isEmpty
                          ? filter.value
                          : '${filter.value} (${totals[filter.key] ?? 0})'),
                      selected: status == filter.key,
                      onSelected: (_) {
                        status = filter.key;
                        refresh(first: true);
                      })
              ]),
              const SizedBox(height: 12),
              FutureBuilder<CareTaskPage>(
                  future: pending,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                          padding: EdgeInsets.all(36),
                          child: Center(child: CircularProgressIndicator()));
                    }
                    if (snap.hasError) {
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CareProblem(snap.error!),
                            TextButton(
                                onPressed: refresh, child: const Text('Retry'))
                          ]);
                    }
                    final data = snap.requireData;
                    if (data.tasks.isEmpty) return empty(text, colors);
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final task in data.tasks)
                            _TaskCard(task,
                                onEdit: () => open(task: task),
                                onMark: (v) => mark(task, v),
                                onDelete: () => remove(task)),
                          if (data.numPages > 1)
                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                      tooltip: 'Previous page',
                                      onPressed: data.page > 1
                                          ? () {
                                              page = data.page - 1;
                                              refresh();
                                            }
                                          : null,
                                      icon: const Icon(Icons.chevron_left)),
                                  Text('Page ${data.page} of ${data.numPages}'),
                                  IconButton(
                                      tooltip: 'Next page',
                                      onPressed: data.page < data.numPages
                                          ? () {
                                              page = data.page + 1;
                                              refresh();
                                            }
                                          : null,
                                      icon: const Icon(Icons.chevron_right))
                                ])
                        ]);
                  })
            ]));
  }
}

/// Today's three-hour slots, highlighted where they are within the limits,
/// with the summary line of the website's card underneath.
class _WeatherCard extends StatefulWidget {
  const _WeatherCard(this.pending);
  final Future<CareWeather> pending;

  @override
  State<_WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<_WeatherCard> {
  // The website's card keeps the next days folded away behind a summary.
  bool showLater = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = TextStyle(color: colors.onSurfaceVariant);
    final pending = widget.pending;
    return careCard(context,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FutureBuilder<CareWeather>(
              future: pending,
              builder: (context, snap) {
                final w = snap.data;
                final place = w == null || w.locationName.isEmpty
                    ? ''
                    : ' in ${w.locationName}';
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.wb_sunny_outlined,
                            size: 18, color: colors.onSurface),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text('Weather today$place',
                                style: Theme.of(context).textTheme.titleMedium))
                      ]),
                      // Date, when BMKG was last read, and the attribution
                      // BMKG asks for, the one line the website carries here.
                      if (w != null && w.available)
                        Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(weatherMeta(w.fetchedAt),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant)))
                    ]);
              }),
          const SizedBox(height: 10),
          FutureBuilder<CareWeather>(
              future: pending,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(
                      height: 90,
                      child: Center(child: CircularProgressIndicator()));
                }
                // A 401 or 403 is already spelled out above the task list.
                if (snap.hasError) {
                  return Text('Weather is unavailable right now.',
                      style: muted);
                }
                final w = snap.requireData;
                if (!w.available || w.today.isEmpty) {
                  return Text(
                      w.error.isEmpty ? 'No forecast for today yet.' : w.error,
                      style: muted);
                }
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: [
                            for (final slot in w.today)
                              Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _Slot(slot))
                          ])),
                      if (w.summary.isNotEmpty || w.later.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(children: [
                              Icon(
                                  w.rainToday
                                      ? Icons.water_drop_outlined
                                      : Icons.wb_sunny_outlined,
                                  size: 16,
                                  color: colors.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(child: Text(w.summary, style: muted)),
                              if (w.later.isNotEmpty)
                                TextButton(
                                    onPressed: () =>
                                        setState(() => showLater = !showLater),
                                    child: Text(nextDaysLabel(w.later)))
                            ])),
                      if (showLater)
                        for (final day in byDay(w.later))
                          Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(dayHeading(day.first.time),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge),
                                    const SizedBox(height: 6),
                                    SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(children: [
                                          for (final slot in day)
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 8),
                                                child: _Slot(slot))
                                        ]))
                                  ]))
                    ]);
              })
        ]));
  }
}

class _Slot extends StatelessWidget {
  const _Slot(this.slot);
  final CareSlot slot;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // good means the slot stays inside all three limits: the green hour of
    // the website.
    return Container(
        width: 104,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
            color: slot.good
                ? colors.secondaryContainer
                : colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: slot.good ? colors.primary : colors.outlineVariant)),
        child: Column(children: [
          Text(slotTime(slot.time),
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Icon(weatherIcon(slot.kind), size: 20, color: colors.onSurface),
          const SizedBox(height: 4),
          Text('${slot.temp.round()}°', style: const TextStyle(fontSize: 12)),
          Text(slot.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant)),
          // Rain and wind, the two readings the website lists under the hour
          Text(
              '${slot.rainMm.toStringAsFixed(1)} mm · '
              '${slot.windKmh.round()} km/h',
              style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant)),
          if (slot.good)
            Icon(Icons.check,
                size: 14,
                color: colors.primary,
                semanticLabel: 'Meets your limits')
        ]));
  }
}

/// The saved limits in one line, with the way into the sheet that edits them.
/// Nothing shows while they load, or when care is out of reach.
class _LimitsRow extends StatelessWidget {
  const _LimitsRow({required this.pending, required this.onEdit});
  final Future<CareLimits> pending;
  final ValueChanged<CareLimits> onEdit;

  @override
  Widget build(BuildContext context) => FutureBuilder<CareLimits>(
      future: pending,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final l = snap.requireData;
        return careCard(context,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [
              Expanded(
                  child: Text(
                      'Green hours: rain up to ${shortNumber(l.maxRainMm)} mm, '
                      'up to ${shortNumber(l.maxTempC)} °C, '
                      'wind up to ${shortNumber(l.maxWindKmh)} km/h.',
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant))),
              const SizedBox(width: 8),
              TextButton(
                  onPressed: () => onEdit(l), child: const Text('Change'))
            ]));
      });
}

/// One task: title, planting, completion target, and the menu with the status
/// changes and Delete. A tap on the card opens the form.
class _TaskCard extends StatelessWidget {
  const _TaskCard(this.task,
      {required this.onEdit, required this.onMark, required this.onDelete});
  final CareTask task;
  final VoidCallback onEdit, onDelete;
  final ValueChanged<String> onMark;

  @override
  Widget build(BuildContext context) {
    final t = task;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return careCard(context,
        margin: const EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.zero,
        child: InkWell(
            onTap: onEdit,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: AppColors.care,
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(activityIcon(t.activity),
                          size: 20, color: colors.onSurface)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('${t.activityLabel} · ${t.statusLabel}',
                            style: text.labelSmall),
                        Text(t.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium),
                        if (t.notes.isNotEmpty)
                          Row(children: [
                            Icon(Icons.lock_outline,
                                size: 13,
                                color: colors.onSurfaceVariant,
                                semanticLabel: 'Private note'),
                            const SizedBox(width: 4),
                            Expanded(
                                child: Text(t.notes,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant)))
                          ]),
                        Text(t.plantingLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.onSurfaceVariant)),
                        Text(targetLine(t),
                            style: const TextStyle(fontWeight: FontWeight.w600))
                      ])),
                  PopupMenuButton<String>(
                      tooltip: 'Task actions',
                      onSelected: (v) {
                        if (v == 'edit') {
                          onEdit();
                        } else if (v == 'delete') {
                          onDelete();
                        } else {
                          onMark(v);
                        }
                      },
                      itemBuilder: (_) => [
                            const PopupMenuItem(
                                value: 'edit', child: Text('Edit')),
                            for (final s in careStatuses.entries)
                              if (s.key != t.status)
                                PopupMenuItem(
                                    value: s.key,
                                    child:
                                        Text('Mark ${s.value.toLowerCase()}')),
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                                value: 'delete', child: Text('Delete'))
                          ])
                ]))));
  }
}

/// The three weather limits, in a sheet instead of a page of its own.
class _LimitsSheet extends StatefulWidget {
  const _LimitsSheet(this.api, this.limits);
  final CareApi api;
  final CareLimits limits;
  @override
  State<_LimitsSheet> createState() => _LimitsSheetState();
}

class _LimitsSheetState extends State<_LimitsSheet> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields = {
    'max_rain_mm':
        TextEditingController(text: shortNumber(widget.limits.maxRainMm)),
    'max_temp_c':
        TextEditingController(text: shortNumber(widget.limits.maxTempC)),
    'max_wind_kmh':
        TextEditingController(text: shortNumber(widget.limits.maxWindKmh))
  };
  bool busy = false;
  String error = '';

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  // Fills the fields again, nothing is saved until Save limits.
  void reset() {
    final back = widget.limits.defaults;
    for (final f in fields.entries) {
      final value = back[f.key];
      if (value != null) f.value.text = shortNumber(value);
    }
    form.currentState?.validate();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      // The server keeps the bounds (rain 100, temp 50, wind 150) and says so
      // in a 400.
      await widget.api.saveLimits({
        for (final f in fields.entries) f.key: num.parse(f.value.text.trim())
      });
      if (mounted) Navigator.pop(context, true);
    } on CareFailure catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = careMessage(e);
        });
      }
    }
  }

  Widget limit(String key, String label, String unit) => TextFormField(
      controller: fields[key],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: unit),
      validator: (v) {
        final value = num.tryParse((v ?? '').trim());
        return value == null || value < 0 ? 'Enter 0 or more.' : null;
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
          key: form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Preferred weather threshold',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Hours under all three limits are the green ones.',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 14),
            limit('max_rain_mm', 'Max rain', 'mm'),
            const SizedBox(height: 10),
            limit('max_temp_c', 'Max temperature', '°C'),
            const SizedBox(height: 10),
            limit('max_wind_kmh', 'Max wind', 'km/h'),
            if (error.isNotEmpty) CareProblem(error),
            const SizedBox(height: 14),
            Row(children: [
              TextButton(
                  onPressed: busy ? null : reset,
                  child: const Text('Reset to defaults')),
              const Spacer(),
              FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Saving…' : 'Save limits'))
            ])
          ])));
}

/// The app's card look (AppCardStyle in theme.dart). The style is there in
/// the app's theme; a theme without it keeps Flutter's default card.
Widget careCard(BuildContext context,
    {required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
    EdgeInsets margin = EdgeInsets.zero}) {
  final style = Theme.of(context).extension<AppCardStyle>();
  return Card(
      color: style?.color,
      elevation: style == null ? null : 0,
      surfaceTintColor: style == null ? null : Colors.transparent,
      shape: style?.shape,
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: padding == EdgeInsets.zero
          ? child
          : Padding(padding: padding, child: child));
}

/// A failed care request, in the colour of the theme's error.
class CareProblem extends StatelessWidget {
  const CareProblem(this.error, {super.key});
  final Object error;

  @override
  Widget build(BuildContext context) {
    // A 403 already carries the website's wording about growers.
    final message = careMessage(error);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Semantics(
            liveRegion: true,
            child: Text(message,
                style: TextStyle(color: Theme.of(context).colorScheme.error))));
  }
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

/// "Tue, 9 Dec · 07:00", the completion target as the website's table shows
/// it. Both fields stay the strings the API sent.
String targetLine(CareTask task) {
  final day = DateTime.tryParse(task.targetDate);
  final time = task.targetTime == null ? '' : ' · ${task.targetTime}';
  if (day == null) return '${task.targetDate}$time'; // unexpected shape: as is
  return '${_weekdays[day.weekday - 1]}, ${day.day} '
      '${_months[day.month - 1]}$time';
}

const _weekdaysLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];
const _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December'
];

/// "Friday, 30 October. Updated 10:53. Source: BMKG", the line the website's
/// weather card carries under its heading. BMKG asks for the attribution
/// wherever its data is shown, so it stays even without a timestamp.
String weatherMeta(String fetchedAt) {
  // Read off the string, never parsed into local time: the server already
  // sends Jakarta time, the same reason slotTime takes a substring.
  if (fetchedAt.length < 16) return 'Source: BMKG';
  final day = DateTime.tryParse(fetchedAt.substring(0, 10));
  if (day == null) return 'Source: BMKG';
  return '${_weekdaysLong[day.weekday - 1]}, ${day.day} '
      '${_monthsLong[day.month - 1]}. '
      'Updated ${fetchedAt.substring(11, 16)}. Source: BMKG';
}

/// The later slots in one list per day, in the order they arrived.
List<List<CareSlot>> byDay(List<CareSlot> slots) {
  final days = <String, List<CareSlot>>{};
  for (final slot in slots) {
    days.putIfAbsent(slot.time.split('T').first, () => []).add(slot);
  }
  return days.values.toList();
}

/// "Next 2 days", the website's wording on the fold-out.
String nextDaysLabel(List<CareSlot> later) {
  final n = byDay(later).length;
  return 'Next $n day${n == 1 ? '' : 's'}';
}

/// "Wednesday, 10 Dec", the heading over one day of the fold-out.
String dayHeading(String time) {
  final day = DateTime.tryParse(time.split('T').first);
  if (day == null) return time;
  return '${_weekdaysLong[day.weekday - 1]}, ${day.day} '
      '${_months[day.month - 1]}';
}

/// "due today" or "due Tue, 9 Dec", the way the website's delete dialog
/// names the task it is about to remove.
String dueLine(CareTask task, {DateTime? today}) {
  final day = DateTime.tryParse(task.targetDate);
  if (day == null) return 'due ${task.targetDate}'; // unexpected shape: as is
  final now = today ?? DateTime.now();
  if (day.year == now.year && day.month == now.month && day.day == now.day) {
    return 'due today';
  }
  return 'due ${_weekdays[day.weekday - 1]}, ${day.day} '
      '${_months[day.month - 1]}';
}

/// "07:00" out of the slot's ISO time with the Jakarta offset.
String slotTime(String time) =>
    time.length >= 16 ? time.substring(11, 16) : time;

/// 2 instead of 2.0, the way the website prints the limits.
String shortNumber(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

IconData weatherIcon(String kind) => switch (kind) {
      'rain' => Icons.water_drop_outlined,
      'cloud' => Icons.cloud_outlined,
      'moon' => Icons.nightlight_outlined,
      _ => Icons.wb_sunny_outlined
    };

IconData activityIcon(String activity) => switch (activity) {
      'water' => Icons.water_drop_outlined,
      'fertilize' => Icons.eco_outlined,
      'prune' => Icons.content_cut,
      'check_ph' => Icons.science_outlined,
      'harvest' => Icons.shopping_basket_outlined,
      _ => Icons.spa_outlined
    };
