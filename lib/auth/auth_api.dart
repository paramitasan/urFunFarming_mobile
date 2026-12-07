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

  Future<AuthUser> me() async {
    final token = market.session?.token;
    if (token == null) throw const MarketFailure('Log in first.', 401);
    final response = await _send('GET', '/api/auth/me/', token: token);
    if (response.statusCode == 401) {
      // The server no longer knows this token, so forget it.
      if (market.session?.token == token) market.session = null;
      throw const MarketFailure('Your session has ended. Log in again.', 401);
    }
    return AuthUser.fromJson(_json(response));
  }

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

  // The server has no endpoints for these three yet, so they fail without
  // a request. Swap in the real calls once the website adds them.

  /// Saves the profile form. Not available yet.
  Future<void> saveProfile({
    required String displayName,
    required String bio,
    required String area,
    required String city,
    required String phone,
    required String email,
    required bool isGrower,
    required bool isBuyer,
  }) async =>
      throw const MarketFailure(
          'Saving your profile is not available yet.', 501);

  /// Changes the password. Not available yet.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword1,
    required String newPassword2,
  }) async =>
      throw const MarketFailure(
          'Changing your password is not available yet.', 501);

  /// Deletes the account and everything in it. Not available yet.
  Future<void> deleteAccount({required String password}) async =>
      throw const MarketFailure(
          'Deleting your account is not available yet.', 501);

  Future<http.Response> _send(String method, String path,
      {String? token, Json? body}) async {
    final request = http.Request(method, market.origin.resolve(path))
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

  MarketFailure _formFailure(http.Response response) {
    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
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
    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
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
