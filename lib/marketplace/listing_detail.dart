// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart' show pickerDate;
import 'package:urfunfarming_mobile/journal/widgets/delete_sheet.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'forms.dart';
import 'market_api.dart';

/// "Wed, 30 Dec 2026" from the API's "2026-12-30". Anything that isn't a
/// date stays as it is.
String _niceDate(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : pickerDate(date);
}

/// Makes a button a bit smaller when it is too wide for the phone.
Widget _fit(JournalButton button) =>
    FittedBox(fit: BoxFit.scaleDown, child: button);

/// An icon with a title and a smaller line under it, used in the cards.
class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.title, [this.subtitle]);
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 22, color: AppColors.forest),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: AppText.label.copyWith(color: AppColors.forest)),
          if (subtitle != null)
            Text(subtitle!,
                style: AppText.small.copyWith(color: AppColors.muted)),
        ]))
      ]));
}

class ListingDetail extends StatefulWidget {
  const ListingDetail(this.api, this.id, {super.key});
  final MarketApi api;
  final String id;
  @override
  State<ListingDetail> createState() => _ListingDetailState();
}

class _ListingDetailState extends State<ListingDetail> {
  late Future<Harvest> data;
  bool changing = false;
  @override
  void initState() {
    super.initState();
    data = widget.api.detail(widget.id);
  }

  void reload() {
    // Needs the { }, because setState can't be given a Future.
    setState(() {
      data = widget.api.detail(widget.id);
    });
  }

  Future<void> change(Harvest h, String action) async {
    if (changing) return;
    if (action == 'edit') {
      final ok = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
              builder: (_) => EditHarvest(widget.api, listing: h)));
      if (mounted && (ok == true || widget.api.session == null)) reload();
      return;
    }
    setState(() => changing = true);
    try {
      if (action == 'delete') {
        await delete(h);
      } else {
        await widget.api
            .save({'is_available': h.fields['is_available'] != true}, id: h.id);
        if (mounted) reload();
      }
    } on MarketFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
        if (widget.api.session == null) reload();
      }
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  Future<void> delete(Harvest h) async {
    Future<void>? request;
    var deleted = await showDeleteSheet(context,
        title: 'Delete this harvest?',
        message: '“${h.value('title')}” will be permanently removed.',
        buttonLabel: 'Delete',
        onDelete: () => request = widget.api.remove(h.id));
    if (!deleted && request != null) {
      // The sheet can be swiped away while it is still deleting, so wait
      // for the answer. The sheet already showed the error if it failed.
      try {
        await request;
        deleted = true;
      } on MarketFailure {
        deleted = false;
      }
    }
    if (!mounted) return;
    if (deleted) {
      Navigator.pop(context, true);
    } else if (widget.api.session == null) {
      // The login expired.
      reload();
    }
  }

  Future<void> login() async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => SignInPage(widget.api)));
    if (ok == true && mounted) reload();
  }

  /// The back link stays on top while loading and after an error too.
  Widget page(List<Widget> children) =>
      ListView(padding: const EdgeInsets.all(20), children: [
        Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
                message: 'Back',
                excludeFromSemantics: true,
                child:
                    BackLink(onTap: () => Navigator.of(context).maybePop()))),
        const SizedBox(height: 14),
        ...children
      ]);

  Widget details(Harvest h) => FormCard(children: [
        _InfoRow(
            Icons.local_offer_outlined,
            h.value('price_label') == 'Free'
                ? 'Free to collect'
                : "${h.value('price_label')} per ${h.value('price_unit_label')}",
            "${h.value('quantity_label')} available"),
        _InfoRow(Icons.place_outlined, "${h.value('area')}, ${h.value('city')}",
            "From ${_niceDate(h.value('available_from'))}${h.value('available_until').isEmpty ? '' : ' until ${_niceDate(h.value('available_until'))}'}"),
      ]);

  Widget grower(Harvest h) {
    final contact = h.contact;
    final style = AppText.small.copyWith(color: AppColors.muted);
    return FormCard(children: [
      Semantics(
          header: true,
          child: Text('Meet the grower',
              style: AppText.h3.copyWith(color: AppColors.forest))),
      _InfoRow(Icons.person_outline, h.value('grower_name')),
      if (contact == null)
        Align(
            alignment: Alignment.centerLeft,
            child: _fit(JournalButton(
                label: 'Sign in to see contact details',
                style: JournalButtonStyle.ghost,
                onPressed: login)))
      else if (['phone', 'email']
          .every((k) => (contact[k] ?? '').toString().isEmpty))
        Text('No contact details shared yet.', style: style)
      else
        SelectableText(
            [contact['phone'], contact['email']]
                .whereType<String>()
                .where((v) => v.isNotEmpty)
                .join('  ·  '),
            style: style),
    ]);
  }

  List<Widget> manage(Harvest h) => [
        const Divider(height: 40, thickness: 1, color: AppColors.field),
        Semantics(
            header: true,
            child: Text('Manage your listing',
                style: AppText.h3.copyWith(color: AppColors.forest))),
        gap(),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _fit(JournalButton(
              label: 'Edit',
              style: JournalButtonStyle.ghost,
              onPressed: changing ? null : () => change(h, 'edit'))),
          _fit(JournalButton(
              label: h.fields['is_available'] == true ? 'Pause' : 'Resume',
              style: JournalButtonStyle.ghost,
              onPressed: changing ? null : () => change(h, 'pause'))),
          _fit(JournalButton(
              label: 'Delete',
              style: JournalButtonStyle.danger,
              onPressed: changing ? null : () => change(h, 'delete'))),
        ])
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: FutureBuilder<Harvest>(
                      future: data,
                      builder: (ctx, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return page(const [
                            SizedBox(height: 120),
                            Center(child: CircularProgressIndicator())
                          ]);
                        }
                        if (snap.hasError) {
                          return page([
                            ErrorText(snap.error.toString()),
                            Align(
                                alignment: Alignment.centerLeft,
                                child: _fit(JournalButton(
                                    label: 'Retry',
                                    style: JournalButtonStyle.ghost,
                                    onPressed: reload)))
                          ]);
                        }
                        final h = snap.requireData;
                        return page([
                          if (h.value('image_url').isNotEmpty) ...[
                            ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.lg),
                                child: Image.network(h.value('image_url'),
                                    height: 160,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink())),
                            const SizedBox(height: 14),
                          ],
                          Text(
                              '${titleCase(h.value('category'))} · ${h.value('status_label')}',
                              style: AppText.labelSmall
                                  .copyWith(color: AppColors.muted)),
                          const SizedBox(height: 4),
                          Semantics(
                              header: true,
                              child: Text(h.value('title'),
                                  style: AppText.h1
                                      .copyWith(color: AppColors.forest))),
                          gap(),
                          Text(h.value('description'),
                              style: AppText.body
                                  .copyWith(color: AppColors.forest)),
                          const SizedBox(height: 20),
                          details(h),
                          const SizedBox(height: 14),
                          grower(h),
                          const SizedBox(height: 20),
                          Align(
                              alignment: Alignment.centerLeft,
                              child: _fit(JournalButton(
                                  label: 'Plan a pickup with BMKG',
                                  style: JournalButtonStyle.ghost,
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              PickupPage(widget.api, h)))))),
                          if (h.managed && widget.api.session != null)
                            ...manage(h),
                        ]);
                      })))));
}

class PickupPage extends StatefulWidget {
  const PickupPage(this.api, this.h, {super.key});
  final MarketApi api;
  final Harvest h;
  @override
  State<PickupPage> createState() => _PickupPageState();
}

class _PickupPageState extends State<PickupPage> {
  late final List<String> dates;
  late String day;
  bool dry = true, cool = false, loading = false;
  String error = '';
  List? slots;
  @override
  void initState() {
    super.initState();
    final now = jakartaDate();
    dates = [for (var i = 0; i < 3; i++) dateText(now.add(Duration(days: i)))];
    day = dates.first;
  }

  void reset(VoidCallback c) => setState(() {
        c();
        slots = null;
        error = '';
      });
  Future<void> check() async {
    setState(() {
      loading = true;
      error = '';
      slots = null;
    });
    try {
      final result = await widget.api.weather(widget.h.id, {
        'date': day,
        'start_time': '08:00',
        'end_time': '18:00',
        'max_rain': dry ? '1' : '100',
        'max_temperature': cool ? '30' : '35'
      });
      if (mounted) setState(() => slots = result['results'] as List);
    } on MarketFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget preference(String title, String subtitle, bool value,
          ValueChanged<bool> changed) =>
      Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: value,
              title: Text(title,
                  style: AppText.label.copyWith(color: AppColors.forest)),
              subtitle: Text(subtitle,
                  style: AppText.small.copyWith(color: AppColors.muted)),
              onChanged: changed));

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: ListView(padding: const EdgeInsets.all(20), children: [
                    ...formTop(context, 'Find a pickup window',
                        "BMKG forecast near ${widget.h.value('city')}. Times are 08:00–18:00 WIB (Jakarta). Availability is checked against the listing."),
                    FormCard(children: [
                      AbsorbPointer(
                          absorbing: loading,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Shows a nice date, but keeps the API's date.
                                MenuField(
                                    'Pickup date',
                                    day,
                                    {for (final d in dates) d: _niceDate(d)},
                                    (v) => reset(() => day = v)),
                                gap(),
                                preference(
                                    'Prefer dry weather',
                                    'At most 1 mm rain',
                                    dry,
                                    (v) => reset(() => dry = v)),
                                preference(
                                    'Prefer cooler hours',
                                    'At most 30 °C instead of 35 °C',
                                    cool,
                                    (v) => reset(() => cool = v)),
                              ])),
                      Align(
                          alignment: Alignment.centerRight,
                          child: _fit(JournalButton(
                              label:
                                  loading ? 'Checking…' : 'Find pickup times',
                              onPressed: loading ? null : check))),
                    ]),
                    if (error.isNotEmpty) ErrorText(error),
                    const SizedBox(height: 14),
                    if (slots?.isEmpty == true)
                      Text(
                          'No forecast slots match this listing and your preferences.',
                          style:
                              AppText.small.copyWith(color: AppColors.muted)),
                    for (final s in slots ?? [])
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: FormCard(children: [
                            _InfoRow(
                                Icons.wb_cloudy_outlined,
                                "${s['time'].toString().substring(11, 16)} WIB  ·  ${s['temp']} °C",
                                // No amount from BMKG: only the description.
                                s['rain_mm'] == null
                                    ? '${s['description']}'
                                    : "${s['description']} · ${s['rain_mm']} mm")
                          ])),
                  ])))));
}
