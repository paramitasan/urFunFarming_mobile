import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

void main() {
  testWidgets('the app starts', (tester) async {
    final paths = <String>[];
    final api =
        MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      paths.add(r.url.path);
      return http.Response(
          jsonEncode({'count': 0, 'page': 1, 'pages': 1, 'results': []}), 200,
          headers: {'content-type': 'application/json'});
    }));
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    // A visitor's listings sit below How it works and load when scrolled
    // near, so starting asks the server nothing.
    expect(paths, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
