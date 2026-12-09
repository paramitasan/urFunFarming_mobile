import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

Map<String, Object?> listPage(List<String> names) => {
      'count': names.length,
      'page': 1,
      'num_pages': 1,
      'results': [
        for (final (i, name) in names.indexed)
          {
            'id': i + 1,
            'display_name': name,
            'garden_name': 'Tebet Rooftop Garden',
            'planting_date': '2026-09-01',
            'is_public': true,
            'entry_count': 0,
            'latest_entry': null,
          },
      ],
    };

final entryJson = {
  'id': 3,
  'planting': 7,
  'date': '2026-10-24',
  'time': '07:30',
  'height_cm': 92.5,
  'stage': 'fruiting',
  'health': 'healthy',
  'observation': 'First fruit set.',
  'photos': [],
};

Map<String, Object?> plantJson(List<Object> entries) => {
      'id': 7,
      'display_name': 'Cherry Tomato',
      'garden_name': 'Tebet Rooftop Garden',
      'planting_date': '2026-09-01',
      'is_public': true,
      'day_number': 90,
      'grower_name': 'Mia',
      'is_owner': true,
      'entries': entries,
    };

/// A provider on a fake server. The server can wait (a Future) so the
/// test can look at the loading state first.
JournalProvider fakeProvider(
  Future<http.Response> Function(http.Request) server,
) {
  return JournalProvider(
    JournalApi(
      MarketApi(
        Uri.parse('https://example.test'),
        MockClient(server),
        session: const MarketSession('abc', 'Mia', true),
      ),
    ),
  );
}

void main() {
  test('the list goes from loading to success', () async {
    final answer = Completer<http.Response>();
    final journal = fakeProvider((_) => answer.future);

    final loading = journal.loadList();
    expect(journal.listStatus, LoadStatus.loading);

    answer.complete(reply(listPage(['Cherry Tomato', 'Basil'])));
    await loading;

    expect(journal.listStatus, LoadStatus.success);
    expect(
        [for (final p in journal.plants) p.name], ['Cherry Tomato', 'Basil']);
    expect(journal.count, 2);
  });

  test('the list goes from loading to error with the message', () async {
    final answer = Completer<http.Response>();
    final journal = fakeProvider((_) => answer.future);

    final loading = journal.loadList();
    expect(journal.listStatus, LoadStatus.loading);

    answer.complete(reply({'detail': 'Only growers can keep a journal.'}, 403));
    await loading;

    expect(journal.listStatus, LoadStatus.error);
    expect(journal.listError, 'Only growers can keep a journal.');
  });

  test('an older answer never replaces a newer one', () async {
    final first = Completer<http.Response>();
    final second = Completer<http.Response>();
    final answers = [first, second];
    final journal = fakeProvider((_) => answers.removeAt(0).future);

    final old = journal.loadList();
    final latest = journal.loadList();
    // The newer load answers first, then the old one comes in late.
    second.complete(reply(listPage(['Basil'])));
    await latest;
    first.complete(reply(listPage(['Cherry Tomato'])));
    await old;

    expect([for (final p in journal.plants) p.name], ['Basil']);
  });

  test('apply sends the filters from page 1 and keeps the counts', () async {
    final sent = <http.Request>[];
    final journal = fakeProvider((request) async {
      sent.add(request);
      return reply({
        ...listPage(['Rosella']),
        'counts': {
          'stage': {'flowering': 5, 'fruiting': 2},
          'health': {'healthy': 12},
        },
      });
    });
    journal.page = 3;

    await journal.applyFilters(
      plant: 4,
      stages: {Stage.fruiting, Stage.flowering},
      healths: {Health.healthy},
      sort: JournalSort.tallest,
    );

    expect(sent.single.url.queryParametersAll, {
      'plant': ['4'],
      // Always in the enum's order, whatever order they were ticked in.
      'stage': ['flowering', 'fruiting'],
      'health': ['healthy'],
      'sort': ['tallest'],
      'page': ['1'],
    });
    expect(journal.stageCounts[Stage.flowering], 5);
    // A stage the server left out counts as 0.
    expect(journal.stageCounts[Stage.seedling], 0);
    expect(journal.healthCounts[Health.healthy], 12);
  });

  test('deleting the last entry leaves an empty timeline', () async {
    var deleted = false;
    final journal = fakeProvider((request) async {
      if (request.method == 'DELETE') {
        deleted = true;
        return http.Response('', 204);
      }
      if (request.url.path == '/api/journal/plants/7/') {
        return reply(plantJson(deleted ? [] : [entryJson]));
      }
      return reply(listPage([]));
    });
    await journal.loadDetail(7);
    expect(journal.detail!.entries, hasLength(1));

    await journal.deleteEntry(journal.detail!.entries.single);

    expect(deleted, isTrue);
    expect(journal.detailStatus, LoadStatus.success);
    expect(journal.detail!.entries, isEmpty);
  });
}
