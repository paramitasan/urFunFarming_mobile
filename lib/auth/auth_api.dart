import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// The logged-in user, as GET /api/auth/me/ returns it.
class AuthUser {
  const AuthUser({
    required this.username,
    required this.displayName,
    required this.isGrower,
    required this.isBuyer,
  });

  factory AuthUser.fromJson(Json json) {
    final username = json['username'] as String? ?? '';
    return AuthUser(
      username: username,
      displayName: json['display_name'] as String? ?? username,
      isGrower: json['is_grower'] == true,
      isBuyer: json['is_buyer'] == true,
    );
  }

  final String username;
  final String displayName;
  final bool isGrower;
  final bool isBuyer;

  /// "Grower and buyer", "Grower" or "Buyer"; empty when neither.
  String get roles => switch ((isGrower, isBuyer)) {
        (true, true) => 'Grower and buyer',
        (true, false) => 'Grower',
        (false, true) => 'Buyer',
        (false, false) => '',
      };
}

/// The profile form, as GET /api/auth/profile/ returns it.
class AccountProfile {
  const AccountProfile({
    required this.username,
    required this.displayName,
    this.bio = '',
    this.phone = '',
    this.email = '',
    required this.isGrower,
    required this.isBuyer,
    this.location = '',
    this.area = '',
    this.city = '',
    this.memberSince,
  });

  factory AccountProfile.fromJson(Json json) {
    String text(String key) => json[key] as String? ?? '';
    final username = text('username');
    return AccountProfile(
      username: username,
      displayName: json['display_name'] as String? ?? username,
      bio: text('bio'),
      phone: text('phone'),
      email: text('contact_email'),
      isGrower: json['is_grower'] == true,
      isBuyer: json['is_buyer'] == true,
      location: text('location'),
      area: text('area'),
      city: text('city'),
      memberSince: DateTime.tryParse(text('date_joined'))?.toLocal(),
    );
  }

  final String username;
  final String displayName;
  final String bio;
  final String phone;
  final String email;
  final bool isGrower;
  final bool isBuyer;

  /// The village code; empty when no area is set.
  final String location;

  /// The district and city of [location].
  final String area;
  final String city;

  /// When the account was made; null until the server sends date_joined.
  final DateTime? memberSince;

  /// "Tebet, Jakarta Selatan", or empty.
  String get place => [area, city].where((s) => s.isNotEmpty).join(', ');

  AuthUser get user => AuthUser(
        username: username,
        displayName: displayName,
        isGrower: isGrower,
        isBuyer: isBuyer,
      );
}

/// A village to pick as the profile's area.
class Place {
  const Place(this.code, this.label);

  final String code;

  /// "Village, District, City".
  final String label;
}

/// A form the server turned down, with its messages per field. Messages
/// not tied to one field are under "__all__".
class FormFailure extends MarketFailure {
  FormFailure(this.fields, [int? status])
      : super(
          (fields['__all__'] ?? const ['Check the form and try again.'])
              .join(' '),
          status,
        );

  final Map<String, List<String>> fields;

  /// The first message for [field], if any.
  String? operator [](String field) => fields[field]?.first;
}

/// Account calls. They share the marketplace's session, so a log in on
/// either side counts for both.
class AuthApi {
  AuthApi(this.market);

  final MarketApi market;

  /// Shown when the server limits log in, sign-up, password or delete tries.
  static const tooManyAttempts =
      'Too many attempts. Wait a minute and try again.';

  Future<AuthUser> me() async =>
      AuthUser.fromJson(_json(await _authed('GET', '/api/auth/me/')));

  /// Creates the account, then logs in with it: the server gives no token
  /// on sign-up. Throws [FormFailure] when the server turns the form down.
  Future<void> register({
    required String displayName,
    required String username,
    required String password1,
    required String password2,
    required bool isGrower,
    required bool isBuyer,
  }) async {
    final response = await _send('POST', '/api/auth/register/', body: {
      'display_name': displayName.trim(),
      'username': username.trim(),
      'password1': password1,
      'password2': password2,
      'is_grower': isGrower,
      'is_buyer': isBuyer,
    });
    if (response.statusCode == 400) throw _formFailure(response);
    _json(response);
    try {
      await market.login(username, password1);
    } catch (_) {
      // A failure, or a reply without a token.
      throw const MarketFailure(
          'Your account is ready, but logging in failed. Log in to continue.');
    }
  }

  /// The whole profile form, as GET /api/auth/profile/ returns it.
  Future<AccountProfile> profile() async => AccountProfile.fromJson(
      _json(await _authed('GET', '/api/auth/profile/')));

  /// Saves the profile form and returns what the server kept. [location] is
  /// a village code from [locations]; empty clears the area.
  Future<AccountProfile> saveProfile({
    required String displayName,
    required String bio,
    required String location,
    required String phone,
    required String email,
    required bool isGrower,
    required bool isBuyer,
  }) async {
    final response = await _authed('POST', '/api/auth/profile/', body: {
      'display_name': displayName.trim(),
      'bio': bio.trim(),
      'location': location,
      'phone': phone.trim(),
      'contact_email': email.trim(),
      'is_grower': isGrower,
      'is_buyer': isBuyer,
    });
    if (response.statusCode == 400) throw _formFailure(response);
    final saved = AccountProfile.fromJson(_json(response));
    // So the Market tab and the shell see the new name and roles too.
    final session = market.session;
    if (session != null) {
      market.session =
          MarketSession(session.token, saved.displayName, saved.isGrower);
    }
    return saved;
  }

  /// Villages whose "Village, District, City" contains [query], up to 20.
  Future<List<Place>> locations(String query) async {
    final response = await _authed('GET', '/api/auth/locations/',
        query: {'q': query.trim()});
    final body = _decode(response);
    if (response.statusCode != 200 || body is! List) {
      throw MarketFailure('The server answered HTTP ${response.statusCode}.',
          response.statusCode);
    }
    return [
      for (final item in body)
        if (item case {'code': final String code, 'label': final String label})
          Place(code, label),
    ];
  }

  /// Changes the password. The token stays valid, so the app stays logged
  /// in. Throws [FormFailure] when the server turns the form down.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) async {
    final response = await _authed('POST', '/api/auth/password/', body: {
      'old_password': oldPassword,
      'new_password1': newPassword1,
      'new_password2': newPassword2,
    });
    if (response.statusCode == 400) throw _formFailure(response);
    _json(response);
  }

  /// Deletes the account and everything in it, then forgets the session.
  /// Throws [FormFailure] when the password is wrong.
  Future<void> deleteAccount({required String password}) async {
    final response = await _authed('POST', '/api/auth/delete/',
        body: {'password': password});
    if (response.statusCode == 400) throw _formFailure(response);
    if (response.statusCode != 204) _json(response);
    market.session = null;
  }

  // A call with the saved token. A token the server no longer knows is
  // forgotten, so the app shows a visitor again.
  Future<http.Response> _authed(String method, String path,
      {Json? body, Map<String, String>? query}) async {
    final token = market.session?.token;
    if (token == null) throw const MarketFailure('Log in first.', 401);
    final response =
        await _send(method, path, token: token, body: body, query: query);
    if (response.statusCode == 401) {
      if (market.session?.token == token) market.session = null;
      throw const MarketFailure('Your session has ended. Log in again.', 401);
    }
    return response;
  }

  Future<http.Response> _send(String method, String path,
      {String? token, Json? body, Map<String, String>? query}) async {
    final url = market.origin.resolve(path);
    final request = http.Request(
        method, query == null ? url : url.replace(queryParameters: query))
      ..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      return await market.client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const MarketFailure('The server took too long. Try again.');
    } on http.ClientException {
      throw const MarketFailure(
          'Cannot reach the server. Check the connection and retry.');
    }
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  MarketFailure _formFailure(http.Response response) {
    final body = _decode(response);
    final errors = body is Map ? body['errors'] : null;
    if (errors is Map) {
      return FormFailure(
        {
          for (final MapEntry(:key, :value) in errors.entries)
            if (value is List) '$key': [for (final v in value) '$v'],
        },
        response.statusCode,
      );
    }
    return MarketFailure('The server answered HTTP ${response.statusCode}.',
        response.statusCode);
  }

  Json _json(http.Response response) {
    final status = response.statusCode;
    final body = _decode(response);
    if (status == 429) throw const MarketFailure(tooManyAttempts, 429);
    if (status < 200 || status >= 300) {
      final detail = body is Map ? body['detail'] : null;
      throw MarketFailure(
          detail is String ? detail : 'The server answered HTTP $status.',
          status);
    }
    if (body is! Json) {
      throw const MarketFailure('The server did not return the expected JSON.');
    }
    return body;
  }
}
