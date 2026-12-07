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

  group('register', () {
    Future<void> register(AuthApi auth) => auth.register(
          displayName: ' Ayu Lestari ',
          username: 'ayu',
          password1: 'garden123',
          password2: 'garden123',
          isGrower: true,
          isBuyer: false,
        );

    test('sends the form, then logs in with it', () async {
      final requests = <http.Request>[];
      final auth = authWith((r) async {
        requests.add(r);
        return r.url.path == '/api/auth/register/'
            ? reply({'username': 'ayu', 'display_name': 'Ayu Lestari'}, 201)
            : reply({
                'token': 'new',
                'username': 'ayu',
                'display_name': 'Ayu Lestari',
                'is_grower': true,
                'is_buyer': false,
              });
      }, session: null);

      await register(auth);
      expect(requests.map((r) => r.url.path),
          ['/api/auth/register/', '/api/auth/login/']);
      expect(requests.first.method, 'POST');
      expect(requests.first.headers['Authorization'], isNull);
      expect(jsonDecode(requests.first.body), {
        'display_name': 'Ayu Lestari',
        'username': 'ayu',
        'password1': 'garden123',
        'password2': 'garden123',
        'is_grower': true,
        'is_buyer': false,
      });
      expect(jsonDecode(requests.last.body),
          {'username': 'ayu', 'password': 'garden123'});
      expect(auth.market.session?.token, 'new');
    });

    test('the server\'s form errors come back per field', () async {
      final auth = authWith(
          (_) async => reply({
                'errors': {
                  'username': ['A user with that username already exists.'],
                  'password2': ['The two password fields didn’t match.'],
                  '__all__': [
                    'Pick at least one role: growing, buying, or both.'
                  ],
                }
              }, 400),
          session: null);

      await expectLater(
          register(auth),
          throwsA(isA<FormFailure>()
              .having((e) => e['username'], 'username',
                  'A user with that username already exists.')
              .having((e) => e['password2'], 'password2',
                  'The two password fields didn’t match.')
              .having((e) => e.message, 'message',
                  'Pick at least one role: growing, buying, or both.')));
      expect(auth.market.session, isNull);
    });

    test('a failed log in after sign-up says the account is ready', () async {
      final auth = authWith(
          (r) async => r.url.path == '/api/auth/register/'
              ? reply({'username': 'ayu'}, 201)
              : reply({'detail': 'Server error'}, 500),
          session: null);
      await expectLater(
          register(auth),
          throwsA(isA<MarketFailure>().having(
              (e) => e.message, 'message', contains('account is ready'))));
    });
  });

  test('a log in reply without a token after sign-up is a readable error',
      () async {
    final auth = authWith(
        (r) async => r.url.path == '/api/auth/register/'
            ? reply({'username': 'ayu'}, 201)
            : reply({'username': 'ayu'}),
        session: null);
    await expectLater(
        auth.register(
          displayName: 'Ayu Lestari',
          username: 'ayu',
          password1: 'garden123',
          password2: 'garden123',
          isGrower: true,
          isBuyer: false,
        ),
        throwsA(isA<MarketFailure>().having(
            (e) => e.message, 'message', contains('account is ready'))));
    expect(auth.market.session, isNull);
  });

  test('save, password and delete are not available yet', () async {
    var calls = 0;
    final auth = authWith((r) async {
      calls++;
      return reply({});
    });
    final notYet = isA<MarketFailure>()
        .having((e) => e.message, 'message', contains('not available yet'))
        .having((e) => e.status, 'status', 501);

    await expectLater(
        auth.saveProfile(
            displayName: 'Ayu',
            bio: '',
            area: '',
            city: '',
            phone: '',
            email: '',
            isGrower: true,
            isBuyer: false),
        throwsA(notYet));
    await expectLater(
        auth.changePassword(
            oldPassword: 'a', newPassword1: 'b', newPassword2: 'b'),
        throwsA(notYet));
    await expectLater(auth.deleteAccount(password: 'a'), throwsA(notYet));
    // No endpoint is guessed.
    expect(calls, 0);
  });
}
