import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/garden_results.dart';
import 'package:urfunfarming_mobile/gardens/models/plant_journal.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

class GardenPhotoUpload {
  const GardenPhotoUpload({required this.filename, required this.bytes});

  final String filename;
  final List<int> bytes;
}

/// Gardens requests share the app's signed-in session, origin, and HTTP client.
class GardensApi {
  GardensApi(this._market);

  final MarketApi _market;
  static const _base = '/gardens/api/';

  Future<GardenResults> myGardens({
    Map<String, String> filters = const {},
  }) async {
    final response = await _call('GET', '${_base}mine/', filters: filters);
    return GardenResults.fromJson(_json(response));
  }

  Future<GardenResults> explore({
    Map<String, String> filters = const {},
  }) async {
    final response = await _call(
      'GET',
      '${_base}explore/',
      filters: filters,
      publicRead: true,
    );
    return GardenResults.fromJson(_json(response));
  }

  Future<Garden> garden(int gardenId) async {
    final response = await _call('GET', _gardenPath(gardenId));
    return Garden.fromJson(_json(response));
  }

  Future<GardenDetail> exploreGarden(
    int gardenId, {
    Map<String, String> filters = const {},
  }) async {
    final response = await _call(
      'GET',
      '${_base}explore/$gardenId/',
      filters: filters,
      publicRead: true,
    );
    // Django redirects owners to their private detail. Only accept the
    // expected route and make the owner requests with the app's current token.
    if (response.statusCode == 302 &&
        response.headers['location'] == _gardenPath(gardenId)) {
      return GardenDetail(
        garden: await garden(gardenId),
        plantings: await plantings(gardenId, filters: filters),
      );
    }
    return GardenDetail.fromExploreJson(_json(response));
  }

  Future<Garden> saveGarden({
    int? gardenId,
    required String name,
    required String location,
    required String growingMethod,
    String publicSummary = '',
    String privateNotes = '',
    bool isPublic = false,
    String? photoUrl,
    GardenPhotoUpload? photo,
    bool clearPhoto = false,
  }) async {
    final response = await _call(
      gardenId == null ? 'POST' : 'PUT',
      gardenId == null ? _base : _gardenPath(gardenId),
      body: {
        'name': name,
        'location': location,
        'growing_method': growingMethod,
        'public_summary': publicSummary,
        'private_notes': privateNotes,
        'is_public': isPublic,
        ..._photoFields(photoUrl, clearPhoto),
      },
      photo: photo,
    );
    return Garden.fromJson(_json(response));
  }

  Future<void> deleteGarden(int gardenId) async {
    _json(await _call('DELETE', _gardenPath(gardenId)));
  }

  Future<PlantingResults> plantings(
    int gardenId, {
    Map<String, String> filters = const {},
  }) async {
    final response = await _call(
      'GET',
      _plantingPath(gardenId),
      filters: filters,
    );
    return PlantingResults.fromJson(_json(response));
  }

  Future<Planting> planting(int gardenId, int plantingId) async {
    final response = await _call('GET', _plantingPath(gardenId, plantingId));
    return Planting.fromJson(_json(response));
  }

  Future<PlantJournal> plantJournal(int plantingId) async {
    final response = await _call(
      'GET',
      '/api/journal/plants/$plantingId/',
      publicRead: true,
    );
    return PlantJournal.fromJson(_json(response));
  }

  Future<Planting> savePlanting({
    required int gardenId,
    int? plantingId,
    required String name,
    required String crop,
    required DateTime plantingDate,
    String growingMethod = '',
    String? photoUrl,
    GardenPhotoUpload? photo,
    bool clearPhoto = false,
  }) async {
    final response = await _call(
      plantingId == null ? 'POST' : 'PUT',
      _plantingPath(gardenId, plantingId),
      body: {
        'name': name,
        'crop': crop,
        'planting_date': dateText(plantingDate),
        'growing_method': growingMethod,
        ..._photoFields(photoUrl, clearPhoto),
      },
      photo: photo,
    );
    return Planting.fromJson(_json(response));
  }

  Future<void> deletePlanting(int gardenId, int plantingId) async {
    _json(await _call('DELETE', _plantingPath(gardenId, plantingId)));
  }

  String _gardenPath(int gardenId) => '$_base$gardenId/';

  String _plantingPath(int gardenId, [int? plantingId]) {
    final collection = '${_gardenPath(gardenId)}plantings/';
    return plantingId == null ? collection : '$collection$plantingId/';
  }

  Json _photoFields(String? photoUrl, bool clearPhoto) {
    final link = clearPhoto ? '' : photoUrl;
    return {
      if (link != null) 'photo_url': link,
      if (clearPhoto) 'photo-clear': true,
    };
  }

  Future<http.Response> _call(
    String method,
    String path, {
    Map<String, String> filters = const {},
    bool publicRead = false,
    Json? body,
    GardenPhotoUpload? photo,
  }) async {
    final token = _market.session?.token;
    if (!publicRead && token == null) {
      throw const MarketFailure('Log in first.', 401);
    }

    final route = _market.origin.resolve(path);
    final url =
        filters.isEmpty ? route : route.replace(queryParameters: filters);
    final response = await _send(method, url, token, body, photo);
    if (response.statusCode != 401 || token == null) return response;

    if (_market.session?.token == token) _market.session = null;
    if (publicRead) return _send(method, url, null, body, photo);
    throw const MarketFailure('Your session has ended. Log in again.', 401);
  }

  Future<http.Response> _send(
    String method,
    Uri url,
    String? token,
    Json? body,
    GardenPhotoUpload? photo,
  ) async {
    final http.BaseRequest request;
    if (photo == null) {
      final jsonRequest = http.Request(method, url);
      if (body != null) {
        jsonRequest.headers['Content-Type'] = 'application/json';
        jsonRequest.bodyBytes = utf8.encode(jsonEncode(body));
      }
      request = jsonRequest;
    } else {
      request = http.MultipartRequest(method, url)
        ..fields.addAll(body!.map((key, value) => MapEntry(key, '$value')))
        ..files.add(
          http.MultipartFile.fromBytes(
            'photo',
            photo.bytes,
            filename: photo.filename,
          ),
        );
    }
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';

    try {
      return await _market.client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const MarketFailure('The server took too long. Try again.');
    } on http.ClientException {
      throw const MarketFailure(
        'Cannot reach the gardens service. Check the connection and retry.',
      );
    }
  }

  Json _json(http.Response response) {
    final status = response.statusCode;
    if (status == 204) return {};
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }

    if (status < 200 || status >= 300) {
      final detail = decoded is Json ? decoded['detail'] : null;
      if (detail is String) throw MarketFailure(detail, status);
      final errors = decoded is Json ? decoded['errors'] : null;
      if (errors is Map) {
        throw FormFailure({
          for (final entry in errors.entries)
            if (entry.value is List && (entry.value as List).isNotEmpty)
              '${entry.key}': [
                for (final message in entry.value as List) '$message'
              ],
        }, status);
      }
      throw MarketFailure('Gardens is unavailable (HTTP $status).', status);
    }
    if (decoded is! Json) {
      throw const MarketFailure('The server did not return the expected JSON.');
    }
    return decoded;
  }
}
