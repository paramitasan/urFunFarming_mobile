import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class CareFailure implements Exception {
  final String message;
  final int? status;
  const CareFailure(this.message, [this.status]);
  @override
  String toString() => message;
}

// The limits are DecimalField and arrive as 2 or as 2.0 depending on the
// value, so read every number through num instead of casting to int/double.
double _real(Object? v) => (v as num).toDouble();
double? _realOrNull(Object? v) => (v as num?)?.toDouble();
int _whole(Object? v) => (v as num).toInt();

/// What to show the grower when a care call failed. All of /api/care/ is
/// grower-only, so a 401 means the login is gone, not that something broke.
String careMessage(Object error) => error is CareFailure && error.status == 401
    ? 'Sign in on the Market tab to plan your plant care.'
    : error.toString();

class CareTask {
  final int id, planting;
  final String plantingLabel, activity, activityLabel, title, targetDate;
  final String? targetTime; // null when the task has no time of day
  final String notes, status, statusLabel, createdAt, updatedAt;
  CareTask.fromJson(Json j)
      : id = _whole(j['id']),
        planting = _whole(j['planting']),
        plantingLabel = j['planting_label'] as String,
        activity = j['activity'] as String,
        activityLabel = j['activity_label'] as String,
        title = j['title'] as String,
        targetDate = j['target_date'] as String,
        targetTime = j['target_time'] as String?,
        notes = j['notes'] as String,
        status = j['status'] as String,
        statusLabel = j['status_label'] as String,
        createdAt = j['created_at'] as String,
        updatedAt = j['updated_at'] as String;
}

class CareTaskPage {
  final int count, page, numPages;
  final Map<String, int> totals; // all, todo, in_progress, completed
  final List<CareTask> tasks;
  CareTaskPage.fromJson(Json j)
      : count = _whole(j['count']),
        page = _whole(j['page']),
        numPages = _whole(j['num_pages']),
        totals = (j['totals'] as Json).map((k, v) => MapEntry(k, _whole(v))),
        tasks =
            (j['results'] as List).cast<Json>().map(CareTask.fromJson).toList();
}

class CarePlanting {
  final int id;
  final String label, displayName, gardenName;
  CarePlanting.fromJson(Json j)
      : id = _whole(j['id']),
        label = j['label'] as String,
        displayName = j['display_name'] as String,
        gardenName = j['garden_name'] as String;
}

/// The three weather limits from /api/care/settings/.
class CareLimits {
  final double maxRainMm, maxTempC, maxWindKmh;

  /// What "Reset to defaults" puts back, by the server's field names. Read
  /// off the model there, so it cannot drift from the website's button.
  final Map<String, double> defaults;
  final String updatedAt;
  CareLimits.fromJson(Json j)
      : maxRainMm = _real(j['max_rain_mm']),
        maxTempC = _real(j['max_temp_c']),
        maxWindKmh = _real(j['max_wind_kmh']),
        defaults = (j['defaults'] as Json).map((k, v) => MapEntry(k, _real(v))),
        updatedAt = j['updated_at'] as String;
}

class CareSlot {
  final String time; // ISO 8601 with the Jakarta offset
  final double temp, windKmh;
  final double? rainMm; // null when BMKG gives no rain amount
  final String kind, description;
  final bool good; // inside the grower's limits
  CareSlot.fromJson(Json j)
      : time = j['time'] as String,
        temp = _real(j['temp']),
        rainMm = _realOrNull(j['rain_mm']),
        windKmh = _real(j['wind_kmh']),
        kind = j['kind'] as String,
        description = j['description'] as String,
        good = j['good'] == true;
}

class CareBestTime {
  final String label, date, time;
  final double temp;
  final double? rainMm; // null when BMKG gives no rain amount
  final String kind, description;
  CareBestTime.fromJson(Json j)
      : label = j['label'] as String,
        date = j['date'] as String,
        time = j['time'] as String,
        temp = _real(j['temp']),
        rainMm = _realOrNull(j['rain_mm']),
        kind = j['kind'] as String,
        description = j['description'] as String;
}

class CareWeather {
  final bool available;
  final String error, summary;

  /// The village from the grower's profile, and when BMKG was last read.
  /// Both can be empty: the card then just leaves them out.
  final String locationName, fetchedAt;
  final bool rainToday;
  final List<CareSlot> today, later;
  final List<CareBestTime> bestTimes;
  const CareWeather(this.available, this.error, this.summary, this.locationName,
      this.fetchedAt, this.rainToday, this.today, this.later, this.bestTimes);
  factory CareWeather.fromJson(Json j) {
    // The 'today' object is flattened into summary/rainToday/today: no page
    // needs it on its own. With no forecast the endpoint still answers 200,
    // with available false, the lists empty and the reason in error.
    final today = j['today'] as Json;
    return CareWeather(
        j['available'] == true,
        j['error'] as String,
        today['summary'] as String,
        j['location_name'] as String? ?? '',
        j['fetched_at'] as String? ?? '',
        today['rain'] == true,
        _slots(today['slots']),
        _slots(j['later']),
        (j['best_times'] as List)
            .cast<Json>()
            .map(CareBestTime.fromJson)
            .toList());
  }
}

List<CareSlot> _slots(Object? v) =>
    (v as List).cast<Json>().map(CareSlot.fromJson).toList();

class CareApi {
  final Uri origin;
  final http.Client client;

  /// Reads the token of the session the app already has. The app has exactly
  /// one login today and it lives in MarketApi.session, so the shell passes
  /// a reader in and care keeps no token and no login of its own.
  // TODO: take the session from a shared auth module once there is one, and
  // drop this callback.
  final String? Function()? readToken;

  /// Called with the rejected token when the server answers 401, so the app
  /// can drop the session, the way MarketApi and AuthApi do.
  final void Function(String token)? onUnauthorized;
  CareApi(this.origin, this.client, {this.readToken, this.onUnauthorized});

  Future<Json> _call(String method, String path,
      {Map<String, String>? query, Json? body}) async {
    final uri = origin.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri)..followRedirects = false;
    final token = readToken?.call();
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    late http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const CareFailure('The server took too long. Try again.');
    } on http.ClientException {
      throw const CareFailure(
          'Cannot reach plant care. Check the connection and retry.');
    }
    final status = response.statusCode;
    if (status == 204) return {};
    if (status == 401 && token != null) onUnauthorized?.call(token);
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }
    if (status < 200 || status >= 300) {
      // No anonymous second try here, unlike MarketApi: all of /api/care/ is
      // grower-only, so a request without the token is another 401. The 401
      // reaches the page instead, which asks the grower to log in.
      if (decoded is Map) {
        final detail = decoded['detail'];
        if (detail is String) throw CareFailure(detail, status);
        final errors = decoded['errors'] ?? decoded;
        if (errors is Map && errors.isNotEmpty) {
          final messages = errors.entries.map((e) {
            final v = e.value is List
                ? (e.value as List).join(' ')
                : e.value.toString();
            return e.key == '__all__' || e.key == 'non_field_errors'
                ? v
                : '${e.key}: $v';
          });
          throw CareFailure(messages.join('\n'), status);
        }
      }
      throw CareFailure(
          'Plant care is unavailable (HTTP $status). Check the Django API.',
          status);
    }
    if (decoded is! Json) {
      throw const CareFailure('The backend did not return the expected JSON.');
    }
    return decoded;
  }

  Future<CareTaskPage> tasks(
          {String? status, String? sort, int page = 1}) async =>
      CareTaskPage.fromJson(await _call('GET', '/api/care/tasks/', query: {
        if (status != null) 'status': status,
        if (sort != null) 'sort': sort,
        'page': '$page'
      }));
  String _task(int id) => '/api/care/tasks/$id/';
  Future<CareTask> task(int id) async =>
      CareTask.fromJson(await _call('GET', _task(id)));
  Future<CareTask> createTask(Json fields) async =>
      CareTask.fromJson(await _call('POST', '/api/care/tasks/', body: fields));
  Future<CareTask> updateTask(int id, Json fields) async =>
      CareTask.fromJson(await _call('PUT', _task(id), body: fields));
  Future<void> deleteTask(int id) async {
    await _call('DELETE', _task(id));
  }

  Future<CareTask> setStatus(int id, String status) async => CareTask.fromJson(
      await _call('POST', '${_task(id)}status/', body: {'status': status}));

  /// The plantings the grower can pick in a task. Never paged, so only the
  /// results of the list envelope are of interest here.
  Future<List<CarePlanting>> plantings() async =>
      ((await _call('GET', '/api/care/my-plantings/'))['results'] as List)
          .cast<Json>()
          .map(CarePlanting.fromJson)
          .toList();
  Future<CareLimits> limits() async =>
      CareLimits.fromJson(await _call('GET', '/api/care/settings/'));
  Future<CareLimits> saveLimits(Json fields) async => CareLimits.fromJson(
      await _call('PUT', '/api/care/settings/', body: fields));
  Future<CareWeather> weather() async =>
      CareWeather.fromJson(await _call('GET', '/api/care/weather/'));
}
