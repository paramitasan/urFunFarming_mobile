import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/forum_preview.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// What GET /api/forum/ gives a visitor, newest first.
final forumPage = {
  'count': 3,
  'page': 1,
  'num_pages': 1,
  'results': [
    for (final (title, topic, replies) in [
      ('Why are my pak choy leaves turning yellow?', 'Plant care', 4),
      ('Which herbs handle a west-facing balcony?', 'Balcony growing', 1),
      ('Best soil mix for a rooftop bed?', 'Soil', 0),
    ])
      {
        'id': title.length,
        'title': title,
        'topic': 'x',
        'topic_label': topic,
        'is_answered': false,
        'vote_count': 0,
        'reply_count': replies,
      },
  ],
};

/// A fake server: the forum answers [forum] with [status]; everything else
/// is an empty marketplace.
MarketApi api(Object? forum,
        {int status = 200, MarketSession? session, List<http.Request>? seen}) =>
    MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      seen?.add(r);
      if (r.url.path == '/api/forum/') {
        return http.Response(jsonEncode(forum), status,
            headers: {'content-type': 'application/json'});
      }
      return http.Response(
          jsonEncode({'count': 0, 'page': 1, 'pages': 1, 'results': []}), 200,
          headers: {'content-type': 'application/json'});
    }), session: session);

Future<void> pumpHome(WidgetTester tester, MarketApi api,
    {String? userName, ValueChanged<AppDestination>? onOpen}) async {
  tester.view.physicalSize = const Size(390, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: Scaffold(
      body: HomePage(
        isGrower: false,
        onOpen: onOpen ?? (_) {},
        userName: userName,
        marketApi: api,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a visitor sees the two newest questions', (tester) async {
    final seen = <http.Request>[];
    await pumpHome(tester, api(forumPage, seen: seen));

    expect(find.text('From the forum'), findsOneWidget);
    expect(find.text('Why are my pak choy leaves turning yellow?'),
        findsOneWidget);
    expect(find.text('4 answers in Plant care'), findsOneWidget);
    expect(find.text('1 answer in Balcony growing'), findsOneWidget);
    expect(find.text('Best soil mix for a rooftop bed?'), findsNothing);

    final forum = seen.singleWhere((r) => r.url.path == '/api/forum/');
    expect(forum.method, 'GET');
    expect(forum.headers, isNot(contains('Authorization')));
  });

  const failed = 'Couldn’t load the questions. Try again later.';
  for (final (name, body, status, message) in [
    ('a server error', <String, Object>{'detail': 'oops'}, 500, failed),
    (
      'no questions',
      {...forumPage, 'count': 0, 'results': <Object>[]},
      200,
      'No questions yet. Be the first to ask.'
    ),
    ('an unexpected answer', <Object>['not', 'a', 'page'], 200, failed),
  ]) {
    testWidgets('on $name the title stays with a message', (tester) async {
      await pumpHome(tester, api(body, status: status));
      expect(find.text('From the forum'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'See all'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('questions with missing fields are skipped', (tester) async {
    await pumpHome(
        tester,
        api({
          'results': [
            {'title': 'No topic', 'reply_count': 2},
            (forumPage['results']! as List)[1],
          ]
        }));
    expect(find.text('No topic'), findsNothing);
    expect(find.text('1 answer in Balcony growing'), findsOneWidget);
  });

  testWidgets('a logged-in user does not get the section', (tester) async {
    final seen = <http.Request>[];
    await pumpHome(tester, api(forumPage, seen: seen), userName: 'Ayu');
    expect(find.byType(ForumPreview), findsNothing);
    expect(seen.map((r) => r.url.path), isNot(contains('/api/forum/')));
  });

  testWidgets('See all opens the Forum tab', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: appTheme(), home: AppShell(marketApi: api(forumPage))));
    await tester.pumpAndSettle();

    final seeAll = find.descendant(
        of: find.byType(ForumPreview), matching: find.text('See all'));
    await tester.tap(seeAll);
    await tester.pumpAndSettle();
    expect(find.byType(ForumPage), findsOneWidget);
  });
}
