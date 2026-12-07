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

  group('profile', () {
    const ayu = {
      'username': 'ayu',
      'display_name': 'Ayu Lestari',
      'bio': 'Chillies on a balcony.',
      'phone': '+62 812 0000 0000',
      'contact_email': 'ayu@example.com',
      'is_grower': true,
      'is_buyer': false,
      'location': '31.74.01.1001',
      'area': 'Tebet',
      'city': 'Jakarta Selatan',
    };

    test('loads every field with the token', () async {
      final requests = <http.Request>[];
      final auth = authWith((r) async {
        requests.add(r);
        return reply(ayu);
      });
      final profile = await auth.profile();
      expect(profile.bio, 'Chillies on a balcony.');
      expect(profile.email, 'ayu@example.com');
      expect(profile.location, '31.74.01.1001');
      expect(profile.place, 'Tebet, Jakarta Selatan');
      expect(profile.user.roles, 'Grower');
      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/api/auth/profile/');
      expect(requests.single.headers['Authorization'], 'Token abc');
    });

    test('no area gives an empty place', () {
      expect(AccountProfile.fromJson(const {'username': 'u'}).place, '');
    });

    Future<AccountProfile> save(AuthApi auth) => auth.saveProfile(
          displayName: ' Ayu L ',
          bio: ' Chillies. ',
          location: '',
          phone: '',
          email: ' ayu@example.com ',
          isGrower: false,
          isBuyer: true,
        );

    test('save sends the form and updates the session', () async {
      final requests = <http.Request>[];
      final auth = authWith((r) async {
        requests.add(r);
        return reply({
          ...ayu,
          'display_name': 'Ayu L',
          'is_grower': false,
          'is_buyer': true,
        });
      });
      final saved = await save(auth);
      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/api/auth/profile/');
      expect(jsonDecode(requests.single.body), {
        'display_name': 'Ayu L',
        'bio': 'Chillies.',
        'location': '',
        'phone': '',
        'contact_email': 'ayu@example.com',
        'is_grower': false,
        'is_buyer': true,
      });
      expect(saved.displayName, 'Ayu L');
      // The Market tab sees the new name and that this is no grower now.
      expect(auth.market.session?.token, 'abc');
      expect(auth.market.session?.name, 'Ayu L');
      expect(auth.market.session?.grower, isFalse);
    });

    test('save errors come back per field', () async {
      final auth = authWith((_) async => reply({
            'errors': {
              'contact_email': ['Enter a valid email address.'],
            }
          }, 400));
      await expectLater(
          save(auth),
          throwsA(isA<FormFailure>().having((e) => e['contact_email'],
              'contact_email', 'Enter a valid email address.')));
      expect(auth.market.session?.name, 'Ayu Lestari');
    });

    test('an ended session is forgotten', () async {
      final auth =
          authWith((_) async => reply({'detail': 'Invalid token.'}, 401));
      await expectLater(
          auth.profile(),
          throwsA(isA<MarketFailure>()
              .having((e) => e.message, 'message', contains('session'))));
      expect(auth.market.session, isNull);
    });
  });

  test('locations searches with q and reads code and label', () async {
    final requests = <http.Request>[];
    final auth = authWith((r) async {
      requests.add(r);
      return reply([
        {'code': '31.74.01.1001', 'label': 'Tebet Barat, Tebet, Jakarta'},
        {'code': 5},
      ]);
    });
    final places = await auth.locations(' teb ');
    expect(requests.single.url.path, '/api/auth/locations/');
    expect(requests.single.url.queryParameters, {'q': 'teb'});
    expect(requests.single.headers['Authorization'], 'Token abc');
    // Anything malformed is skipped.
    expect(places.map((p) => p.label), ['Tebet Barat, Tebet, Jakarta']);
    expect(places.single.code, '31.74.01.1001');
  });

  group('password', () {
    Future<void> change(AuthApi auth) => auth.changePassword(
        oldPassword: 'garden123',
        newPassword1: 'harvest456',
        newPassword2: 'harvest456');

    test('sends Django\'s field names and keeps the session', () async {
      final requests = <http.Request>[];
      final auth = authWith((r) async {
        requests.add(r);
        return reply({'message': 'Password updated.'});
      });
      await change(auth);
      expect(requests.single.url.path, '/api/auth/password/');
      expect(jsonDecode(requests.single.body), {
        'old_password': 'garden123',
        'new_password1': 'harvest456',
        'new_password2': 'harvest456',
      });
      expect(auth.market.session?.token, 'abc');
    });

    test('a wrong current password comes back on its field', () async {
      final auth = authWith((_) async => reply({
            'errors': {
              'old_password': ['Your old password was entered incorrectly.'],
            }
          }, 400));
      await expectLater(
          change(auth),
          throwsA(isA<FormFailure>().having((e) => e['old_password'],
              'old_password', contains('incorrectly'))));
    });

    test('too many tries says to wait', () async {
      final auth = authWith((_) async => reply({
            'detail': 'Request was throttled. Expected available in 42 '
                'seconds.'
          }, 429));
      await expectLater(
          change(auth),
          throwsA(isA<MarketFailure>()
              .having((e) => e.message, 'message', AuthApi.tooManyAttempts)
              .having((e) => e.status, 'status', 429)));
    });
  });

  group('delete', () {
    test('sends the password and forgets the session', () async {
      final requests = <http.Request>[];
      final auth = authWith((r) async {
        requests.add(r);
        return http.Response('', 204);
      });
      await auth.deleteAccount(password: 'garden123');
      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/api/auth/delete/');
      expect(jsonDecode(requests.single.body), {'password': 'garden123'});
      expect(auth.market.session, isNull);
    });

    test('a wrong password keeps everything', () async {
      final auth = authWith((_) async => reply({
            'errors': {
              'password': ["That password isn't right. Nothing was deleted."],
            }
          }, 400));
      await expectLater(
          auth.deleteAccount(password: 'nope'),
          throwsA(isA<FormFailure>().having(
              (e) => e['password'], 'password', contains('Nothing was'))));
      expect(auth.market.session, isNotNull);
    });

    test('a server error keeps the session', () async {
      final auth = authWith((_) async => reply({'detail': 'Oops'}, 500));
      await expectLater(auth.deleteAccount(password: 'garden123'),
          throwsA(isA<MarketFailure>()));
      expect(auth.market.session, isNotNull);
    });
  });
}
