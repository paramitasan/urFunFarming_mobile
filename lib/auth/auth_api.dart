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

  Future<http.Response> _send(String method, String path,
      {String? token}) async {
    final request = http.Request(method, market.origin.resolve(path))
      ..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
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
