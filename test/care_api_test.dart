import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/care/care_api.dart';
import 'package:urfunfarming_mobile/care/care_bootstrap.dart';
import 'package:urfunfarming_mobile/config.dart';

const root = 'https://care.example';

// The charset keeps the '·' of a planting label in UTF-8, the way Django
// sends it; http encodes a reply body as latin-1 without one.
http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json; charset=utf-8'});

// The samples below are const maps; a model reads what came over the wire.
Json asJson(Object sample) => jsonDecode(jsonEncode(sample)) as Json;

const sampleTask = {
  'id': 1,
  'planting': 3,
  'planting_label': 'Cherry tomato · Balcony rack, Tebet',
  'activity': 'water',
  'activity_label': 'Water',
  'title': 'Water Cherry tomato',
  'target_date': '2026-12-09',
  'target_time': '07:00',
  'notes': '',
  'status': 'todo',
  'status_label': 'To do',
  'created_at': '2026-12-07T10:00:00+07:00',
  'updated_at': '2026-12-07T10:00:00+07:00'
};
const sampleTaskPage = {
  'count': 7,
  'page': 1,
  'num_pages': 1,
  'totals': {'all': 7, 'todo': 3, 'in_progress': 2, 'completed': 2},
  'results': [sampleTask]
};
const samplePlanting = {
  'id': 3,
  'label': 'Cherry tomato · Balcony rack, Tebet',
  'display_name': 'Cherry tomato',
  'garden_name': 'Balcony rack'
};
const samplePlantingPage = {
  'count': 1,
  'page': 1,
  'num_pages': 1,
  'results': [samplePlanting]
};
const sampleSettings = {
  'max_rain_mm': 2,
  'max_temp_c': 32,
  'max_wind_kmh': 15,
  'defaults': {'max_rain_mm': 2, 'max_temp_c': 32, 'max_wind_kmh': 15},
  'updated_at': '2026-12-07T10:00:00+07:00'
};
const sampleSlot = {
  'time': '2026-12-09T07:00:00+07:00',
  'temp': 30,
  'rain_mm': 0,
  'wind_kmh': 5,
  'kind': 'clear',
  'description': 'Sunny',
  'good': true
};
const sampleWeather = {
  'available': true,
  'error': '',
  'today': {
    'summary': 'No rain expected today. Outdoor tasks fit best 06:00-12:00.',
    'rain': false,
    'slots': [sampleSlot]
  },
  'later': [sampleSlot],
  'best_times': [
    {
      'label': 'Tue 06:00-12:00',
      'date': '2026-12-09',
      'time': '07:00',
      'temp': 30,
      'rain_mm': 0,
      'kind': 'clear',
      'description': 'Sunny'
    }
  ]
};

// What the app sends, not what it reads back.
const newTask = {
  'planting': 3,
  'activity': 'water',
  'target_date': '2026-12-09'
};
const newLimits = {'max_rain_mm': 3, 'max_temp_c': 30, 'max_wind_kmh': 20};

void main() {
  test('every method sends the path, method and body of the contract',
      () async {
    var step = 0;
    final api = CareApi(Uri.parse(root), MockClient((r) async {
      expect(r.headers['Accept'], 'application/json');
      expect(r.headers['Authorization'], 'Token care-token');
      switch (step++) {
        case 0:
          expect('${r.method} ${r.url.path}', 'GET /api/care/tasks/');
          expect(r.url.queryParameters,
              {'status': 'todo', 'sort': 'date', 'page': '2'});
          return reply(sampleTaskPage);
        case 1:
          expect('${r.method} ${r.url.path}', 'GET /api/care/tasks/1/');
          return reply(sampleTask);
        case 2:
          expect('${r.method} ${r.url.path}', 'POST /api/care/tasks/');
          expect(jsonDecode(r.body), newTask);
          return reply(sampleTask, 201);
        case 3:
          expect('${r.method} ${r.url.path}', 'PUT /api/care/tasks/1/');
          expect(jsonDecode(r.body), {'title': 'Water the tomato'});
          return reply(sampleTask);
        case 4:
          expect('${r.method} ${r.url.path}', 'DELETE /api/care/tasks/1/');
          return http.Response('', 204);
        case 5:
          expect('${r.method} ${r.url.path}', 'POST /api/care/tasks/1/status/');
          expect(jsonDecode(r.body), {'status': 'completed'});
          return reply(sampleTask);
        case 6:
          expect('${r.method} ${r.url.path}', 'GET /api/care/my-plantings/');
          return reply(samplePlantingPage);
        case 7:
          expect('${r.method} ${r.url.path}', 'GET /api/care/settings/');
          return reply(sampleSettings);
        case 8:
          expect('${r.method} ${r.url.path}', 'PUT /api/care/settings/');
          expect(jsonDecode(r.body), newLimits);
          return reply(sampleSettings);
        case 9:
          expect('${r.method} ${r.url.path}', 'GET /api/care/weather/');
          return reply(sampleWeather);
        default:
          fail('Unexpected request');
      }
    }), readToken: () => 'care-token');

    await api.tasks(status: 'todo', sort: 'date', page: 2);
    await api.task(1);
    await api.createTask(newTask);
    await api.updateTask(1, {'title': 'Water the tomato'});
    await api.deleteTask(1);
    await api.setStatus(1, 'completed');
    await api.plantings();
    await api.limits();
    await api.saveLimits(newLimits);
    await api.weather();
    expect(step, 10);
  });

  test('the first page needs no filters, and no reader means no token',
      () async {
    late http.Request sent;
    final api = CareApi(Uri.parse(root), MockClient((r) async {
      sent = r;
      return reply(sampleTaskPage);
    }));

    await api.tasks();

    expect(sent.url.queryParameters, {'page': '1'});
    expect(sent.headers.containsKey('Authorization'), isFalse);
  });

  test('the task list envelope and a task read as in the contract', () async {
    final page = CareTaskPage.fromJson(asJson(sampleTaskPage));

    expect([page.count, page.page, page.numPages], [7, 1, 1]);
    expect(
        page.totals, {'all': 7, 'todo': 3, 'in_progress': 2, 'completed': 2});
    final task = page.tasks.single;
    expect(task.id, 1);
    expect(task.planting, 3);
    expect(task.plantingLabel, 'Cherry tomato · Balcony rack, Tebet');
    expect(task.activity, 'water');
    expect(task.activityLabel, 'Water');
    expect(task.title, 'Water Cherry tomato');
    expect(task.targetDate, '2026-12-09');
    expect(task.targetTime, '07:00');
    expect(task.notes, '');
    expect(task.status, 'todo');
    expect(task.statusLabel, 'To do');
    expect(task.createdAt, '2026-12-07T10:00:00+07:00');
    expect(task.updatedAt, '2026-12-07T10:00:00+07:00');
  });

  test('a task without a time of day keeps target_time null', () async {
    final api = CareApi(
        Uri.parse(root),
        MockClient((r) async => reply({
              ...sampleTask,
              'target_time': null,
              'notes': 'Only in the morning'
            })));

    final task = await api.task(1);

    expect(task.targetTime, isNull);
    expect(task.notes, 'Only in the morning');
  });

  test('the limits carry the defaults the reset button puts back', () async {
    final api = CareApi(
        Uri.parse(root), MockClient((r) async => reply(sampleSettings)));
    final limits = await api.limits();
    expect(limits.maxRainMm, 2);
    expect(limits.defaults,
        {'max_rain_mm': 2.0, 'max_temp_c': 32.0, 'max_wind_kmh': 15.0});
  });

  test('plantings, limits and slots read as in the contract', () async {
    final planting = CarePlanting.fromJson(asJson(samplePlanting));
    expect(planting.id, 3);
    expect(planting.label, 'Cherry tomato · Balcony rack, Tebet');
    expect(planting.displayName, 'Cherry tomato');
    expect(planting.gardenName, 'Balcony rack');

    final limits = CareLimits.fromJson(asJson(sampleSettings));
    expect(limits.maxRainMm, 2);
    expect(limits.maxTempC, 32);
    expect(limits.maxWindKmh, 15);
    expect(limits.updatedAt, '2026-12-07T10:00:00+07:00');

    // The same DecimalField may arrive as 2 or as 2.5.
    final decimals =
        CareLimits.fromJson(asJson({...sampleSettings, 'max_rain_mm': 2.5}));
    expect(decimals.maxRainMm, 2.5);
    expect(decimals.maxTempC, 32.0);

    final slot = CareSlot.fromJson(asJson(sampleSlot));
    expect(slot.time, '2026-12-09T07:00:00+07:00');
    expect(slot.temp, 30);
    expect(slot.rainMm, 0);
    expect(slot.windKmh, 5);
    expect(slot.kind, 'clear');
    expect(slot.description, 'Sunny');
    expect(slot.good, isTrue);
  });

  test('a forecast arrives flattened, with today, later and best times',
      () async {
    final api = CareApi(
        Uri.parse(root), MockClient((r) async => reply(sampleWeather)),
        readToken: () => 't');

    final weather = await api.weather();

    expect(weather.available, isTrue);
    expect(weather.error, '');
    expect(weather.summary,
        'No rain expected today. Outdoor tasks fit best 06:00-12:00.');
    expect(weather.rainToday, isFalse);
    expect(weather.today.single.description, 'Sunny');
    expect(weather.later.single.windKmh, 5);
    final best = weather.bestTimes.single;
    expect(best.label, 'Tue 06:00-12:00');
    expect(best.date, '2026-12-09');
    expect(best.time, '07:00');
    expect(best.temp, 30);
    expect(best.rainMm, 0);
    expect(best.kind, 'clear');
    expect(best.description, 'Sunny');
  });

  test('without a forecast the weather is empty, not an error', () async {
    // The endpoint answers 200 with available false, never 503, so this must
    // parse instead of throwing.
    final api = CareApi(
        Uri.parse(root),
        MockClient((r) async => reply({
              'available': false,
              'error': 'BMKG did not answer. Try again later.',
              'today': {'summary': '', 'rain': false, 'slots': []},
              'later': [],
              'best_times': []
            })),
        readToken: () => 't');

    final weather = await api.weather();

    expect(weather.available, isFalse);
    expect(weather.error, 'BMKG did not answer. Try again later.');
    expect(weather.summary, '');
    expect(weather.today, isEmpty);
    expect(weather.later, isEmpty);
    expect(weather.bestTimes, isEmpty);
  });

  test('form mistakes become one readable message', () async {
    final api = CareApi(
        Uri.parse(root),
        MockClient((r) async => reply({
              'errors': {
                'target_date': ['Enter a valid date.'],
                '__all__': ['This planting already has that task.']
              }
            }, 400)),
        readToken: () => 'care-token');

    const message = 'target_date: Enter a valid date.\n'
        'This planting already has that task.';
    await expectLater(
        api.createTask({'target_date': 'tomorrow'}),
        throwsA(isA<CareFailure>()
            .having((e) => e.status, 'status', 400)
            .having((e) => e.message, 'message', message)));
  });

  test('a 401 keeps its status and is never tried again without the token',
      () async {
    var calls = 0;
    final api = CareApi(Uri.parse(root), MockClient((r) async {
      calls++;
      expect(r.headers['Authorization'], 'Token expired');
      return reply({'detail': 'Invalid token.'}, 401);
    }), readToken: () => 'expired');

    await expectLater(
        api.tasks(),
        throwsA(isA<CareFailure>()
            .having((e) => e.status, 'status', 401)
            .having((e) => e.message, 'message', 'Invalid token.')));
    expect(calls, 1);

    await expectLater(api.weather(),
        throwsA(isA<CareFailure>().having((e) => e.status, 'status', 401)));
    expect(calls, 2);
  });

  test('a rejected token is handed back once, and only the one that was sent',
      () async {
    final dropped = <String>[];
    var token = 'expired';
    final api = CareApi(Uri.parse(root), MockClient((r) async {
      return reply({'detail': 'Invalid token.'}, 401);
    }), readToken: () => token, onUnauthorized: dropped.add);

    await expectLater(api.tasks(), throwsA(isA<CareFailure>()));
    expect(dropped, ['expired']);

    // A second login before the reply would otherwise drop the new token too.
    token = 'fresh';
    await expectLater(api.weather(), throwsA(isA<CareFailure>()));
    expect(dropped, ['expired', 'fresh']);
  });

  test('a 400 and a request without a token leave the session alone', () async {
    final dropped = <String>[];
    final api = CareApi(
        Uri.parse(root), MockClient((r) async => reply({'errors': {}}, 400)),
        readToken: () => 'good', onUnauthorized: dropped.add);
    await expectLater(api.tasks(), throwsA(isA<CareFailure>()));

    final anon = CareApi(Uri.parse(root),
        MockClient((r) async => reply({'detail': 'No token.'}, 401)),
        onUnauthorized: dropped.add);
    await expectLater(anon.tasks(), throwsA(isA<CareFailure>()));
    expect(dropped, isEmpty);
  });

  test('a 401 reads as the sign-in line, anything else as itself', () {
    expect(careMessage(const CareFailure('Invalid token.', 401)),
        'Sign in on the Market tab to plan your plant care.');
    expect(careMessage(const CareFailure('title: Give the task a title.', 400)),
        'title: Give the task a title.');
  });

  test('a 403 for a logged-in buyer and a 404 for a foreign task are readable',
      () async {
    final api = CareApi(
        Uri.parse(root),
        MockClient((r) async => r.method == 'DELETE'
            ? reply({'detail': 'Not found.'}, 404)
            : reply({'detail': 'Only growers can plan plant care.'}, 403)),
        readToken: () => 'buyer-token');

    await expectLater(
        api.limits(),
        throwsA(isA<CareFailure>()
            .having((e) => e.status, 'status', 403)
            .having((e) => e.message, 'message',
                'Only growers can plan plant care.')));
    await expectLater(api.deleteTask(9),
        throwsA(isA<CareFailure>().having((e) => e.status, 'status', 404)));
  });

  test('a 204 without a body ends a delete without an error', () async {
    final api = CareApi(
        Uri.parse(root), MockClient((r) async => http.Response('', 204)),
        readToken: () => 'care-token');

    await expectLater(api.deleteTask(1), completes);
  });

  test('care uses the shared API address, and the preview origin under /app/',
      () {
    expect(careOrigin(isWeb: false), apiBaseUrl);
    expect(
        careOrigin(isWeb: false, page: Uri.parse('http://127.0.0.1:8000/app/')),
        apiBaseUrl);
    expect(
        careOrigin(isWeb: true, page: Uri.parse('http://127.0.0.1:8000/app/')),
        'http://127.0.0.1:8000');
    expect(careOrigin(isWeb: true, page: Uri.parse('http://localhost:53421/')),
        apiBaseUrl);
  });
}
