import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

const emptyPage = {'count': 0, 'page': 1, 'num_pages': 1, 'results': []};

/// A JournalApi on a fake server, logged in as Mia unless [loggedIn] is
/// false. Every request it sends lands in [sent].
JournalApi fakeApi(
  List<http.Request> sent,
  http.Response Function(http.Request) server, {
  bool loggedIn = true,
}) {
  return JournalApi(
    MarketApi(
      Uri.parse('https://example.test'),
      MockClient((request) async {
        sent.add(request);
        return server(request);
      }),
      session: loggedIn ? const MarketSession('abc', 'Mia', true) : null,
    ),
  );
}

void main() {
  test('sends the token and the filters that are set', () async {
    final sent = <http.Request>[];
    final api = fakeApi(sent, (_) => reply(emptyPage));

    await api.list(
      query: ' tomato ',
      stages: [Stage.flowering, Stage.fruiting],
      page: 2,
    );

    final request = sent.single;
    expect(request.headers['Authorization'], 'Token abc');
    expect(request.url.path, '/api/journal/');
    // Trimmed, both stages, and nothing for the empty ones.
    expect(request.url.queryParametersAll, {
      'q': ['tomato'],
      'stage': ['flowering', 'fruiting'],
      'page': ['2'],
    });
  });

  test('a 401 forgets the token', () async {
    final sent = <http.Request>[];
    final api = fakeApi(sent, (_) => reply({'detail': 'Invalid token.'}, 401));

    await expectLater(
      api.list(),
      throwsA(isA<MarketFailure>()
          .having((e) => e.message, 'message',
              'Your session has ended. Log in again.')
          .having((e) => e.status, 'status', 401)),
    );
    expect(api.market.session, isNull);
  });

  test('a 400 gives the message for each field', () async {
    final sent = <http.Request>[];
    final api = fakeApi(
      sent,
      (_) => reply({
        'errors': {
          'date': ['The date cannot be in the future.'],
          'height_cm': ['Ensure this value is greater than or equal to 0.'],
        },
      }, 400),
    );

    try {
      await api.createEntry(
        plantId: 7,
        date: DateTime(2026, 12, 31),
        time: '07:30',
        heightCm: -1,
        stage: Stage.seedling,
        health: Health.healthy,
        observation: 'First leaves.',
      );
      fail('createEntry should throw');
    } on FormFailure catch (e) {
      expect(e['date'], 'The date cannot be in the future.');
      expect(
          e['height_cm'], 'Ensure this value is greater than or equal to 0.');
    }
    // The body was sent the way the API wants it.
    expect(jsonDecode(sent.single.body), {
      'planting': 7,
      'date': '2026-12-31',
      'time': '07:30',
      'height_cm': -1.0,
      'stage': 'seedling',
      'health': 'healthy',
      'observation': 'First leaves.',
      'photo_urls': [],
    });
  });

  test('a 403 shows the server message', () async {
    final sent = <http.Request>[];
    final api = fakeApi(
      sent,
      (_) => reply({'detail': 'This journal is private.'}, 403),
      loggedIn: false,
    );

    await expectLater(
      api.plant(7),
      throwsA(isA<MarketFailure>()
          .having((e) => e.message, 'message', 'This journal is private.')),
    );
    // A visitor opens the page without a token.
    expect(sent.single.headers.containsKey('Authorization'), isFalse);
  });

  test('deleting an entry accepts the empty 204', () async {
    final sent = <http.Request>[];
    final api = fakeApi(sent, (_) => http.Response('', 204));

    await api.deleteEntry(3);

    expect(sent.single.method, 'DELETE');
    expect(sent.single.url.path, '/api/journal/entries/3/');
  });

  test('deleting a journal returns the server message', () async {
    final sent = <http.Request>[];
    final api = fakeApi(
      sent,
      (_) => reply({
        'message': 'Entries deleted',
        'detail': "Bok choy's entries were removed. The plant stays in My "
            'gardens.',
      }),
    );

    final message = await api.deleteJournal(7);

    expect(sent.single.method, 'DELETE');
    expect(sent.single.url.path, '/api/journal/plants/7/entries/');
    expect(message, startsWith("Bok choy's entries were removed."));
  });
}
