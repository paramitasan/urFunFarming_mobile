import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

AuthApi authWith(Future<http.Response> Function(http.Request) handler,
        {MarketSession? session =
            const MarketSession('abc', 'Ayu Lestari', true)}) =>
    AuthApi(MarketApi(Uri.parse('https://example.test'), MockClient(handler),
        session: session));

void main() {
  test('me reads the user with the saved token', () async {
    final requests = <http.Request>[];
    final auth = authWith((r) async {
      requests.add(r);
      return reply({
        'username': 'ayu',
        'display_name': 'Ayu Lestari',
        'is_grower': true,
        'is_buyer': true,
        'last_login': null,
      });
    });

    final user = await auth.me();
    expect(user.username, 'ayu');
    expect(user.displayName, 'Ayu Lestari');
    expect(user.roles, 'Grower and buyer');
    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, '/api/auth/me/');
    expect(requests.single.headers['Authorization'], 'Token abc');
  });

  test('the role label follows the roles', () {
    AuthUser user(bool grower, bool buyer) => AuthUser(
        username: 'u', displayName: 'U', isGrower: grower, isBuyer: buyer);
    expect(user(true, false).roles, 'Grower');
    expect(user(false, true).roles, 'Buyer');
    expect(user(false, false).roles, '');
  });

  test('without a session it does not call the server', () async {
    var calls = 0;
    final auth = authWith((_) async {
      calls++;
      return reply({});
    }, session: null);
    await expectLater(auth.me(), throwsA(isA<MarketFailure>()));
    expect(calls, 0);
  });

  test('a token the server rejects is forgotten', () async {
    final auth =
        authWith((_) async => reply({'detail': 'Invalid token.'}, 401));
    await expectLater(auth.me(), throwsA(isA<MarketFailure>()));
    expect(auth.market.session, isNull);
  });

  test('a network failure becomes a readable error', () async {
    final auth = authWith((_) async => throw http.ClientException('offline'));
    await expectLater(
        auth.me(),
        throwsA(isA<MarketFailure>()
            .having((e) => e.message, 'message', contains('Cannot reach'))));
    expect(auth.market.session, isNotNull);
  });
}
