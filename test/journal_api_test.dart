import 'dart:convert';
import 'dart:typed_data';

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

// An entry as the server sends it back after saving.
const entryReply = {
  'id': 3,
  'planting': 7,
  'date': '2026-10-24',
  'time': '07:30:00',
  'height_cm': 92,
  'stage': 'fruiting',
  'health': 'healthy',
  'observation': 'Fruits set.',
  'photos': [],
};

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

  test('with photo files the entry goes as multipart', () async {
    final sent = <http.Request>[];
    final api = fakeApi(
      sent,
      (_) => reply(entryReply),
    );

    await api.updateEntry(
      3,
      date: DateTime(2026, 10, 24),
      time: '07:30',
      heightCm: 92,
      stage: Stage.fruiting,
      health: Health.healthy,
      observation: 'Fruits set.',
      photoUrls: ['https://a.test/1.jpg', 'https://a.test/2.jpg'],
      removePhotos: [4, 5],
      uploads: [
        PhotoUpload(name: 'leaf.jpg', bytes: Uint8List.fromList([1, 2, 3])),
        PhotoUpload(name: 'fruit.png', bytes: Uint8List.fromList([4, 5])),
      ],
    );

    final request = sent.single;
    expect(request.method, 'PUT');
    expect(request.headers['Authorization'], 'Token abc');
    expect(request.headers['content-type'], startsWith('multipart/form-data'));

    // Every part as "name=value", files as "name:filename".
    final body = latin1.decode(request.bodyBytes);
    final parts = [
      for (final m in RegExp(
        r'name="([^"]+)"(?:; filename="([^"]+)")?[^\r]*\r\n'
        r'(?:[^\r]+\r\n)*\r\n([^\r]*)',
      ).allMatches(body))
        m[2] == null ? '${m[1]}=${m[3]}' : '${m[1]}:${m[2]}',
    ];
    expect(parts, [
      'date=2026-10-24',
      'time=07:30',
      'height_cm=92.0',
      'stage=fruiting',
      'health=healthy',
      'observation=Fruits set.',
      // A list repeats its name, once per item.
      'photo_urls=https://a.test/1.jpg',
      'photo_urls=https://a.test/2.jpg',
      'remove_photos=4',
      'remove_photos=5',
      'photos:leaf.jpg',
      'photos:fruit.png',
    ]);
  });

  test('without photo files the entry is still JSON', () async {
    final sent = <http.Request>[];
    final api = fakeApi(sent, (_) => reply(entryReply, 201));
    await api.createEntry(
      plantId: 7,
      date: DateTime(2026, 10, 24),
      time: '07:30',
      heightCm: 92,
      stage: Stage.fruiting,
      health: Health.healthy,
      observation: 'Fruits set.',
    );
    expect(sent.single.headers['content-type'], startsWith('application/json'));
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
