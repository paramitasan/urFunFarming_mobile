import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// Plant journal calls. Uses the marketplace's session, like AuthApi, so
/// one log in counts for the whole app.
class JournalApi {
  JournalApi(this.market);

  final MarketApi market;

  /// One page of the grower's journals (10 per page). Empty or null
  /// filters are left out of the link.
  Future<JournalListPage> list({
    String query = '',
    int? plant,
    List<Stage> stages = const [],
    List<Health> healths = const [],
    String sort = '',
    int page = 1,
  }) async {
    final response = await _authed('GET', '/api/journal/', query: {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (plant != null) 'plant': '$plant',
      if (stages.isNotEmpty) 'stage': [for (final s in stages) s.api],
      if (healths.isNotEmpty) 'health': [for (final h in healths) h.api],
      if (sort.isNotEmpty) 'sort': sort,
      'page': '$page',
    });
    return JournalListPage.fromJson(_json(response));
  }

  /// Every plant the grower owns, for the plant dropdown. Not paged.
  Future<List<JournalPlant>> myPlants() async {
    final response = await _authed('GET', '/api/journal/my-plants/');
    return JournalListPage.fromJson(_json(response)).plants;
  }

  /// One plant with all its entries. Anyone may open a public journal, so
  /// the token is only sent when someone is logged in.
  Future<PlantDetail> plant(int id) async {
    final path = '/api/journal/plants/$id/';
    final response = market.session == null
        ? await _send('GET', path)
        : await _authed('GET', path);
    return PlantDetail.fromJson(_json(response));
  }

  /// One entry, to fill in the edit form.
  Future<JournalEntry> entry(int id) async {
    final response = await _authed('GET', '/api/journal/entries/$id/');
    return JournalEntry.fromJson(_json(response));
  }

  /// Makes the plant's journal public or private. Returns the server's
  /// message for the SnackBar.
  Future<String> setVisibility(int plantId, bool isPublic) async {
    final response = await _authed(
        'POST', '/api/journal/plants/$plantId/visibility/',
        body: {'is_public': isPublic});
    final body = _json(response);
    return body['message'] as String? ??
        (isPublic
            ? 'The journal is now public.'
            : 'The journal is now private.');
  }

  /// Saves a new entry. Throws [FormFailure] when the server turns it down.
  Future<JournalEntry> createEntry({
    required int plantId,
    required DateTime date,
    required String time,
    required double heightCm,
    required Stage stage,
    required Health health,
    required String observation,
    List<String> photoUrls = const [],
  }) async {
    final response = await _authed('POST', '/api/journal/entries/', body: {
      'planting': plantId,
      ..._entryBody(date, time, heightCm, stage, health, observation),
      'photo_urls': photoUrls,
    });
    return JournalEntry.fromJson(_json(response));
  }

  /// Saves changes to an entry. [removePhotos] are the ids of photos to
  /// delete. Throws [FormFailure] when the server turns it down.
  Future<JournalEntry> updateEntry(
    int id, {
    required DateTime date,
    required String time,
    required double heightCm,
    required Stage stage,
    required Health health,
    required String observation,
    List<String> photoUrls = const [],
    List<int> removePhotos = const [],
  }) async {
    final response = await _authed('PUT', '/api/journal/entries/$id/', body: {
      ..._entryBody(date, time, heightCm, stage, health, observation),
      'photo_urls': photoUrls,
      'remove_photos': removePhotos,
    });
    return JournalEntry.fromJson(_json(response));
  }

  /// Deletes an entry and its photos. The server answers 204, no body.
  Future<void> deleteEntry(int id) async {
    final response = await _authed('DELETE', '/api/journal/entries/$id/');
    if (response.statusCode != 204) _json(response);
  }

  /// Deletes a whole journal: every entry of the plant and their photos.
  /// The plant itself stays in My gardens. Returns the server's message
  /// for the SnackBar.
  Future<String> deleteJournal(int plantId) async {
    final response =
        await _authed('DELETE', '/api/journal/plants/$plantId/entries/');
    final body = _json(response);
    return body['detail'] as String? ?? 'The journal was deleted.';
  }

  // The fields new and edited entries share, in the API's format.
  Json _entryBody(DateTime date, String time, double heightCm, Stage stage,
          Health health, String observation) =>
      {
        'date': dateText(date), // "2026-10-24"
        'time': time, // "07:30"
        'height_cm': heightCm,
        'stage': stage.api,
        'health': health.api,
        'observation': observation.trim(),
      };

  // A call with the saved token. A token the server no longer knows is
  // forgotten, so the app shows a visitor again.
  Future<http.Response> _authed(String method, String path,
      {Json? body, Map<String, dynamic>? query}) async {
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

  // query values can be a String or a list of Strings (stage=a&stage=b).
  Future<http.Response> _send(String method, String path,
      {String? token, Json? body, Map<String, dynamic>? query}) async {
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

  // A 400 with {"errors": {field: [messages]}} becomes a FormFailure, so
  // the form can show each message under its field.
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

  // The body of a good answer, or a MarketFailure with the server's
  // "detail" message (403 not allowed, 404 not found).
  Json _json(http.Response response) {
    final status = response.statusCode;
    if (status == 400) throw _formFailure(response);
    final body = _decode(response);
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
