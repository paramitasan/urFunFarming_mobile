import 'dart:math' as math;

// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart' show pickerDate;
import 'package:urfunfarming_mobile/journal/widgets/dropdown_menu.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'market_api.dart';

class SignInPage extends StatefulWidget {
  const SignInPage(this.api, {super.key});
  final MarketApi api;
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  String user = '', pass = '', error = '';
  bool busy = false;
  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.api.login(user, pass);
      if (mounted) Navigator.pop(context, true);
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ListView(padding: const EdgeInsets.all(24), children: [
                    Text('Welcome back',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                            'Use your urFunFarming account to contact a grower or manage your harvests.')),
                    TextField(
                        autofillHints: const [AutofillHints.username],
                        decoration:
                            const InputDecoration(labelText: 'Username'),
                        onChanged: (v) => user = v),
                    const SizedBox(height: 12),
                    TextField(
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        decoration:
                            const InputDecoration(labelText: 'Password'),
                        onChanged: (v) => pass = v,
                        onSubmitted: (_) => submit()),
                    if (error.isNotEmpty) ErrorText(error),
                    const SizedBox(height: 18),
                    FilledButton(
                        onPressed: busy ? null : submit,
                        child: Text(busy ? 'Signing in…' : 'Sign in')),
                  ])))));
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Semantics(
          liveRegion: true,
          child: Text(message,
              style: TextStyle(color: Theme.of(context).colorScheme.error))));
}

class Choice extends StatelessWidget {
  const Choice(this.label, this.value, this.options, this.changed, {super.key});
  final String label, value;
  final Map<String, String> options;
  final ValueChanged<String> changed;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
      // `value` is deprecated on newer Flutter in favour of `initialValue`,
      // but `initialValue` does not exist on Flutter 3.24.5. Both pass the
      // value to FormField.initialValue, so the behaviour is the same.
      // ignore: deprecated_member_use
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options.entries
          .map((v) => DropdownMenuItem(value: v.key, child: Text(v.value)))
          .toList(),
      onChanged: (v) {
        if (v != null) changed(v);
      });
}

String titleCase(String v) =>
    v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);
Map<String, String> choices(List<String> v) =>
    {for (final x in v) x: titleCase(x)};
Widget gap() => const SizedBox(height: 12);

/// Back link, big title and a short line under it, on top of both forms.
List<Widget> _formTop(BuildContext context, String title, String subtitle) => [
      Align(
          alignment: Alignment.centerLeft,
          child: BackLink(onTap: () => Navigator.of(context).maybePop())),
      const SizedBox(height: 14),
      Semantics(
          header: true,
          child:
              Text(title, style: AppText.h1.copyWith(color: AppColors.forest))),
      const SizedBox(height: 4),
      Text(subtitle, style: AppText.small.copyWith(color: AppColors.muted)),
      const SizedBox(height: 14),
    ];

/// The buttons at the bottom right. They stack when they don't fit.
Widget _formButtons(List<Widget> buttons) => OverflowBar(
    alignment: MainAxisAlignment.end,
    overflowAlignment: OverflowBarAlignment.end,
    spacing: 8,
    overflowSpacing: 8,
    children: buttons);

// Closes the keyboard, so it doesn't come back after a menu or date picker.
void _closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

/// Scrolls up to the error banner.
void _toTop(ScrollController scroll) => scroll.animateTo(0,
    duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

/// A dropdown with its label, using the journal's menu.
class _MenuField extends StatelessWidget {
  const _MenuField(this.label, this.value, this.options, this.changed,
      {this.required = false});
  final String label, value;
  final Map<String, String> options;
  final ValueChanged<String> changed;
  final bool required;

  Future<void> open(BuildContext box) async {
    _closeKeyboard();
    final field = box.findRenderObject()! as RenderBox;
    final top = field.localToGlobal(Offset.zero).dy;
    final view = View.of(box);
    final above = top - 6 - view.padding.top / view.devicePixelRatio;
    final below = MediaQuery.sizeOf(box).height - (top + field.size.height) - 6;
    final picked = await showDropdownMenu<String>(
        anchor: box,
        selected: value,
        // On a short phone the menu gets the free space and scrolls.
        maxHeight: math.min(279, math.max(above, below)),
        choices: [for (final o in options.entries) MenuChoice(o.key, o.value)]);
    if (picked != null && box.mounted) changed(picked);
  }

  @override
  Widget build(BuildContext context) => FieldBox(
      label: label,
      required: required,
      child: FormDropdown(
          value: options[value] ?? value, semanticLabel: label, onTap: open));
}

class EditHarvest extends StatefulWidget {
  const EditHarvest(this.api, {this.listing, super.key});
  final MarketApi api;
  final Harvest? listing;
  @override
  State<EditHarvest> createState() => _EditHarvestState();
}

class _EditHarvestState extends State<EditHarvest> {
  // The fields you type in, with the names used in the error messages.
  static const labels = {
    'title': 'Title',
    'description': 'Description',
    'quantity': 'Available quantity',
    'price': 'Price in rupiah',
    'price_quantity': 'Quantity per price',
    'area': 'Collection area',
    'image_url': 'Photo URL',
  };
  static const decimals = {'quantity', 'price', 'price_quantity'};

  final scroll = ScrollController();
  late Json fields;
  late final Map<String, TextEditingController> text;
  Map<String, String> errors = {};
  bool busy = false;
  String banner = '';
  @override
  void initState() {
    super.initState();
    final existing = widget.listing?.fields ?? {};
    fields = {
      for (final k in [
        'title',
        'description',
        'area',
        'image_url',
        'available_until'
      ])
        k: existing[k] ?? '',
      for (final e in {
        'category': 'vegetables',
        'city': 'Depok',
        'unit': 'kg',
        'quantity': '1',
        'price': '0',
        'price_quantity': '1',
        'available_from': dateText(jakartaDate()),
        'is_available': true
      }.entries)
        e.key: existing[e.key] ?? e.value
    };
    text = {
      for (final k in labels.keys)
        k: TextEditingController(text: fields[k].toString())
    };
  }

  @override
  void dispose() {
    for (final c in text.values) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  Widget field(String key,
          {bool optional = false, bool multiline = false, String? hint}) =>
      FieldBox(
          label: labels[key]!,
          required: !optional,
          error: errors[key],
          helper: hint,
          child: Semantics(
              label: labels[key],
              child: JournalTextField(
                  controller: text[key]!,
                  multiline: multiline,
                  hasError: errors.containsKey(key),
                  keyboardType: decimals.contains(key)
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : null)));

  Widget pick(String key, String label, List<String> options) => _MenuField(
      label,
      fields[key],
      choices(options),
      (v) => setState(() => fields[key] = v),
      required: true);

  DateTime get from => DateTime.parse(fields['available_from']);
  DateTime? get until => DateTime.tryParse(fields['available_until']);

  /// Opens the date picker on [start]. The range always includes [start],
  /// so an old date from a saved listing opens too.
  Future<void> pickDate(String key, DateTime start, DateTime first) async {
    _closeKeyboard();
    final last = DateTime(2100);
    final picked = await showDatePicker(
        context: context,
        initialDate: start,
        firstDate: start.isBefore(first) ? start : first,
        lastDate: start.isAfter(last) ? start : last);
    if (picked != null && mounted) {
      setState(() => fields[key] = dateText(picked));
    }
  }

  void pickFrom() => pickDate('available_from', from, DateTime(2000));

  // Opens on the start date when there is no end date, or an earlier one.
  void pickUntil() {
    final end = until;
    pickDate('available_until', end == null || end.isBefore(from) ? from : end,
        from);
  }

  // What is wrong with one typed field, or null.
  String? problem(String key) {
    final value = fields[key].toString().trim();
    if (value.isEmpty) {
      return key == 'image_url' ? null : 'Please enter ${labels[key]}.';
    }
    if (!decimals.contains(key)) return null;
    final number = num.tryParse(value);
    if (number == null || number < 0) {
      return 'Enter a positive number or zero.';
    }
    if (key == 'price_quantity' && number == 0) return 'Enter more than zero.';
    if (key == 'quantity' && fields['is_available'] == true && number == 0) {
      return 'Pause a listing with no stock.';
    }
    return null;
  }

  Map<String, String> check() {
    final end = until;
    return {
      for (final key in labels.keys)
        if (problem(key) case final message?) key: message,
      if (end != null && end.isBefore(from))
        'available_until': 'End date must follow the start date.',
    };
  }

  Future<void> save() async {
    if (busy) return;
    _closeKeyboard();
    // Only typed changes are copied, the rest is sent as it came.
    for (final e in text.entries) {
      if (e.value.text != fields[e.key].toString()) {
        fields[e.key] = e.value.text.trim();
      }
    }
    final found = check();
    if (found.isNotEmpty) {
      final empty = found.values.any((m) => m.startsWith('Please enter'));
      setState(() {
        errors = found;
        banner = empty
            ? 'Some required fields are empty. Fill them in to save this '
                'listing.'
            : 'Some fields need a fix. Check the ones in red.';
      });
      _toTop(scroll);
      return;
    }
    setState(() {
      busy = true;
      errors = {};
      banner = '';
    });
    final body = {
      ...fields,
      'available_until':
          fields['available_until'] == '' ? null : fields['available_until']
    };
    try {
      await widget.api.save(body, id: widget.listing?.id);
      if (mounted) Navigator.pop(context, true);
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          banner = e.message;
        });
        _toTop(scroll);
      }
    }
  }

  Widget dates() {
    final end = until;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldBox(
          label: 'Available from',
          required: true,
          helper: 'Jakarta time',
          child: PickerField(
              icon: 'assets/icons/journal_calendar.svg',
              value: pickerDate(from),
              semanticLabel: 'Available from',
              onTap: pickFrom)),
      const SizedBox(height: 20),
      FieldBox(
          label: 'Available until',
          error: errors['available_until'],
          helper: 'Optional',
          child: Row(children: [
            Expanded(
                child: PickerField(
                    icon: 'assets/icons/journal_calendar.svg',
                    value: end == null ? 'No end date' : pickerDate(end),
                    semanticLabel: 'Available until',
                    hasError: errors.containsKey('available_until'),
                    onTap: pickUntil)),
            if (end != null)
              IconButton(
                  tooltip: 'Clear end date',
                  onPressed: () => setState(() {
                        fields['available_until'] = '';
                        errors.remove('available_until');
                      }),
                  icon: const Icon(Icons.close, color: AppColors.forest))
          ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final adding = widget.listing == null;
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: ListView(
                        controller: scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                        children: [
                          ..._formTop(
                              context,
                              adding ? 'Post a harvest' : 'Edit harvest',
                              adding
                                  ? 'Share what you grew with people nearby.'
                                  : 'Update the details of your listing.'),
                          FormCard(children: [
                            if (banner.isNotEmpty) FormErrorBanner(banner),
                            const RequiredNote(),
                            field('title'),
                            field('description', multiline: true),
                            pick('category', 'Produce', categories),
                            field('quantity'),
                            pick('unit', 'Unit', units),
                            field('price', hint: 'Enter 0 to share for free.'),
                            field('price_quantity'),
                            field('area',
                                hint:
                                    'A neighbourhood or public meeting place.'),
                            pick('city', 'City', cities),
                            dates(),
                            field('image_url', optional: true),
                            Material(
                                type: MaterialType.transparency,
                                child: SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    value: fields['is_available'],
                                    title: Text('Available to collect',
                                        style: AppText.label
                                            .copyWith(color: AppColors.forest)),
                                    onChanged: (v) => setState(
                                        () => fields['is_available'] = v))),
                            const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.border),
                            _formButtons([
                              JournalButton(
                                  label: 'Cancel',
                                  style: JournalButtonStyle.ghost,
                                  onPressed: busy
                                      ? null
                                      : () => Navigator.of(context).maybePop()),
                              JournalButton(
                                  label: busy ? 'Saving…' : 'Save listing',
                                  onPressed: busy ? null : save),
                            ]),
                          ]),
                        ])))));
  }
}

class FilterPage extends StatefulWidget {
  const FilterPage(this.initial, {super.key, required this.mine});
  final Map<String, String> initial;
  final bool mine;
  @override
  State<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends State<FilterPage> {
  late Map<String, String> f;
  final scroll = ScrollController();
  late final maxPrice =
      TextEditingController(text: widget.initial['max_price']);
  String? priceError;
  @override
  void initState() {
    super.initState();
    f = {...widget.initial};
  }

  @override
  void dispose() {
    maxPrice.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget pick(String k, String label, Map<String, String> options,
          {String defaultValue = ''}) =>
      _MenuField(label, f[k] ?? defaultValue, options,
          (v) => setState(() => f[k] = v));

  void apply() {
    final v = maxPrice.text;
    if (v.isNotEmpty && (num.tryParse(v) == null || num.parse(v) < 0)) {
      _closeKeyboard();
      setState(() => priceError = 'Enter a non-negative price.');
      _toTop(scroll);
      return;
    }
    f['max_price'] = v.trim();
    f.removeWhere((k, v) => v.isEmpty);
    Navigator.pop(context, f);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 550),
                  child: ListView(
                      controller: scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      children: [
                        ..._formTop(context, 'Filter harvests',
                            'Narrow down the list of harvests.'),
                        FormCard(children: [
                          if (priceError != null)
                            const FormErrorBanner(
                                'Some fields need a fix. Check the ones in red.'),
                          pick('category', 'Produce',
                              {'': 'All produce', ...choices(categories)}),
                          pick('city', 'City',
                              {'': 'All cities', ...choices(cities)}),
                          pick('price_type', 'Offer', {
                            '': 'Any price',
                            'free': 'Free',
                            'paid': 'Paid'
                          }),
                          FieldBox(
                              label: 'Maximum price (Rp)',
                              error: priceError,
                              child: Semantics(
                                  label: 'Maximum price (Rp)',
                                  child: JournalTextField(
                                      controller: maxPrice,
                                      hasError: priceError != null,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true)))),
                          pick('availability', 'Availability',
                              {'now': 'Available now', 'any': 'Any time'},
                              defaultValue: widget.mine ? 'any' : 'now'),
                          pick(
                              'sort',
                              'Sort',
                              {
                                'newest': 'Newest first',
                                'price_asc': 'Price: low to high',
                                'price_desc': 'Price: high to low',
                                'title': 'Title: A to Z'
                              },
                              defaultValue: 'newest'),
                          const Divider(
                              height: 1, thickness: 1, color: AppColors.border),
                          _formButtons([
                            JournalButton(
                                label: 'Reset filters',
                                style: JournalButtonStyle.ghost,
                                onPressed: () =>
                                    Navigator.pop(context, <String, String>{})),
                            JournalButton(
                                label: 'Apply filters', onPressed: apply),
                          ]),
                        ]),
                      ])))));
}
