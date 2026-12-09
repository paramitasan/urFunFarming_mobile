import 'dart:convert';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/care/care_api.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/care/screens/task_form.dart';
import 'package:urfunfarming_mobile/theme.dart';

const root = 'https://care.example';

// The charset keeps the '·' of a planting label in UTF-8, the way Django
// sends it; http decodes a reply body as latin-1 without one.
http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json; charset=utf-8'});

const sampleTask = {
  'id': 1,
  'planting': 3,
  'planting_label': 'Cherry tomato · Balcony rack, Tebet',
  'activity': 'water',
  'activity_label': 'Water',
  'title': 'Water the mint',
  'target_date': '2026-12-09',
  'target_time': '07:00',
  'notes': 'Soak until it drains from the bottom.',
  'status': 'todo',
  'status_label': 'To do',
  'created_at': '2026-12-07T10:00:00+07:00',
  'updated_at': '2026-12-07T10:00:00+07:00'
};
const sampleTaskPage = {
  'count': 1,
  'page': 1,
  'num_pages': 1,
  'totals': {'all': 2, 'todo': 1, 'in_progress': 0, 'completed': 1},
  'results': [sampleTask]
};
const sampleSlot = {
  'time': '2026-12-09T07:00:00+07:00',
  'temp': 30,
  'rain_mm': 0,
  'wind_kmh': 5,
  'kind': 'sun',
  'description': 'Sunny',
  'good': true
};
const laterSlot = {
  'time': '2026-12-10T06:00:00+07:00',
  'temp': 25,
  'rain_mm': 0,
  'wind_kmh': 4,
  'kind': 'cloud',
  'description': 'Cloudy',
  'good': true
};
const sampleWeather = {
  'available': true,
  'error': '',
  'location_name': 'Tebet',
  'fetched_at': '2026-12-09T10:53:00+07:00',
  'today': {
    'summary': 'No rain expected today.',
    'rain': false,
    'slots': [sampleSlot]
  },
  'later': [laterSlot],
  'best_times': []
};
const sampleSettings = {
  'max_rain_mm': 2,
  'max_temp_c': 32,
  'max_wind_kmh': 15,
  'defaults': {'max_rain_mm': 2, 'max_temp_c': 32, 'max_wind_kmh': 15},
  'updated_at': '2026-12-07T10:00:00+07:00'
};
const samplePlantings = {
  'count': 1,
  'page': 1,
  'num_pages': 1,
  'results': [
    {
      'id': 3,
      'label': 'Cherry tomato · Balcony rack, Tebet',
      'display_name': 'Cherry tomato',
      'garden_name': 'Balcony rack'
    }
  ]
};

/// A care API that answers every endpoint of the page and keeps what it was
/// asked, so a test can check the query of a filter.
CareApi careApi(List<http.Request> asked) =>
    CareApi(Uri.parse(root), MockClient((r) async {
      asked.add(r);
      if (r.method == 'DELETE') return http.Response('', 204);
      return switch (r.url.path) {
        '/api/care/weather/' => reply(sampleWeather),
        '/api/care/settings/' => reply(sampleSettings),
        '/api/care/my-plantings/' => reply(samplePlantings),
        '/api/care/tasks/' => reply(sampleTaskPage),
        _ => reply({'detail': 'Unexpected ${r.method} ${r.url.path}'}, 500)
      };
    }));

Widget carePage(CareApi api) =>
    MaterialApp(theme: appTheme(), home: Scaffold(body: CarePage(api: api)));

void main() {
  testWidgets('the forecast, the counters and the tasks are on the page',
      (tester) async {
    await tester.pumpWidget(carePage(careApi([])));
    await tester.pumpAndSettle();

    // The weather card: the slot of today, the summary under it, then the
    // source line BMKG asks for.
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('30°'), findsOneWidget);
    expect(find.text('No rain expected today.'), findsOneWidget);
    // The card names the village, when BMKG was read, and BMKG itself
    expect(find.text('Weather today in Tebet'), findsOneWidget);
    expect(find.text('Wednesday, 9 December. Updated 10:53. Source: BMKG'),
        findsOneWidget);
    // Each hour carries its description and the two readings, as on the website
    expect(find.text('Sunny'), findsOneWidget);
    expect(find.text('0.0 mm · 5 km/h'), findsOneWidget);
    expect(find.textContaining('rain up to 2 mm'), findsOneWidget);
    // Counters out of totals, in the website's order, To do first.
    expect(find.text('To do (1)'), findsOneWidget);
    expect(find.text('In progress (0)'), findsOneWidget);
    expect(find.text('Completed (1)'), findsOneWidget);
    expect(find.text('All (2)'), findsOneWidget);
    expect(find.text('Soonest first'), findsOneWidget);

    // The tasks sit below the fold in the 800x600 test window.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(find.text('Water the mint'), findsOneWidget);
    expect(find.text('Cherry tomato · Balcony rack, Tebet'), findsOneWidget);
    expect(find.textContaining('9 Dec · 07:00'), findsOneWidget);
    // The private note sits under the title, shortened, behind a lock
    expect(find.textContaining('Soak until it drains'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('the next days stay folded away until asked for', (tester) async {
    await tester.pumpWidget(carePage(careApi([])));
    await tester.pumpAndSettle();

    expect(find.text('Next 1 day'), findsOneWidget);
    expect(find.text('Thursday, 10 Dec'), findsNothing);

    await tester.tap(find.text('Next 1 day'));
    await tester.pumpAndSettle();
    expect(find.text('Thursday, 10 Dec'), findsOneWidget);
    expect(find.text('Cloudy'), findsOneWidget);
  });

  test('a completion target reads as the website names it', () {
    final task = CareTask.fromJson(
        jsonDecode(jsonEncode(sampleTask)) as Json); // 9 December
    expect(dueLine(task, today: DateTime(2026, 12, 9)), 'due today');
    expect(dueLine(task, today: DateTime(2026, 12, 8)), 'due Wed, 9 Dec');
  });

  testWidgets('page and form lay out on a phone screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(carePage(careApi([])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('Add a care task'), findsOneWidget);

    // .last: the page below the form keeps its own list.
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a status filter reloads the list with its status',
      (tester) async {
    final asked = <http.Request>[];
    await tester.pumpWidget(carePage(careApi(asked)));
    await tester.pumpAndSettle();

    // The weather card pushes the chips below the fold in the test window.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();

    final tasks = asked.where((r) => r.url.path == '/api/care/tasks/');
    expect(tasks.first.url.queryParameters['status'], 'todo');
    expect(tasks.last.url.queryParameters,
        {'status': 'completed', 'sort': 'soonest', 'page': '1'});
  });

  testWidgets('a 401 asks the grower to sign in and the page still works',
      (tester) async {
    final api = CareApi(Uri.parse(root),
        MockClient((_) async => reply({'detail': 'Invalid token.'}, 401)));
    await tester.pumpWidget(carePage(api));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sign in'), findsOneWidget);
    expect(find.text('Weather is unavailable right now.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('deleting a task asks first', (tester) async {
    final asked = <http.Request>[];
    await tester.pumpWidget(carePage(careApi(asked)));
    await tester.pumpAndSettle();

    // The menu sits below the fold in the 800x600 test window, and a row
    // that far down is not built yet, so scroll before reaching for it.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Task actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Task actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this task?'), findsOneWidget);
    // The dialog names the task and when it was due, as the website's does
    expect(find.textContaining('“Water the mint”, due '), findsOneWidget);

    await tester.tap(find.text('Delete task'));
    await tester.pumpAndSettle();
    expect(
        asked.any(
            (r) => r.method == 'DELETE' && r.url.path == '/api/care/tasks/1/'),
        isTrue);
  });

  testWidgets('reset puts the server\'s defaults back into the fields',
      (tester) async {
    await tester.pumpWidget(carePage(careApi([])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();

    final rain = find.widgetWithText(TextFormField, '2');
    await tester.enterText(rain, '9');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '9'), findsOneWidget);

    await tester.tap(find.text('Reset to defaults'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '9'), findsNothing);
    expect(find.widgetWithText(TextFormField, '2'), findsOneWidget);
  });

  testWidgets('the form does not save without a completion target',
      (tester) async {
    final asked = <http.Request>[];
    await tester.pumpWidget(
        MaterialApp(theme: appTheme(), home: TaskForm(careApi(asked))));
    await tester.pumpAndSettle();

    // The button is past the end of the test window: the drag builds it, the
    // ensureVisible brings it inside the viewport.
    await tester.dragUntilVisible(
        find.text('Save task'), find.byType(ListView), const Offset(0, -120));
    await tester.ensureVisible(find.text('Save task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a completion target date.'), findsOneWidget);
    expect(asked.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('an old task can still pick a date', (tester) async {
    // Django keeps a task with any target_date; one from years back used to
    // make showDatePicker assert on its own range.
    final old = CareTask.fromJson(
        jsonDecode(jsonEncode({...sampleTask, 'target_date': '2019-05-01'}))
            as Json);
    await tester.pumpWidget(
        MaterialApp(theme: appTheme(), home: TaskForm(careApi([]), task: old)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2019-05-01'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
