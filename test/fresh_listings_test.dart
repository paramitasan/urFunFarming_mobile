import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/marketplace/listing_detail.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/listing_card.dart';

const heading = 'Fresh from nearby rooftops';

Map<String, Object> harvest(int i) => {
      'id': 'h$i',
      'title': 'Harvest $i',
      'description': 'Rooftop harvest',
      'category': 'herbs',
      'quantity_label': '5 bunches',
      'price_label': 'Rp8.000',
      'price_unit_label': 'bunch',
      'status_label': 'Available',
      'city': 'Depok',
      'area': 'Beji',
      'grower_name': 'Ayu',
      'can_manage': false,
    };

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

http.Response catalogOf(int count) => reply({
      'count': count,
      'page': 1,
      'pages': 1,
      'results': [for (var i = 1; i <= count; i++) harvest(i)],
    });

MarketApi apiWith(Future<http.Response> Function(http.Request) handler) =>
    MarketApi(Uri.parse('https://example.test'), MockClient(handler));

Future<void> pumpHome(WidgetTester tester, MarketApi api) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: Scaffold(
      body: HomePage(isGrower: true, onOpen: (_) {}, marketApi: api),
    ),
  ));
}

void main() {
  testWidgets('placeholders show while loading, then the listings',
      (tester) async {
    final answer = Completer<http.Response>();
    final paths = <String>[];
    await pumpHome(tester, apiWith((r) {
      paths.add(r.url.path);
      return answer.future;
    }));
    expect(find.text(heading), findsOneWidget);
    expect(find.byType(ListingCardPlaceholder), findsNWidgets(3));
    expect(find.byType(ListingCard), findsNothing);

    answer.complete(catalogOf(2));
    await tester.pump();
    expect(find.byType(ListingCardPlaceholder), findsNothing);
    expect(find.byType(ListingCard), findsNWidgets(2));
    expect(find.text('Harvest 1'), findsOneWidget);
    expect(paths, ['/api/marketplace/listings/']);
  });

  const failed = 'Couldn’t load the listings. Try again later.';

  testWidgets('no listings keeps the title and says so', (tester) async {
    await pumpHome(tester, apiWith((_) async => catalogOf(0)));
    await tester.pump();
    expect(find.text(heading), findsOneWidget);
    expect(find.text('No listings yet.'), findsOneWidget);
    expect(find.byType(ListingCardPlaceholder), findsNothing);
    expect(find.byType(ListingCard), findsNothing);
  });

  testWidgets('a server error keeps the title with a message', (tester) async {
    await pumpHome(
        tester, apiWith((_) async => reply({'detail': 'Server error'}, 500)));
    await tester.pump();
    expect(find.text(heading), findsOneWidget);
    expect(find.text(failed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a network failure keeps the title with a message',
      (tester) async {
    await pumpHome(
        tester, apiWith((_) async => throw http.ClientException('offline')));
    await tester.pump();
    expect(find.text(heading), findsOneWidget);
    expect(find.text(failed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows at most six listings', (tester) async {
    await pumpHome(tester, apiWith((_) async => catalogOf(8)));
    await tester.pump();
    expect(find.byType(ListingCard, skipOffstage: false), findsNWidgets(6));
  });

  testWidgets('View listing opens that listing', (tester) async {
    final paths = <String>[];
    await pumpHome(tester, apiWith((r) async {
      paths.add(r.url.path);
      return r.url.path == '/api/marketplace/listings/'
          ? catalogOf(2)
          : reply(harvest(2));
    }));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('View listing, Harvest 2'));
    await tester.pumpAndSettle();
    expect(tester.widget<ListingDetail>(find.byType(ListingDetail)).id, 'h2');
    expect(paths.last, '/api/marketplace/listings/h2/');
  });

  testWidgets('See all opens Market, and scrolling does not reload',
      (tester) async {
    var catalogCalls = 0;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: AppShell(
        marketApi: apiWith((_) async {
          catalogCalls++;
          return catalogOf(3);
        }),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    expect(catalogCalls, 1);

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.byType(MarketScreen), findsOneWidget);
  });

  testWidgets('See all takes taps over 44 px and stays level with the title',
      (tester) async {
    await pumpHome(tester, apiWith((r) async => catalogOf(2)));
    await tester.pumpAndSettle();
    final title = tester.getRect(find.text(heading));
    final label = tester.getRect(find.text('See all'));
    final button = tester.getRect(find.widgetWithText(TextButton, 'See all'));

    expect(button.height, greaterThanOrEqualTo(44));
    expect(button.width, greaterThanOrEqualTo(44));
    expect(label.center.dy, moreOrLessEquals(title.center.dy, epsilon: 0.5));
    // The gaps are as before: 28 above for a visitor, 10 to the cards.
    expect(tester.getTopLeft(find.byType(ListingCard).first).dy - title.bottom,
        10);
    expect(button.top, title.top - 28);
  });

  testWidgets('no layout errors with listings at 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHome(tester, apiWith((_) async => catalogOf(3)));
    await tester.pump();
    await tester.scrollUntilVisible(find.text(heading), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.byType(ListingCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
